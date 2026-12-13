"""Turns the painted, rigged fox character into Cindrel's rigid-part model.

    blender --background <fox_faced2.blend> --python tools/blender/fox_to_cindrel.py

The fox comes from a separate project (one skinned mesh, 25 bones, a painted texture). The game
animates Cindrel as rigid parts on the joints in rig.json, named <Joint>__<what>, with materials
chosen by slot name (art README §5). So this script:
  * rotates the fox to face -Z (Godot) and scales it to rig.json's height (1.6 m);
  * cuts the skinned body into parts by dominant bone weight (Hips, Head, Arm0/1, Leg0/1, Tail0-2),
    growing each cut a couple of rings into its neighbour so a swinging limb leaves no hole;
  * turns the painted white/black texture into the `main` / `accent` slots, face by face;
  * reshapes the fox tail onto the rig's tail joints and adds the flame tip, plus the chest core;
  * writes art/creatures/cindrel.glb and art/creatures/src/cindrel.blend.
The fox source (D:/CLAUDESF/out/fox_faced2.blend and its textures) is not in the repo.
"""
import json
import math
import os
from collections import Counter

import bmesh
import bpy
import numpy as np

HERE = os.path.dirname(os.path.abspath(__file__))
REPO = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(REPO, "art", "creatures")
SRC = os.path.join(OUT, "src")
RIG = json.load(open(os.path.join(HERE, "rig.json")))["cindrel"]
HEIGHT = RIG["height"]                                     # 1.6
JOINT = {j["name"]: np.array(j["xform"][:3]) for j in RIG["joints"]}   # Godot space


def b(g):
    """Godot (x, y, z) -> Blender (x, -z, y); the glTF exporter's +Y up turns it back."""
    return np.array([g[0], -g[2], g[1]], float)


# ---------------------------------------------------------------- 1. read the fox (rest pose)
rig = bpy.data.objects["fox_rig"]
rig.data.pose_position = "REST"
for ob in bpy.data.objects:
    sk = getattr(ob.data, "shape_keys", None) if ob.type == "MESH" else None
    if sk:
        for kb in sk.key_blocks:
            if kb.name != "Basis":
                kb.value = 0.0
bpy.context.view_layer.update()
dg = bpy.context.evaluated_depsgraph_get()


def grab(name, weights=False):
    ob = bpy.data.objects[name]
    me = ob.evaluated_get(dg).to_mesh()
    n = len(me.vertices)
    co = np.empty(n * 3)
    me.vertices.foreach_get("co", co)
    M = np.array(ob.matrix_world)
    co = co.reshape(n, 3) @ M[:3, :3].T + M[:3, 3]
    d = {"co": co, "faces": [list(p.vertices) for p in me.polygons],
         "loops": [(p.loop_start, p.loop_total) for p in me.polygons]}
    if me.uv_layers.active:
        a = np.empty(len(me.loops) * 2)
        me.uv_layers.active.data.foreach_get("uv", a)
        d["uv"] = a.reshape(-1, 2)
    try:
        a = np.empty(len(me.loops) * 3)
        me.corner_normals.foreach_get("vector", a)
        d["nrm"] = a.reshape(-1, 3) @ M[:3, :3].T
    except Exception:
        d["nrm"] = None
    if weights:
        names = [g.name for g in ob.vertex_groups]
        d["w"] = [[(names[g.group], g.weight) for g in v.groups] for v in ob.data.vertices]
    return d


low = grab("fox_low", weights=True)
eyes = {n: grab(n) for n in ("fox_eye_L", "fox_eye_R")}
lids = [grab(n) for n in ("fox_lid_up_L", "fox_lid_up_R", "fox_lid_lo_L", "fox_lid_lo_R")]
mouth = grab("fox_mouth_in")
bones = {bn.name: (np.array(rig.matrix_world @ bn.head_local), np.array(rig.matrix_world @ bn.tail_local))
         for bn in rig.data.bones}

ALBEDO_PATH = bpy.path.abspath(bpy.data.images["fox_albedo"].filepath)

# ---------------------------------------------------------------- 2. fox -> Cindrel frame
ZMIN, ZMAX = low["co"][:, 2].min(), low["co"][:, 2].max()
S = HEIGHT / (ZMAX - ZMIN)
CY = bones["hips"][0][1] + 0.02          # body centre front-to-back (spine y)


def tf(p):
    p = np.asarray(p, float)
    o = np.empty_like(p)
    o[..., 0] = -S * p[..., 0]
    o[..., 1] = -S * (p[..., 1] - CY)
    o[..., 2] = S * (p[..., 2] - ZMIN)
    return o


def tfn(n):
    o = np.array(n, float)
    o[..., 0] *= -1
    o[..., 1] *= -1
    return o


for d in [low, mouth, *eyes.values(), *lids]:
    d["co"] = tf(d["co"])
    if d["nrm"] is not None:
        d["nrm"] = tfn(d["nrm"])
bones = {k: (tf(h), tf(t)) for k, (h, t) in bones.items()}

# ---------------------------------------------------------------- 3. which part each vertex belongs to
GROUP = {"hips": "Hips", "spine": "Hips", "chest": "Hips", "head": "Head", "jaw": "Head",
         "upperarm.R": "Arm0", "forearm.R": "Arm0", "hand.R": "Arm0",
         "upperarm.L": "Arm1", "forearm.L": "Arm1", "hand.L": "Arm1",
         "thigh.R": "Leg0", "shin.R": "Leg0", "foot.R": "Leg0",
         "thigh.L": "Leg1", "shin.L": "Leg1", "foot.L": "Leg1",
         "tail.1": "Tail", "tail.2": "Tail"}
vpart = []
for ws in low["w"]:
    acc = Counter()
    for g, wt in ws:
        if g in GROUP:
            acc[GROUP[g]] += wt
    vpart.append(acc.most_common(1)[0][0] if acc else "Hips")
vpart = np.array(vpart)

# ---------------------------------------------------------------- 4. tail: reshape onto the rig's tail
A = bones["tail.1"][0]
B = bones["tail.1"][1]
C = bones["tail.2"][1]


def bez2(p0, p1, p2, n):
    t = np.linspace(0, 1, n)[:, None]
    return (1 - t) ** 2 * p0 + 2 * (1 - t) * t * p1 + t ** 2 * p2


def catmull(pts, n):
    pts = [np.array(p, float) for p in pts]
    ext = [2 * pts[0] - pts[1]] + pts + [2 * pts[-1] - pts[-2]]
    out = []
    per = max(n // (len(pts) - 1), 2)
    for i in range(1, len(ext) - 2):
        p0, p1, p2, p3 = ext[i - 1], ext[i], ext[i + 1], ext[i + 2]
        for t in np.linspace(0, 1, per, endpoint=False):
            out.append(0.5 * ((2 * p1) + (-p0 + p2) * t + (2 * p0 - 5 * p1 + 4 * p2 - p3) * t ** 2
                              + (-p0 + 3 * p1 - 3 * p2 + p3) * t ** 3))
    out.append(ext[-2])
    return np.array(out)


def by_arclength(curve, n):
    seg = np.linalg.norm(np.diff(curve, axis=0), axis=1)
    s = np.concatenate([[0], np.cumsum(seg)])
    s /= s[-1]
    u = np.linspace(0, 1, n)
    return np.stack([np.interp(u, s, curve[:, k]) for k in range(3)], axis=1)


N = 400
old = by_arclength(bez2(A, B, C, 600), N)
dA = (B - A) / np.linalg.norm(B - A)
# target path: leaves the body as the fox tail does, then runs back through the rig's tail joints
J1, J2 = b(JOINT["Tail1"]), b(JOINT["Tail2"])
tgt_pts = [A, A + dA * 0.07, np.array([0, -0.45, 0.575]), np.array([0, J1[1], 0.56]),
           np.array([0, J2[1], 0.535]), np.array([0, -1.08, 0.545])]
new = by_arclength(catmull(tgt_pts, 600), N)


def frames(curve):
    t = np.gradient(curve, axis=0)
    t /= np.linalg.norm(t, axis=1)[:, None]
    nrm = np.stack([np.zeros(len(t)), -t[:, 2], t[:, 1]], axis=1)    # perpendicular, in the y-z plane
    nrm /= np.linalg.norm(nrm, axis=1)[:, None]
    return t, nrm


tO, nO = frames(old)
tN, nN = frames(new)
X = np.array([1.0, 0, 0])
tail_v = np.where(vpart == "Tail")[0]
kidx = np.zeros(len(low["co"]), int)


def reshape_vec(vecs, ks):
    """Express vectors in the old tail frame at ks and rebuild them in the new one."""
    a = np.einsum("ij,ij->i", vecs, nO[ks])
    c = np.einsum("ij,ij->i", vecs, tO[ks])
    return a[:, None] * nN[ks] + vecs[:, 0:1] * X + c[:, None] * tN[ks]


pts = low["co"][tail_v]
dist = np.linalg.norm(pts[:, None, :] - old[None, :, :], axis=2)
ks = dist.argmin(1)
kidx[tail_v] = ks
rel = pts - old[ks]
low["co"][tail_v] = new[ks] + reshape_vec(rel, ks)
TAIL_K = kidx            # per vertex: nearest tail-curve sample (for normals)

# ---------------------------------------------------------------- 5. faces -> parts and slots
THR = 0.0   # (the fur keeps its painted texture; only the face and flame use slot materials)
face_part, face_slot = [], []
for f, (ls, lt) in zip(low["faces"], low["loops"]):
    cnt = Counter(vpart[i] for i in f)
    part = cnt.most_common(1)[0][0]
    if part == "Tail":
        y = low["co"][f][:, 1].mean()
        part = "Tail0" if y > J1[1] else ("Tail1" if y > J2[1] else "Tail2")
    face_part.append(part)
    face_slot.append("fox_fur")
face_part = np.array(face_part)
face_slot = np.array(face_slot)

# faces around each vertex, to grow every part a little way into its neighbours
vfaces = [[] for _ in low["co"]]
for fi, f in enumerate(low["faces"]):
    for v in f:
        vfaces[v].append(fi)


def grow(ids, rings):
    ids = set(ids)
    for _ in range(rings):
        verts = {v for fi in ids for v in low["faces"][fi]}
        ids |= {fi for v in verts for fi in vfaces[v]}
    return sorted(ids)


PARTS = ["Hips", "Head", "Arm0", "Arm1", "Leg0", "Leg1", "Tail0", "Tail1", "Tail2"]
RINGS = {"Hips": 0, "Head": 1, "Arm0": 2, "Arm1": 2, "Leg0": 2, "Leg1": 2, "Tail0": 1, "Tail1": 1, "Tail2": 1}
part_faces = {p: grow(np.where(face_part == p)[0], RINGS[p]) for p in PARTS}

# ---------------------------------------------------------------- 6. build the new scene
bpy.ops.wm.read_factory_settings(use_empty=True)
COLORS = {"main": (0.9, 0.9, 0.88, 1), "accent": (0.04, 0.04, 0.045, 1), "glow": (1.0, 0.263, 0.013, 1),
          "eye": (1.0, 0.263, 0.013, 1), "sclera": (0.933, 0.911, 0.828, 1), "pupil": (0.002, 0.002, 0.004, 1)}
_mats = {}


def material(slot):
    if slot not in _mats:
        m = bpy.data.materials.new(slot)
        m.use_nodes = True
        bsdf = m.node_tree.nodes.get("Principled BSDF")
        c = COLORS.get(slot, (0.8, 0.8, 0.8, 1))
        if slot == "fox_fur":   # the painted coat; not a game slot, so the game keeps it as imported
            tex = m.node_tree.nodes.new("ShaderNodeTexImage")
            tex.image = bpy.data.images.load(ALBEDO_PATH)
            m.node_tree.links.new(tex.outputs["Color"], bsdf.inputs["Base Color"])
            bsdf.inputs["Roughness"].default_value = 0.8
            _mats[slot] = m
            return m
        if bsdf:
            bsdf.inputs["Base Color"].default_value = c
            if slot in ("glow", "eye"):
                bsdf.inputs["Emission Color"].default_value = c
                bsdf.inputs["Emission Strength"].default_value = 2.0
        m.diffuse_color = c
        _mats[slot] = m
    return _mats[slot]


made = []


def make(name, verts, faces, slots, loop_normals=None, uvs=None):
    """verts: Blender-space array; faces: index lists; slots: a slot name per face."""
    me = bpy.data.meshes.new(name)
    me.from_pydata(np.asarray(verts).tolist(), [], faces)
    if uvs is not None:
        me.uv_layers.new(name="UVMap").data.foreach_set("uv", np.asarray(uvs, float).ravel())
    used = sorted(set(slots))
    for s in used:
        me.materials.append(material(s))
    me.polygons.foreach_set("material_index", [used.index(s) for s in slots])
    me.polygons.foreach_set("use_smooth", [True] * len(faces))
    me.update()
    if loop_normals is not None:
        try:
            me.normals_split_custom_set([tuple(x) for x in loop_normals])
        except Exception as e:  # noqa: BLE001
            print("custom normals skipped:", e)
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    made.append(ob)
    return ob


def tris(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)


def extract(d, face_ids, slot_of, normals=True):
    """A compact mesh from a subset of d's faces (vertices copied, loop normals carried over)."""
    remap, verts, faces, slots, nrm, uvs = {}, [], [], [], [], []
    for fi in face_ids:
        f = d["faces"][fi]
        ls_, lt_ = d["loops"][fi]
        if "uv" in d:
            uvs.extend(d["uv"][ls_:ls_ + lt_])
        row = []
        for v in f:
            if v not in remap:
                remap[v] = len(verts)
                verts.append(d["co"][v])
            row.append(remap[v])
        faces.append(row)
        slots.append(slot_of(fi))
        if normals and d["nrm"] is not None:
            ls, lt = d["loops"][fi]
            nrm.extend(d["nrm"][ls:ls + lt])
    extract.uv = np.array(uvs)   # per loop, in face order (the body parts use it)
    return np.array(verts), faces, slots, (np.array(nrm) if nrm else None)


# the skinned body, cut into the rig's parts
low_nrm = low["nrm"]
if low_nrm is not None:
    # tail normals follow the reshaped tail
    for fi, f in enumerate(low["faces"]):
        if vpart[f[0]] == "Tail":
            ls, lt = low["loops"][fi]
            ks_ = TAIL_K[f]
            low_nrm[ls:ls + lt] = reshape_vec(low_nrm[ls:ls + lt], ks_ if lt == len(f) else ks_[:lt])
    low["nrm"] = low_nrm
for p in PARTS:
    V, F, SL, NR = extract(low, part_faces[p], lambda fi: face_slot[fi])
    what = {"Hips": "body", "Head": "head"}.get(p, p.rstrip("01").lower() if p.startswith(("Arm", "Leg")) else "tail")
    ob = make(f"{p}__{what}", V, F, SL, NR, uvs=extract.uv)

# eyes: sclera / iris (ember) / pupil by the eye texture's latitude bands
def eye_slot(d):
    def pick(fi):
        ls, lt = d["loops"][fi]
        v = d["uv"][ls:ls + lt][:, 1].mean()
        return "pupil" if v > 0.875 else ("dark" if v > 0.80 else "sclera")   # dark = umber iris
    return pick


for nme, d in eyes.items():
    V, F, SL, NR = extract(d, range(len(d["faces"])), eye_slot(d))
    make(f"Head__{nme[4:].lower()}", V, F, SL, NR)


def merged(ds, slot):
    V, F, SL = [], [], []
    for d in ds:
        v, f, s, _ = extract(d, range(len(d["faces"])), lambda fi: slot, normals=False)
        F += [[i + len(V) for i in row] for row in f]
        V += list(v)
        SL += s
    return np.array(V), F, SL


V, F, SL = merged(lids, "pupil")      # near-black, like the mask they sit in
make("Head__lids", V, F, SL)
V, F, SL = merged([mouth], "pupil")
make("Head__mouth", V, F, SL)


# flame tip and chest core
def cone(a, r, tip, segs=8):
    """A low-poly cone with a slightly domed base: a ring, a point, a back point."""
    a, tip = np.array(a, float), np.array(tip, float)
    ax = tip - a
    ax /= np.linalg.norm(ax)
    u = np.cross(ax, [1.0, 0, 0] if abs(ax[0]) < 0.9 else [0, 1.0, 0])
    u /= np.linalg.norm(u)
    w = np.cross(ax, u)
    verts = [a + (u * math.cos(2 * math.pi * k / segs) + w * math.sin(2 * math.pi * k / segs)) * r
             for k in range(segs)] + [tip, a - ax * r * 0.6]
    faces = []
    for k in range(segs):
        k2 = (k + 1) % segs
        faces += [[k, k2, segs], [k2, k, segs + 1]]
    return verts, faces


tail_end = np.array([0, -1.06, 0.545])      # where the reshaped tail ends (Blender space)
flame_defs = [   # (base, radius, tip) in Godot-style offsets from the tail end: up and back
    ((0, 0, 0.0), 0.12, (0.0, -0.20, 0.34)),
    ((0.05, -0.01, 0.0), 0.075, (0.14, -0.14, 0.24)),
    ((-0.05, -0.01, 0.0), 0.07, (-0.12, -0.04, 0.20)),
]
V, F, SL = [], [], []
for base, r, t in flame_defs:
    v, f = cone(tail_end + base, r, tail_end + t)
    F += [[i + len(V) for i in row] for row in f]
    V += v
    SL += ["glow"] * len(f)
v, f = cone(tail_end + (0, -0.02, 0.0), 0.06, tail_end + (0, -0.14, 0.2))
F += [[i + len(V) for i in row] for row in f]
V += v
SL += ["eye"] * len(f)
make("Tail2__flame", np.array(V), F, SL)

core_z = 0.95
near = low["co"][(abs(low["co"][:, 0]) < 0.05) & (abs(low["co"][:, 2] - core_z) < 0.04)]
core_y = near[:, 1].max()
bm = bmesh.new()
bmesh.ops.create_uvsphere(bm, u_segments=12, v_segments=6, radius=1.0)
bmesh.ops.triangulate(bm, faces=bm.faces[:])
cv = np.array([(v.co.x * 0.05, v.co.y * 0.035 + core_y - 0.006, v.co.z * 0.05 + core_z) for v in bm.verts])
cf = [[v.index for v in f.verts] for f in bm.faces]
bm.free()
make("Hips__core", cv, cf, ["glow"] * len(cf))

# ---------------------------------------------------------------- 7. export and report
os.makedirs(SRC, exist_ok=True)
bpy.ops.object.select_all(action="DESELECT")
for ob in made:
    ob.select_set(True)
bpy.context.view_layer.objects.active = made[0]
bpy.ops.export_scene.gltf(filepath=os.path.join(OUT, "cindrel.glb"), export_format="GLB", export_yup=True,
                          export_apply=True, export_animations=False, export_cameras=False,
                          export_lights=False, use_selection=True)
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=os.path.join(SRC, "cindrel.blend"), compress=True)

total = 0
for ob in made:
    t = tris(ob)
    total += t
    co = np.array([v.co[:] for v in ob.data.vertices])
    print(f"  {ob.name:14s} {t:6d} tris  x {co[:,0].min():+.2f}..{co[:,0].max():+.2f}  "
          f"front {co[:,1].min():+.2f}..{co[:,1].max():+.2f}  up {co[:,2].min():.2f}..{co[:,2].max():.2f}")
allv = np.concatenate([np.array([v.co[:] for v in ob.data.vertices]) for ob in made])
print(f"cindrel: {total} triangles, {len(made)} parts, height {allv[:,2].max():.3f}, "
      f"fur faces {len(face_slot)}")
paw = low["co"][(vpart == "Arm0") & (low["co"][:, 2] < 0.68)]
print("right paw centre (Blender frame):", paw.mean(0).round(3), " Godot:", [round(paw.mean(0)[0], 3), round(paw.mean(0)[2], 3), round(-paw.mean(0)[1], 3)])
