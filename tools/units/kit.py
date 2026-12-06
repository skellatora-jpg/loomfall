"""Loomfall unit kit: headless Blender (bpy) helpers that turn a unit recipe into a game-ready,
hand-painted, segmented model.

Pipeline (see tools/units/README.md):
  1. A recipe calls part(...) to place beveled / smoothed primitives. Coordinates are Godot rig
     space (y up, -z forward, metres, y=0 at the hip joint) so numbers match UnitRig constants.
  2. Every part belongs to a rig SEGMENT (pelvis, torso, head, uarm_l, arm_r, thigh_l, ...) and a
     paint REGION (steel, gold, team, leather, skin, glow, ...).
  3. finish() applies modifiers, joins parts per segment, puts each segment's origin on its joint
     pivot, decimates to the triangle budget, unwraps all segments into one shared UV atlas and
     bakes two textures with Cycles:
        albedo.png  hand-painted colour: base colour x baked AO x top-light x vertical gradient x
                    brush noise, plus bright edge wear (Bevel-node edge detection). Team regions are
                    painted in grey so the game can tint them.
        mask.png    R = team-colour zones, G = glow (emissive) zones.
  4. Exports <out>/<name>.glb (one mesh node per segment, no materials) next to the two PNGs.
"""
import math
import os

import bpy  # must come first: it provides bmesh and mathutils
import bmesh
from mathutils import Euler, Matrix, Vector

# Godot (x, y, z) -> Blender (x, -z, y). Godot -z forward becomes Blender +y.
G2B = Matrix(((1, 0, 0, 0), (0, 0, -1, 0), (0, 1, 0, 0), (0, 0, 0, 1)))

# UnitRig joint constants (scripts/game/unit_rig.gd)
SPINE_Y, NECK_Y, ELBOW, THIGH, SHIN = 0.22, 0.66, 0.3, 0.44, 0.42

# Paint regions: base colour, kind. Kind drives the painting recipe.
REGIONS = {
    "steel": ((0.45, 0.5, 0.62), "metal"),
    "steel_dk": ((0.25, 0.27, 0.36), "metal"),
    "steel_hi": ((0.74, 0.78, 0.86), "metal"),
    "gold": ((0.92, 0.60, 0.16), "metal"),
    "leather": ((0.42, 0.24, 0.13), "matte"),
    "leather_dk": ((0.22, 0.13, 0.08), "matte"),
    "wood": ((0.50, 0.30, 0.15), "wood"),
    "skin": ((0.95, 0.70, 0.55), "skin"),
    "cloth_dk": ((0.17, 0.15, 0.22), "matte"),
    "chain": ((0.32, 0.34, 0.42), "chain"),
    "team": ((0.80, 0.80, 0.80), "cloth"),
    "team_metal": ((0.74, 0.74, 0.76), "metal"),
    "white": ((0.86, 0.84, 0.78), "cloth"),
    "ink": ((0.05, 0.04, 0.08), "matte"),
    "glow": ((0.45, 0.95, 1.0), "glow"),
}
TEAM_REGIONS = {"team", "team_metal"}

IMPORT_TMPL = """[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="{path}"

[params]

compress/mode=1
compress/lossy_quality=0.9
mipmaps/generate=true
detect_3d/compress_to=0
"""


def pivots(bulk=1.0):
    """Joint pivots in rig (hip) space, matching ModelFactory._build_biped."""
    p = {"pelvis": (0, 0, 0), "torso": (0, SPINE_Y, 0), "head": (0, NECK_Y, 0)}
    for s, n in ((-1, "l"), (1, "r")):
        sx = s * 0.33 * bulk
        p["uarm_" + n] = (sx, 0.56, 0)
        p["arm_" + n] = (sx, 0.56 - ELBOW, 0)
        hx = s * 0.13 * bulk
        p["thigh_" + n] = (hx, -0.02, 0)
        p["shin_" + n] = (hx, -0.02 - THIGH, 0)
        p["foot_" + n] = (hx, -0.02 - THIGH - SHIN, 0)
    return p


class Unit:
    def __init__(self, name, tri_budget=2400, tex=512, bulk=1.0):
        self.name = name
        self.tri_budget = tri_budget
        self.tex = tex
        self.bulk = bulk
        self.parts = {}            # segment -> [objects]
        self.palette = dict(REGIONS)   # region -> (srgb colour, look); recipes may add or override
        self.pivot_override = {}       # segment -> pivot (quadrupeds, custom rigs)
        self.region_mats = {}
        self.tips = {}
        reset_scene()

    # ------------------------------------------------------------------ geometry
    def part(self, seg, region, prim, size, pos=(0, 0, 0), rot=(0, 0, 0), bevel=0.0, sub=0,
             taper=1.0, seg_n=10, ring=0.3, mirror=False, smooth=True, detail=False, pts=None):
        """Add one primitive. size = full extents (x, y, z) in metres, Godot axes.
        prim: box, sph, hemi, cyl, cone, torus, wedge. taper scales the top (+y) of cyl/box.
        mirror=True also places a copy mirrored in x (segment name _l/_r swapped if given).
        detail=True: the part only exists in the high-detail bake source (rivets, slits, emblems):
        its painted look is baked into the texture, it costs no triangles in game.
        prim "plate": a flat slab whose outline is `pts` [(x, z), ...] (Godot x/z, before scaling by size),
        thickness size[1] along y: wings, leaves, cape tatters, blades."""
        self._pts = pts
        self._part(seg, region, prim, size, pos, rot, bevel, sub, taper, seg_n, ring, smooth)["detail"] = detail
        if mirror:
            mseg = seg
            if seg.endswith("_l"):
                mseg = seg[:-2] + "_r"
            elif seg.endswith("_r"):
                mseg = seg[:-2] + "_l"
            if pts is not None:
                self._pts = [(-x, z) for x, z in reversed(pts)]
            self._part(mseg, region, prim, size, (-pos[0], pos[1], pos[2]),
                       (rot[0], -rot[1], -rot[2]), bevel, sub, taper, seg_n, ring, smooth)["detail"] = detail

    def _part(self, seg, region, prim, size, pos, rot, bevel, sub, taper, seg_n, ring, smooth):
        bm = bmesh.new()
        if prim == "box" or prim == "wedge":
            bmesh.ops.create_cube(bm, size=1.0)
            if prim == "wedge":      # sharp edge along top: collapse the +y face to a line
                for v in bm.verts:
                    if v.co.z > 0:   # bmesh is built in local "godot" frame below; z here = godot y
                        v.co.x *= 0.02
        elif prim == "sph" or prim == "hemi":
            bmesh.ops.create_uvsphere(bm, u_segments=seg_n, v_segments=max(6, seg_n * 2 // 3), radius=0.5)
            if prim == "hemi":
                bmesh.ops.delete(bm, geom=[v for v in bm.verts if v.co.z < -0.01], context="VERTS")
                bmesh.ops.holes_fill(bm, edges=bm.edges[:], sides=0)   # closed: no false edge wear
        elif prim == "cyl" or prim == "cone":
            bmesh.ops.create_cone(bm, cap_ends=True, cap_tris=False, segments=seg_n, radius1=0.5,
                                  radius2=0.0 if prim == "cone" else 0.5, depth=1.0)
        elif prim == "torus":
            # build a torus around local z, minor radius = ring * 0.5
            maj, mnr = 0.5 - ring * 0.25, ring * 0.25
            verts = []
            nu, nv = seg_n, 5
            for i in range(nu):
                a = i / nu * math.tau
                row = []
                for j in range(nv):
                    b = j / nv * math.tau
                    r = maj + mnr * math.cos(b)
                    row.append(bm.verts.new((r * math.cos(a), r * math.sin(a), mnr * math.sin(b))))
                verts.append(row)
            for i in range(nu):
                for j in range(nv):
                    bm.faces.new((verts[i][j], verts[(i + 1) % nu][j], verts[(i + 1) % nu][(j + 1) % nv], verts[i][(j + 1) % nv]))
        elif prim == "plate":
            top = [bm.verts.new((x, -z, 0.5)) for x, z in self._pts]
            bot = [bm.verts.new((x, -z, -0.5)) for x, z in self._pts]
            n = len(top)
            bm.faces.new(top)
            bm.faces.new(list(reversed(bot)))
            for i in range(n):
                j = (i + 1) % n
                bm.faces.new((bot[i], bot[j], top[j], top[i]))
            bmesh.ops.recalc_face_normals(bm, faces=bm.faces[:])
            bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
        else:
            raise ValueError(prim)
        # local primitive frame: bmesh primitives have their axis on z. Treat local z as Godot y.
        if taper != 1.0 and prim in ("cyl", "box"):
            for v in bm.verts:
                k = 1.0 + (taper - 1.0) * (v.co.z + 0.5)
                v.co.x *= k
                v.co.y *= k
        # local (x, y, z)=(gx, -gz, gy) -> godot (gx, gy, gz): rotate so local z = godot y
        to_g = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0))).to_4x4()
        sx, sy, sz = size
        m_scale = Matrix.Diagonal((sx, sy, sz, 1.0))
        m_rot = Euler(rot, "XYZ").to_matrix().to_4x4()
        m = G2B @ Matrix.Translation(pos) @ m_rot @ m_scale @ to_g
        bmesh.ops.transform(bm, matrix=m, verts=bm.verts)
        me = bpy.data.meshes.new(f"{seg}_{region}")
        bm.to_mesh(me)
        bm.free()
        ob = bpy.data.objects.new(me.name, me)
        bpy.context.scene.collection.objects.link(ob)
        ob.data.materials.append(self._mat(region))
        if bevel > 0:
            mod = ob.modifiers.new("bevel", "BEVEL")
            mod.width = bevel
            mod.segments = 1
            mod.limit_method = "ANGLE"
            mod.angle_limit = math.radians(35)
            mod.harden_normals = False
        if sub > 0:
            mod = ob.modifiers.new("sub", "SUBSURF")
            mod.levels = sub
            mod.render_levels = sub
        if smooth:
            for poly in me.polygons:
                poly.use_smooth = True
        self.parts.setdefault(seg, []).append(ob)
        return ob

    def color(self, region, rgb, look):
        """Define or override a paint region for this unit."""
        self.palette[region] = (tuple(rgb[:3]), look)

    def tip(self, seg, pos):
        """Weapon tip marker (Godot rig space)."""
        self.tips[seg] = pos

    # ------------------------------------------------------------------ materials
    def _mat(self, region):
        if region in self.region_mats:
            return self.region_mats[region]
        mat = bpy.data.materials.new("paint_" + region)
        mat.use_nodes = True
        mat["region"] = region
        self.region_mats[region] = mat
        return mat

    # ------------------------------------------------------------------ finish
    def finish(self, out_dir):
        os.makedirs(out_dir, exist_ok=True)
        piv = pivots(self.bulk)
        piv.update(self.pivot_override)
        segs = []
        highs = {}
        for seg, obs in self.parts.items():
            for ob in obs:
                _apply_mods(ob)
            # high-detail bake source: a copy of every part; game mesh: the non-detail parts
            hi_parts = []
            for ob in obs:
                c = ob.copy()
                c.data = ob.data.copy()
                bpy.context.scene.collection.objects.link(c)
                hi_parts.append(c)
            hi = _join(hi_parts, seg + "_hi")
            lo_parts = [o for o in obs if not o.get("detail", False)]
            for o in obs:
                if o.get("detail", False):
                    bpy.data.objects.remove(o)
            ob = _join(lo_parts, seg)
            p = Vector(piv[seg])
            pb = G2B @ p
            ob.data.transform(Matrix.Translation(-pb))
            ob.location = pb
            segs.append(ob)
            highs[seg] = hi
        # triangle budget: decimate the game meshes (the bake keeps the detail)
        total = sum(_tris(o) for o in segs)
        print(f"[unitkit] {self.name}: {total} triangles before budget; by segment:",
              ", ".join(f"{o.name}={_tris(o)}" for o in segs))
        if total > self.tri_budget:
            ratio = self.tri_budget / total
            for o in segs:
                m = o.modifiers.new("dec", "DECIMATE")
                m.ratio = max(0.4, ratio)
                m.use_collapse_triangulate = True
                _apply_mods(o)
        tri = sum(_tris(o) for o in segs)
        _atlas_uvs(segs)
        for o in segs:   # the game meshes must not shadow or occlude the bake source
            o.visible_diffuse = o.visible_glossy = o.visible_shadow = o.visible_transmission = False
            o.visible_volume_scatter = False
        img_a = _bake(segs, self, "albedo", self.tex, highs)
        img_m = _bake(segs, self, "mask", self.tex, highs)
        for h in highs.values():
            bpy.data.objects.remove(h)
        img_a.filepath_raw = os.path.join(out_dir, "albedo.png")
        img_a.file_format = "PNG"
        img_a.save()
        img_m.filepath_raw = os.path.join(out_dir, "mask.png")
        img_m.file_format = "PNG"
        img_m.save()
        model = os.path.basename(out_dir.rstrip("/"))
        for f in ("albedo", "mask"):   # mipmapped, lossy WebP in the export (small web download)
            with open(os.path.join(out_dir, f + ".png.import"), "w") as fh:
                fh.write(IMPORT_TMPL.format(path=f"res://assets/units/{model}/{f}.png"))
        # tips as empties (Godot rig space -> exported as nodes "tip_<seg>")
        for seg, pos in self.tips.items():
            e = bpy.data.objects.new("tip_" + seg, None)
            bpy.context.scene.collection.objects.link(e)
            e.location = G2B @ Vector(pos)
        bpy.ops.object.select_all(action="SELECT")
        bpy.ops.export_scene.gltf(filepath=os.path.join(out_dir, self.name + ".glb"), export_format="GLB",
                                  use_selection=True, export_materials="NONE", export_apply=True,
                                  export_yup=True)
        print(f"[unitkit] {self.name}: {len(segs)} segments, {tri} triangles, {self.tex}px atlas -> {out_dir}")
        return tri


# ====================================================================== internals
def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 24
    sc.render.bake.margin = 6


def _apply_mods(ob):
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = ob
    ob.select_set(True)
    for m in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)


def _join(obs, name):
    bpy.ops.object.select_all(action="DESELECT")
    for o in obs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = obs[0]
    if len(obs) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    ob.data.name = name
    return ob


def _tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def _atlas_uvs(segs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in segs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = segs[0]
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(55), island_margin=0.004, scale_to_bounds=False)
    bpy.ops.uv.pack_islands(margin=0.006, rotate=True)
    bpy.ops.object.mode_set(mode="OBJECT")


def _bake(segs, unit, kind, size, highs):
    """Bake each high-detail segment onto its game mesh (selected-to-active), into one atlas."""
    img = bpy.data.images.new(f"{unit.name}_{kind}", size, size, alpha=False)
    for mat in unit.region_mats.values():
        _build_paint_nodes(mat, kind, img, unit.palette)
    sc = bpy.context.scene
    sc.cycles.samples = 32 if kind == "albedo" else 1
    bk = sc.render.bake
    bk.use_selected_to_active = True
    bk.cage_extrusion = 0.06
    bk.max_ray_distance = 0.12
    for i, lo in enumerate(segs):
        hi = highs[lo.name]
        # the game mesh needs the image node active in its own material slots too
        bpy.ops.object.select_all(action="DESELECT")
        hi.select_set(True)
        lo.select_set(True)
        bpy.context.view_layer.objects.active = lo
        bk.use_clear = i == 0
        bpy.ops.object.bake(type="EMIT")
    return img


def _build_paint_nodes(mat, kind, img, palette):
    region = mat["region"]
    base, look = palette[region]
    base = tuple(c ** 2.2 for c in base)   # palette is authored in sRGB; Cycles bakes linear
    nt = mat.node_tree
    nt.nodes.clear()
    N = nt.nodes
    L = nt.links
    out = N.new("ShaderNodeOutputMaterial")
    emit = N.new("ShaderNodeEmission")
    L.new(emit.outputs[0], out.inputs["Surface"])
    tex = N.new("ShaderNodeTexImage")
    tex.image = img
    N.active = tex
    if kind == "mask":
        emit.inputs["Color"].default_value = (1.0 if region.startswith("team") else 0.0, 1.0 if look == "glow" else 0.0, 0.0, 1.0)
        return
    if look == "glow":
        emit.inputs["Color"].default_value = (*base, 1.0)
        return

    P = PAINT[look]

    def math_node(op, a, b=None, clamp=False):
        n = N.new("ShaderNodeMath")
        n.operation = op
        n.use_clamp = clamp
        for i, v in enumerate((a, b)):
            if v is None:
                continue
            if isinstance(v, (int, float)):
                n.inputs[i].default_value = v
            else:
                L.new(v, n.inputs[i])
        return n.outputs[0]

    def remap(v, a, b, c, d):
        n = N.new("ShaderNodeMapRange")
        n.clamp = True
        L.new(v, n.inputs["Value"])
        n.inputs["From Min"].default_value = a
        n.inputs["From Max"].default_value = b
        n.inputs["To Min"].default_value = c
        n.inputs["To Max"].default_value = d
        return n.outputs[0]

    def mix(fac, a, b, blend="MIX"):
        n = N.new("ShaderNodeMix")
        n.data_type = "RGBA"
        n.blend_type = blend
        for sock, v in (("Factor", fac), ("A", a), ("B", b)):
            if isinstance(v, (int, float)):
                n.inputs[sock].default_value = v
            elif isinstance(v, tuple):
                n.inputs[sock].default_value = (*v[:3], 1.0)
            else:
                L.new(v, n.inputs[sock])
        return n.outputs["Result"]

    def grey(v):
        c = N.new("ShaderNodeCombineColor")
        for i in range(3):
            L.new(v, c.inputs[i])
        return c.outputs[0]

    geo = N.new("ShaderNodeNewGeometry")
    tc = N.new("ShaderNodeTexCoord")
    # --- light: hue-shifted ramp from cool deep shadow to warm highlight (the painted look)
    dot = N.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    L.new(geo.outputs["Normal"], dot.inputs[0])
    dot.inputs[1].default_value = Vector((-0.35, 0.45, 0.82)).normalized()
    lf = remap(dot.outputs["Value"], -0.55, 0.95, 0.0, 1.0)
    shadow = tuple(base[i] * P["dark"] * P["cool"][i] for i in range(3))
    lit = tuple(base[i] * P["bright"] * P["warm"][i] for i in range(3))
    col = mix(lf, shadow, lit)
    # --- up-facing sheen: tops of forms catch the sky (strong on metal)
    sep_n = N.new("ShaderNodeSeparateXYZ")
    L.new(geo.outputs["Normal"], sep_n.inputs[0])
    col = mix(1.0, col, grey(remap(sep_n.outputs["Z"], -0.4, 0.95, P["under"], P["over"])), "MULTIPLY")
    # --- crevices (tight AO) and broad occlusion
    ao1 = N.new("ShaderNodeAmbientOcclusion")
    ao1.samples = 16
    ao1.inputs["Distance"].default_value = 0.06
    ao2 = N.new("ShaderNodeAmbientOcclusion")
    ao2.samples = 16
    ao2.inputs["Distance"].default_value = 0.3
    occ = math_node("MULTIPLY", remap(ao1.outputs["AO"], 0.0, 1.0, P["crevice"], 1.0), remap(ao2.outputs["AO"], 0.0, 1.0, 0.62, 1.0))
    # --- vertical gradient: darker toward the feet
    sep = N.new("ShaderNodeSeparateXYZ")
    L.new(geo.outputs["Position"], sep.inputs[0])
    occ = math_node("MULTIPLY", occ, remap(sep.outputs["Z"], -0.95, 1.1, 0.72, 1.05))
    # --- brush: big soft blotches + fine strokes
    n1 = N.new("ShaderNodeTexNoise")
    n1.inputs["Scale"].default_value = 3.0
    L.new(tc.outputs["Object"], n1.inputs["Vector"])
    n2 = N.new("ShaderNodeTexNoise")
    n2.inputs["Scale"].default_value = 16.0
    n2.inputs["Detail"].default_value = 4.0
    L.new(tc.outputs["Object"], n2.inputs["Vector"])
    occ = math_node("MULTIPLY", occ, remap(n1.outputs["Fac"], 0.3, 0.7, 0.92, 1.06))
    occ = math_node("MULTIPLY", occ, remap(n2.outputs["Fac"], 0.3, 0.7, 0.97, 1.03))
    if look == "wood":
        wave = N.new("ShaderNodeTexWave")
        wave.inputs["Scale"].default_value = 9.0
        wave.inputs["Distortion"].default_value = 4.0
        L.new(tc.outputs["Object"], wave.inputs["Vector"])
        occ = math_node("MULTIPLY", occ, remap(wave.outputs["Fac"], 0.0, 1.0, 0.78, 1.05))
    if look == "chain":
        vor = N.new("ShaderNodeTexVoronoi")
        vor.inputs["Scale"].default_value = 70.0
        L.new(tc.outputs["Object"], vor.inputs["Vector"])
        occ = math_node("MULTIPLY", occ, remap(vor.outputs["Distance"], 0.0, 0.6, 1.2, 0.45))
    col = mix(1.0, col, grey(occ), "MULTIPLY")
    # --- edge wear: bevel-rounded normal vs true normal -> bright warm rims
    bev = N.new("ShaderNodeBevel")
    bev.samples = 8
    bev.inputs["Radius"].default_value = 0.018
    d2 = N.new("ShaderNodeVectorMath")
    d2.operation = "DOT_PRODUCT"
    L.new(bev.outputs["Normal"], d2.inputs[0])
    L.new(geo.outputs["Normal"], d2.inputs[1])
    edge = remap(d2.outputs["Value"], 0.996, 0.95, 0.0, 1.0)
    edge = math_node("MULTIPLY", edge, remap(dot.outputs["Value"], -0.6, 0.4, 0.2, 0.8))   # brighter on lit side
    if look == "metal":
        spec = remap(dot.outputs["Value"], 0.82, 0.94, 0.0, 0.3)
        edge = math_node("MAXIMUM", edge, spec)
    col = mix(math_node("MULTIPLY", edge, P["edge"]), col, (1.0, 0.9, 0.72), "SCREEN")
    L.new(col, emit.inputs["Color"])


# Painting recipes per material look: shadow / light multipliers, hue shift, crevice depth,
# up-facing sheen range, edge-wear strength.
PAINT = {
    "metal": {"dark": 0.34, "bright": 1.16, "cool": (0.72, 0.82, 1.25), "warm": (1.1, 1.0, 0.86), "crevice": 0.32, "under": 0.6, "over": 1.04, "edge": 0.45},
    "cloth": {"dark": 0.52, "bright": 1.08, "cool": (0.82, 0.82, 1.12), "warm": (1.06, 1.02, 0.94), "crevice": 0.42, "under": 0.8, "over": 1.06, "edge": 0.22},
    "matte": {"dark": 0.5, "bright": 1.12, "cool": (0.8, 0.82, 1.12), "warm": (1.1, 1.0, 0.88), "crevice": 0.38, "under": 0.8, "over": 1.08, "edge": 0.4},
    "wood": {"dark": 0.5, "bright": 1.12, "cool": (0.82, 0.82, 1.1), "warm": (1.12, 1.0, 0.86), "crevice": 0.4, "under": 0.82, "over": 1.06, "edge": 0.45},
    "stone": {"dark": 0.45, "bright": 1.12, "cool": (0.85, 0.85, 1.08), "warm": (1.08, 1.02, 0.92), "crevice": 0.3, "under": 0.75, "over": 1.08, "edge": 0.5},
    "hair": {"dark": 0.45, "bright": 1.15, "cool": (0.85, 0.82, 1.1), "warm": (1.08, 1.02, 0.95), "crevice": 0.4, "under": 0.7, "over": 1.15, "edge": 0.35},
    "skin": {"dark": 0.62, "bright": 1.06, "cool": (0.95, 0.72, 0.82), "warm": (1.06, 1.0, 0.94), "crevice": 0.55, "under": 0.88, "over": 1.04, "edge": 0.12},
    "chain": {"dark": 0.4, "bright": 1.2, "cool": (0.75, 0.85, 1.2), "warm": (1.08, 1.0, 0.9), "crevice": 0.35, "under": 0.6, "over": 1.12, "edge": 0.3},
}
