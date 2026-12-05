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
    "steel": ((0.50, 0.55, 0.66), "metal"),
    "steel_dk": ((0.25, 0.27, 0.36), "metal"),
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
        self.region_mats = {}
        self.tips = {}
        reset_scene()

    # ------------------------------------------------------------------ geometry
    def part(self, seg, region, prim, size, pos=(0, 0, 0), rot=(0, 0, 0), bevel=0.0, sub=0,
             taper=1.0, seg_n=10, ring=0.3, mirror=False, smooth=True):
        """Add one primitive. size = full extents (x, y, z) in metres, Godot axes.
        prim: box, sph, hemi, cyl, cone, torus, wedge. taper scales the top (+y) of cyl/box.
        mirror=True also places a copy mirrored in x (segment name _l/_r swapped if given)."""
        self._part(seg, region, prim, size, pos, rot, bevel, sub, taper, seg_n, ring, smooth)
        if mirror:
            mseg = seg
            if seg.endswith("_l"):
                mseg = seg[:-2] + "_r"
            elif seg.endswith("_r"):
                mseg = seg[:-2] + "_l"
            self._part(mseg, region, prim, size, (-pos[0], pos[1], pos[2]),
                       (rot[0], -rot[1], -rot[2]), bevel, sub, taper, seg_n, ring, smooth)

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
        segs = []
        for seg, obs in self.parts.items():
            for ob in obs:
                _apply_mods(ob)
            ob = _join(obs, seg)
            p = Vector(piv[seg])
            pb = G2B @ p
            ob.data.transform(Matrix.Translation(-pb))
            ob.location = pb
            segs.append(ob)
        # triangle budget: decimate the heaviest segments proportionally
        total = sum(_tris(o) for o in segs)
        print(f"[unitkit] {self.name}: {total} triangles before budget; by segment:",
              ", ".join(f"{o.name}={_tris(o)}" for o in segs))
        if total > self.tri_budget:
            ratio = self.tri_budget / total
            for o in segs:
                m = o.modifiers.new("dec", "DECIMATE")
                m.ratio = max(0.5, ratio)
                m.use_collapse_triangulate = True
                _apply_mods(o)
        tri = sum(_tris(o) for o in segs)
        _atlas_uvs(segs)
        img_a = _bake(segs, self, "albedo", self.tex)
        img_m = _bake(segs, self, "mask", self.tex)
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


def _bake(segs, unit, kind, size):
    img = bpy.data.images.new(f"{unit.name}_{kind}", size, size, alpha=False)
    for mat in unit.region_mats.values():
        _build_paint_nodes(mat, kind, img)
    bpy.ops.object.select_all(action="DESELECT")
    for o in segs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = segs[0]
    sc = bpy.context.scene
    sc.cycles.samples = 32 if kind == "albedo" else 1
    sc.render.bake.use_clear = True
    bpy.ops.object.bake(type="EMIT")
    return img


def _build_paint_nodes(mat, kind, img):
    region = mat["region"]
    base, look = REGIONS[region]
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
        emit.inputs["Color"].default_value = (1.0 if region in TEAM_REGIONS else 0.0, 1.0 if look == "glow" else 0.0, 0.0, 1.0)
        return
    if look == "glow":
        emit.inputs["Color"].default_value = (*base, 1.0)
        return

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

    geo = N.new("ShaderNodeNewGeometry")
    # baked ambient occlusion
    ao = N.new("ShaderNodeAmbientOcclusion")
    ao.samples = 16
    ao.inputs["Distance"].default_value = 0.25
    ao_v = remap(ao.outputs["AO"], 0.0, 1.0, 0.32 if look != "metal" else 0.26, 1.0)
    # top-front key light painted into the texture
    dot = N.new("ShaderNodeVectorMath")
    dot.operation = "DOT_PRODUCT"
    L.new(geo.outputs["Normal"], dot.inputs[0])
    dot.inputs[1].default_value = Vector((-0.35, 0.45, 0.82)).normalized()
    lo, hi = (0.5, 1.25) if look == "metal" else (0.68, 1.1)
    light = remap(dot.outputs["Value"], -0.6, 1.0, lo, hi)
    # vertical gradient: darker toward the feet
    sep = N.new("ShaderNodeSeparateXYZ")
    L.new(geo.outputs["Position"], sep.inputs[0])
    grad = remap(sep.outputs["Z"], -0.95, 1.1, 0.72, 1.06)
    # brush noise
    tc = N.new("ShaderNodeTexCoord")
    noise = N.new("ShaderNodeTexNoise")
    noise.inputs["Scale"].default_value = 7.0 if look != "cloth" else 4.0
    noise.inputs["Detail"].default_value = 3.0
    L.new(tc.outputs["Object"], noise.inputs["Vector"])
    nmul = remap(noise.outputs["Fac"], 0.25, 0.75, 0.9, 1.08)
    m = math_node("MULTIPLY", ao_v, light)
    m = math_node("MULTIPLY", m, grad)
    m = math_node("MULTIPLY", m, nmul)
    if look == "wood":   # grain streaks
        wave = N.new("ShaderNodeTexWave")
        wave.inputs["Scale"].default_value = 9.0
        wave.inputs["Distortion"].default_value = 4.0
        L.new(tc.outputs["Object"], wave.inputs["Vector"])
        m = math_node("MULTIPLY", m, remap(wave.outputs["Fac"], 0.0, 1.0, 0.85, 1.05))
    if look == "chain":  # ring pattern
        chk = N.new("ShaderNodeTexVoronoi")
        chk.inputs["Scale"].default_value = 60.0
        L.new(tc.outputs["Object"], chk.inputs["Vector"])
        m = math_node("MULTIPLY", m, remap(chk.outputs["Distance"], 0.0, 0.6, 1.15, 0.55))
    col = N.new("ShaderNodeMix")
    col.data_type = "RGBA"
    col.blend_type = "MULTIPLY"
    col.inputs["Factor"].default_value = 1.0
    col.inputs["A"].default_value = (*base, 1.0)
    rgb = N.new("ShaderNodeCombineColor")
    for i in range(3):
        L.new(m, rgb.inputs[i])
    L.new(rgb.outputs[0], col.inputs["B"])
    result = col.outputs["Result"]
    # edge wear: compare bevel-rounded normal with the true normal
    bev = N.new("ShaderNodeBevel")
    bev.samples = 8
    bev.inputs["Radius"].default_value = 0.022
    d2 = N.new("ShaderNodeVectorMath")
    d2.operation = "DOT_PRODUCT"
    L.new(bev.outputs["Normal"], d2.inputs[0])
    L.new(geo.outputs["Normal"], d2.inputs[1])
    edge = remap(d2.outputs["Value"], 0.995, 0.93, 0.0, 1.0)
    strength = {"metal": 0.5, "wood": 0.35, "matte": 0.3, "cloth": 0.25, "skin": 0.12, "chain": 0.2}.get(look, 0.3)
    # metal also gets a crisp painted highlight band facing the key light
    if look == "metal":
        spec = remap(dot.outputs["Value"], 0.75, 0.92, 0.0, 0.4)
        edge = math_node("MAXIMUM", edge, spec)
    hl = N.new("ShaderNodeMix")
    hl.data_type = "RGBA"
    hl.blend_type = "SCREEN"
    L.new(math_node("MULTIPLY", edge, strength), hl.inputs["Factor"])
    L.new(result, hl.inputs["A"])
    hl.inputs["B"].default_value = (1.0, 0.92, 0.78, 1.0)
    L.new(hl.outputs["Result"], emit.inputs["Color"])
