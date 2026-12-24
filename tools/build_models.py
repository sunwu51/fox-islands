"""Generates every 3D model and icon of the game with Blender.

blender --background --factory-startup --python-exit-code 1 \
    --python tools/build_models.py -- <project dir> [preview dir]

Blender is Z-up and models face +Y, which becomes -Z (forward) in Godot.
Name suffixes such as -col and -convcolonly make Godot create collision shapes on import.
"""
import math
import os
import random
import sys

import bmesh
import bpy
from mathutils import Euler, Matrix, Vector

ARGS = sys.argv[sys.argv.index("--") + 1:]
ROOT = ARGS[0]
PREVIEW = ARGS[1] if len(ARGS) > 1 else None
MODELS = os.path.join(ROOT, "assets", "models")
ICONS = os.path.join(ROOT, "assets", "icons")

COLORS = {
    "fox": "EE7A2B", "fox_dark": "5A3423", "cream": "FFF0DC", "black": "1E1A1F", "scarf": "2F8FD8",
    "grass_a": "83C84E", "grass_b": "74BC47", "grass_edge": "579D3A",
    "dirt_a": "A06F47", "dirt_b": "8D5F3C", "rock_a": "918E99", "rock_b": "7D7A86",
    "bark": "7A5236", "leaf_a": "4FA64B", "leaf_b": "66BC58", "pine_a": "2F7F57", "pine_b": "3C9669",
    "wood_a": "C9935A", "wood_b": "B57F48", "wood_dark": "7C5230", "metal": "8E98A6",
    "gold": "FFB81C", "gold_light": "FFDA5C", "red": "E2483D", "white": "FFFFFF",
    "stone": "C4C1CC", "petal_a": "FF8FB1", "petal_b": "FFD84D", "flag_off": "B8BCC6",
}


def linear(hex_color):
    values = [int(hex_color[i:i + 2], 16) / 255 for i in (0, 2, 4)]
    return [v / 12.92 if v <= 0.04045 else ((v + 0.055) / 1.055) ** 2.4 for v in values]


def material(name):
    found = bpy.data.materials.get(name)
    if found:
        return found
    mat = bpy.data.materials.new(name)
    mat.use_nodes = True
    bsdf = next(n for n in mat.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    bsdf.inputs["Base Color"].default_value = (*linear(COLORS[name]), 1.0)
    shiny = name.startswith("gold")
    bsdf.inputs["Roughness"].default_value = 0.35 if shiny else 0.85
    if shiny:
        # A faint glow keeps coins easy to spot in the shade.
        bsdf.inputs["Emission Color"].default_value = (*linear(COLORS[name]), 1.0)
        bsdf.inputs["Emission Strength"].default_value = 0.4
    return mat


class Shape:
    """Collects coloured primitives into one flat-shaded mesh object."""

    def __init__(self):
        self.bm = bmesh.new()
        self.slots = []

    def slot(self, color):
        if color not in self.slots:
            self.slots.append(color)
        return self.slots.index(color)

    def _place(self, verts, color, loc, rot, scale, jitter=0.0, seed=0):
        rng = random.Random(seed)
        matrix = Matrix.LocRotScale(Vector(loc), Euler(rot), Vector(scale))
        for v in verts:
            offset = Vector((rng.uniform(-1, 1), rng.uniform(-1, 1), rng.uniform(-1, 1))) * jitter
            v.co = matrix @ (v.co + offset)
        index = self.slot(color)
        for face in {f for v in verts for f in v.link_faces}:
            face.material_index = index
        return self

    def ball(self, color, loc, size, rot=(0, 0, 0), detail=2, jitter=0.0, seed=0):
        verts = bmesh.ops.create_icosphere(self.bm, subdivisions=detail, radius=1.0)["verts"]
        return self._place(verts, color, loc, rot, size, jitter, seed)

    def box(self, color, loc, size, rot=(0, 0, 0)):
        verts = bmesh.ops.create_cube(self.bm, size=1.0)["verts"]
        return self._place(verts, color, loc, rot, size)

    def cone(self, color, loc, r1, r2, depth, seg=10, rot=(0, 0, 0), scale=(1, 1, 1)):
        verts = bmesh.ops.create_cone(self.bm, cap_ends=True, segments=seg, radius1=max(r1, 0.002),
                                      radius2=max(r2, 0.002), depth=depth)["verts"]
        return self._place(verts, color, loc, rot, scale)

    def face(self, color, verts):
        self.bm.faces.new(verts).material_index = self.slot(color)

    def cloth(self, color, loc, length, height, wave=0.12, columns=9):
        """A wavy flag that starts at loc and extends along +X."""
        rows = []
        for i in range(columns):
            t = i / (columns - 1)
            y = wave * math.sin(t * 6.0) * t
            x, z = t * length, height / 2 * (1 - 0.15 * t)
            rows.append([self.bm.verts.new(Vector(loc) + Vector(p)) for p in
                         ((x, y - 0.02, -z), (x, y + 0.02, -z), (x, y + 0.02, z), (x, y - 0.02, z))])
        for a, b in zip(rows, rows[1:]):
            for i in range(4):
                j = (i + 1) % 4
                self.face(color, (a[i], a[j], b[j], b[i]))
        self.face(color, rows[0])
        self.face(color, rows[-1])
        return self

    def build(self, name, origin=(0, 0, 0)):
        bmesh.ops.recalc_face_normals(self.bm, faces=list(self.bm.faces))
        bmesh.ops.translate(self.bm, verts=list(self.bm.verts), vec=-Vector(origin))
        mesh = bpy.data.meshes.new(name)
        self.bm.to_mesh(mesh)
        self.bm.free()
        for color in self.slots:
            mesh.materials.append(material(color))
        obj = bpy.data.objects.new(name, mesh)
        obj.location = origin
        bpy.context.scene.collection.objects.link(obj)
        return obj


# --- Characters -------------------------------------------------------------

def fox():
    body = Shape()
    body.ball("fox", (0, 0, 0.66), (0.29, 0.25, 0.35))
    body.ball("cream", (0, 0.075, 0.63), (0.21, 0.205, 0.28))
    body.cone("scarf", (0, 0, 0.93), 0.27, 0.23, 0.13, seg=12)
    body.box("scarf", (0.15, 0.235, 0.80), (0.12, 0.05, 0.28), rot=(0.18, -0.15, 0))

    head = Shape()
    head.ball("fox", (0, 0, 1.22), (0.37, 0.32, 0.30))
    for side in (-1, 1):
        head.ball("cream", (side * 0.17, 0.14, 1.12), (0.19, 0.18, 0.14))
        head.ball("black", (side * 0.145, 0.285, 1.27), (0.045, 0.035, 0.068))
        head.ball("white", (side * 0.145 + 0.015, 0.318, 1.295), (0.014, 0.010, 0.018), detail=1)
        tilt = (0.0, side * 0.28, 0.0)
        head.cone("fox", (side * 0.23, -0.02, 1.53), 0.155, 0.045, 0.27, seg=6, rot=tilt, scale=(1, 0.6, 1))
        head.cone("fox_dark", (side * 0.283, -0.02, 1.715), 0.046, 0.0, 0.12, seg=6, rot=tilt, scale=(1, 0.6, 1))
        head.cone("cream", (side * 0.23, 0.055, 1.50), 0.09, 0.0, 0.22, seg=6, rot=tilt, scale=(1, 0.45, 1))
    head.cone("cream", (0, 0.36, 1.13), 0.15, 0.06, 0.24, seg=8, rot=(-math.pi / 2, 0, 0), scale=(1, 1, 0.8))
    head.ball("black", (0, 0.49, 1.155), (0.055, 0.045, 0.045))

    parts = [body.build("Body", (0, 0, 0.45)), head.build("Head", (0, 0, 0.98))]
    for label, side in (("L", -1), ("R", 1)):
        arm = Shape()
        arm.cone("fox", (side * 0.33, 0, 0.74), 0.075, 0.06, 0.28, seg=8, rot=(0, -side * 0.28, 0))
        arm.ball("fox_dark", (side * 0.375, 0.01, 0.58), (0.085, 0.09, 0.085))
        parts.append(arm.build("Arm" + label, (side * 0.27, 0, 0.87)))
        leg = Shape()
        leg.cone("fox", (side * 0.14, 0, 0.30), 0.085, 0.11, 0.30, seg=8)
        leg.ball("fox_dark", (side * 0.14, 0.05, 0.085), (0.11, 0.16, 0.085))
        parts.append(leg.build("Leg" + label, (side * 0.14, 0, 0.42)))

    tail = Shape()
    tail.ball("fox", (0, -0.32, 0.50), (0.09, 0.15, 0.09), rot=(-0.3, 0, 0))
    tail.ball("fox", (0, -0.52, 0.60), (0.15, 0.21, 0.15), rot=(-0.7, 0, 0))
    tail.ball("cream", (0, -0.66, 0.78), (0.115, 0.17, 0.12), rot=(-1.0, 0, 0))
    parts.append(tail.build("Tail", (0, -0.20, 0.48)))
    return parts


# --- Terrain ----------------------------------------------------------------

def island(name, radius, seed):
    """A floating island whose walkable top is exactly at height 0."""
    rng = random.Random(seed)
    shape = Shape()
    count = max(11, int(radius * 4))
    depth = radius * 0.85 + 0.8
    wobble = [1 + rng.uniform(-0.07, 0.04) for _ in range(count)]
    # radius factor, height, sideways noise, colours of the band above this ring
    rings = [
        (0.52, 0.0, 0.05, None),
        (0.97, 0.0, 0.0, ("grass_a", "grass_b")),
        (1.00, -0.10, 0.0, ("grass_a", "grass_b")),
        (0.99, -0.40, 0.02, ("grass_edge",)),
        (0.90, -0.44, 0.02, ("grass_edge",)),
        (0.78, -0.44 - depth * 0.25, 0.05, ("dirt_a", "dirt_b")),
        (0.52, -0.44 - depth * 0.55, 0.08, ("dirt_a", "dirt_b", "rock_b")),
        (0.24, -0.44 - depth * 0.85, 0.06, ("rock_a", "rock_b")),
    ]
    rows = []
    for factor, height, noise, _ in rings:
        row = []
        for i in range(count):
            angle = math.tau * i / count
            r = radius * factor * wobble[i] * (1 + rng.uniform(-noise, noise))
            z = height + (rng.uniform(-0.12, 0.12) * radius * 0.3 if noise >= 0.05 and height < 0 else 0)
            row.append(shape.bm.verts.new((math.cos(angle) * r, math.sin(angle) * r, z)))
        rows.append(row)
    center = shape.bm.verts.new((0, 0, 0))
    tip = shape.bm.verts.new((rng.uniform(-0.1, 0.1) * radius, rng.uniform(-0.1, 0.1) * radius, -0.44 - depth))
    for i in range(count):
        j = (i + 1) % count
        shape.face(rng.choice(("grass_a", "grass_b")), (center, rows[0][i], rows[0][j]))
        shape.face(rng.choice(("rock_a", "rock_b")), (tip, rows[-1][i], rows[-1][j]))
        for (upper, lower, ring) in zip(rows, rows[1:], rings[1:]):
            a, b, c, d = upper[i], upper[j], lower[j], lower[i]
            first, second = ((a, b, c), (a, c, d)) if rng.random() < 0.5 else ((a, b, d), (b, c, d))
            shape.face(rng.choice(ring[3]), first)
            shape.face(rng.choice(ring[3]), second)
    return [shape.build(name + "-col")]


# --- Props ------------------------------------------------------------------

def trunk_collision(name, height):
    return Shape().cone("bark", (0, 0, height / 2), 0.22, 0.22, height, seg=8).build(name + "_trunk-convcolonly")


def tree():
    s = Shape()
    s.cone("bark", (0, 0, 0.6), 0.18, 0.11, 1.3, seg=7)
    s.ball("leaf_a", (0, 0, 1.75), (0.85, 0.85, 0.75), jitter=0.07, seed=1)
    s.ball("leaf_b", (0.35, 0.2, 2.25), (0.58, 0.58, 0.52), jitter=0.07, seed=2)
    s.ball("leaf_b", (-0.42, -0.15, 2.05), (0.5, 0.5, 0.45), jitter=0.07, seed=3)
    return [s.build("tree"), trunk_collision("tree", 1.8)]


def pine():
    s = Shape()
    s.cone("bark", (0, 0, 0.35), 0.16, 0.12, 0.8, seg=7)
    for i, (r, z, h) in enumerate(((0.95, 1.05, 1.0), (0.75, 1.7, 0.95), (0.52, 2.35, 0.95))):
        s.cone("pine_a" if i % 2 == 0 else "pine_b", (0, 0, z), r, 0.04, h, seg=8, rot=(0, 0, i * 0.4))
    return [s.build("pine"), trunk_collision("pine", 2.2)]


def rock():
    s = Shape()
    s.ball("rock_a", (0, 0, 0.22), (0.62, 0.5, 0.42), detail=1, jitter=0.16, seed=4)
    s.ball("rock_b", (0.52, 0.22, 0.1), (0.3, 0.28, 0.24), detail=1, jitter=0.14, seed=5)
    return [s.build("rock-convcol")]


def grass():
    s = Shape()
    rng = random.Random(6)
    for i in range(7):
        a = math.tau * i / 7
        s.cone("grass_edge" if i % 2 else "leaf_b", (math.cos(a) * 0.1, math.sin(a) * 0.1, 0.13), 0.035, 0.0,
               0.28 + rng.uniform(-0.06, 0.08), seg=4, rot=(-math.sin(a) * 0.35, math.cos(a) * 0.35, 0))
    return [s.build("grass")]


def flower(name, petal, middle):
    s = Shape()
    s.cone("leaf_a", (0, 0, 0.15), 0.02, 0.02, 0.32, seg=5)
    for i in range(5):
        a = math.tau * i / 5
        s.ball(petal, (math.cos(a) * 0.075, math.sin(a) * 0.075, 0.32), (0.06, 0.06, 0.025), detail=1)
    s.ball(middle, (0, 0, 0.335), (0.045, 0.045, 0.035), detail=1)
    return [s.build(name)]


def crate():
    s = Shape()
    s.box("wood_a", (0, 0, 0.5), (0.92, 0.92, 0.92))
    for a in (-1, 1):
        for b in (-1, 1):
            s.box("wood_dark", (a * 0.44, b * 0.44, 0.5), (0.12, 0.12, 1.0))
            s.box("wood_dark", (0, a * 0.44, 0.5 + b * 0.44), (0.76, 0.12, 0.12))
            s.box("wood_dark", (a * 0.44, 0, 0.5 + b * 0.44), (0.12, 0.76, 0.12))
    return [s.build("crate-convcol")]


def platform():
    s = Shape()
    for i in range(5):
        s.box("wood_a" if i % 2 == 0 else "wood_b", (0, (i - 2) * 0.6, -0.08), (3.0, 0.57, 0.16))
    for side in (-1, 1):
        s.box("wood_dark", (side * 1.1, 0, -0.25), (0.22, 2.9, 0.18))
        for end in (-1, 1):
            s.box("metal", (side * 1.36, end * 1.36, -0.09), (0.32, 0.32, 0.2))
    return [s.build("platform")]


def mushroom():
    stem = Shape().cone("cream", (0, 0, 0.25), 0.3, 0.22, 0.5, seg=10)
    cap = Shape()
    cap.cone("cream", (0, 0, 0.47), 0.5, 0.86, 0.1, seg=16)
    cap.cone("red", (0, 0, 0.61), 0.86, 0.74, 0.18, seg=16)
    cap.cone("red", (0, 0, 0.785), 0.74, 0.4, 0.17, seg=16)
    cap.cone("red", (0, 0, 0.90), 0.4, 0.02, 0.06, seg=16)
    for angle, r, z, size in ((0.3, 0.60, 0.79, 0.14), (1.6, 0.62, 0.78, 0.11), (2.7, 0.58, 0.80, 0.15),
                              (4.0, 0.62, 0.78, 0.12), (5.2, 0.58, 0.80, 0.14), (0.9, 0.12, 0.905, 0.15)):
        cap.ball("white", (math.cos(angle) * r, math.sin(angle) * r, z), (size, size, size * 0.45),
                 rot=(-math.sin(angle) * 0.45 * (r > 0.3), math.cos(angle) * 0.45 * (r > 0.3), 0))
    return [stem.build("mushroom_stem"), cap.build("mushroom_cap", (0, 0, 0.42))]


def coin():
    turn = (math.pi / 2, 0, 0)
    s = Shape()
    s.cone("gold", (0, 0, 0), 0.36, 0.36, 0.09, seg=20, rot=turn)
    s.cone("gold_light", (0, 0, 0), 0.27, 0.27, 0.12, seg=20, rot=turn)
    s.box("gold", (0, 0, 0), (0.2, 0.15, 0.2), rot=(0, math.pi / 4, 0))
    return [s.build("coin")]


def checkpoint():
    post = Shape()
    post.cone("rock_a", (0, 0, 0.1), 0.34, 0.24, 0.2, seg=8)
    post.cone("wood_dark", (0, 0, 1.0), 0.06, 0.05, 1.8, seg=8)
    post.ball("gold", (0, 0, 1.95), (0.09, 0.09, 0.09))
    flag = Shape().cloth("flag_off", (0.05, 0, 1.62), 0.8, 0.5, wave=0.08)
    return [post.build("checkpoint_post"), flag.build("checkpoint_flag", (0, 0, 1.62))]


def goal():
    base = Shape()
    base.cone("stone", (0, 0, 0.04), 1.65, 1.55, 0.08, seg=20)
    base.cone("gold", (0, 0, 0.06), 1.15, 1.1, 0.08, seg=20)
    base.cone("stone", (0, 0, 0.08), 0.95, 0.9, 0.08, seg=20)
    base.cone("rock_a", (0, 0, 0.2), 0.32, 0.22, 0.3, seg=8)
    base.cone("white", (0, 0, 2.3), 0.08, 0.06, 4.3, seg=10)
    base.ball("gold", (0, 0, 4.5), (0.18, 0.18, 0.18))
    flag = Shape().cloth("red", (0.06, 0, 3.75), 1.9, 1.15, wave=0.16)
    return [base.build("goal_base"), flag.build("goal_flag", (0, 0, 3.75))]


def cloud(name, seed):
    s = Shape()
    rng = random.Random(seed)
    for i in range(5):
        x = (i - 2) * 1.5 + rng.uniform(-0.3, 0.3)
        r = 1.7 - abs(i - 2) * 0.42 + rng.uniform(-0.15, 0.15)
        s.ball("white", (x, rng.uniform(-0.5, 0.5), r * 0.3), (r, r * 0.85, r * 0.62), jitter=0.05, seed=seed + i)
    return [s.build(name)]


# --- Output -----------------------------------------------------------------

def export(name, objects):
    bpy.ops.object.select_all(action="DESELECT")
    for obj in objects:
        obj.select_set(True)
    bpy.ops.export_scene.gltf(filepath=os.path.join(MODELS, name + ".glb"), export_format="GLB",
                              use_selection=True, export_animations=False)


def setup_studio():
    scene = bpy.context.scene
    scene.render.engine = "BLENDER_EEVEE"
    scene.eevee.taa_render_samples = 16
    scene.view_settings.view_transform = "Standard"
    scene.render.film_transparent = True
    world = bpy.data.worlds.new("Studio")
    world.use_nodes = True
    background = next((n for n in world.node_tree.nodes if n.type == "BACKGROUND"), None)
    if background:
        background.inputs[0].default_value = (0.75, 0.85, 1.0, 1.0)
        background.inputs[1].default_value = 0.6
    scene.world = world
    sun = bpy.data.objects.new("StudioSun", bpy.data.lights.new("StudioSun", "SUN"))
    sun.data.energy = 3.0
    sun.rotation_euler = (math.radians(-45), math.radians(25), 0)
    scene.collection.objects.link(sun)
    camera = bpy.data.objects.new("StudioCamera", bpy.data.cameras.new("StudioCamera"))
    scene.collection.objects.link(camera)
    scene.camera = camera


def render(path, objects, eye, target, size, lens=60):
    scene = bpy.context.scene
    for obj in scene.objects:
        if obj.type == "MESH":
            obj.hide_render = obj not in objects or "colonly" in obj.name
    camera = scene.camera
    camera.location = eye
    camera.rotation_euler = (Vector(target) - Vector(eye)).to_track_quat("-Z", "Y").to_euler()
    camera.data.lens = lens
    scene.render.resolution_x, scene.render.resolution_y = size
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


def main():
    os.makedirs(MODELS, exist_ok=True)
    os.makedirs(ICONS, exist_ok=True)
    bpy.ops.wm.read_factory_settings(use_empty=True)
    models = {
        "fox": fox(), "coin": coin(), "mushroom": mushroom(), "checkpoint": checkpoint(), "goal": goal(),
        "crate": crate(), "platform": platform(), "tree": tree(), "pine": pine(), "rock": rock(),
        "grass": grass(), "flower_pink": flower("flower_pink", "petal_a", "petal_b"),
        "flower_yellow": flower("flower_yellow", "petal_b", "fox"),
        "cloud_a": cloud("cloud_a", 11), "cloud_b": cloud("cloud_b", 23),
        "island_large": island("island_large", 6.0, 3), "island_medium": island("island_medium", 4.0, 7),
        "island_small": island("island_small", 2.3, 9), "island_tiny": island("island_tiny", 1.6, 13),
    }
    for name, objects in models.items():
        export(name, objects)

    setup_studio()
    render(os.path.join(ICONS, "coin.png"), models["coin"], (0.55, 2.2, 0.35), (0, 0, 0), (128, 128), lens=85)
    render(os.path.join(ICONS, "icon.png"), models["fox"], (1.1, 3.2, 1.7), (0, 0, 1.24), (256, 256), lens=85)

    if PREVIEW:
        os.makedirs(PREVIEW, exist_ok=True)
        render(os.path.join(PREVIEW, "fox_front.png"), models["fox"], (1.9, 3.6, 1.7), (0, 0, 0.85), (600, 600))
        render(os.path.join(PREVIEW, "fox_back.png"), models["fox"], (-2.4, -3.2, 1.9), (0, 0, 0.85), (600, 600))
        rows = [(0, ["coin", "mushroom", "checkpoint", "goal", "crate", "platform", "tree", "pine", "rock",
                     "grass", "flower_pink", "flower_yellow"]),
                (-13, ["island_large", "island_medium", "island_small", "island_tiny", "cloud_a"])]
        shown = []
        for y, names in rows:
            x = 0.0
            for name in names:
                half = max(max(abs((o.location + v.co).x) for v in o.data.vertices) for o in models[name])
                x += half + 0.4
                for obj in models[name]:
                    obj.location += Vector((x, y, 0))
                x += half
                shown += models[name]
        render(os.path.join(PREVIEW, "sheet.png"), shown, (13, 27, 15), (13, -5, 0), (1600, 800), lens=42)
    print("MODELS_OK", len(models))


main()
