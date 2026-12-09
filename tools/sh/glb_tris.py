"""Triangle count of each .glb, per mesh with -v.
Usage: $BPY tools/sh/glb_tris.py [-v] art/creatures/*.glb"""
import sys
import bpy

verbose = "-v" in sys.argv
for f in [a for a in sys.argv[1:] if a.endswith(".glb")]:
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.gltf(filepath=f)
    parts = [(o.name, sum(len(p.vertices) - 2 for p in o.data.polygons))
             for o in bpy.data.objects if o.type == "MESH"]
    print(f"{f.split('/')[-1]:28s} {sum(t for _, t in parts):6d} triangles, {len(parts)} meshes")
    if verbose:
        for n, t in sorted(parts, key=lambda x: -x[1]):
            print(f"    {n:28s} {t:6d}")
