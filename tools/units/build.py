"""Build painted unit models with headless Blender.

    python3 tools/units/build.py human_knight [more models...]   # or: all

Writes assets/units/<model>/{<model>.glb, albedo.png, mask.png}. ModelFactory loads them
automatically in place of the code-built meshes; recipes live in tools/units/recipes/.
"""
import importlib.util
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
sys.path.insert(0, HERE)
import kit  # noqa: E402


import lib  # noqa: E402


def build(model):
    path = os.path.join(HERE, "recipes", model + ".py")
    if os.path.exists(path):
        spec = importlib.util.spec_from_file_location(model, path)
        mod = importlib.util.module_from_spec(spec)
        spec.loader.exec_module(mod)
        u = kit.Unit(model, tri_budget=getattr(mod, "TRIS", 2400), tex=getattr(mod, "TEX", 512), bulk=getattr(mod, "BULK", 1.0))
        mod.build(u)
    else:
        sp = lib.SPECS[model]          # generic biped from the spec table
        u = kit.Unit(model, tri_budget=sp["tris"], tex=sp["tex"], bulk=sp["bulk"])
        lib.build_biped(u, sp)
    u.finish(os.path.join(ROOT, "assets", "units", model))


def all_models():
    rec = {f[:-3] for f in os.listdir(os.path.join(HERE, "recipes")) if f.endswith(".py")}
    return sorted(rec | set(lib.SPECS))


if __name__ == "__main__":
    names = sys.argv[1:]
    if names == ["all"]:
        names = all_models()
    for n in names:
        build(n)
