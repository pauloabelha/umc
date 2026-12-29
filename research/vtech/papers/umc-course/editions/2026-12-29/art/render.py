"""Orthographic studio plate for the compact One-Bit Loop."""
import json
import math
import sys
from pathlib import Path

import bpy
import bmesh
from mathutils import Vector

source, output = sys.argv[sys.argv.index('--') + 1:]
loop = json.loads(Path(source).read_text())
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.engine = 'CYCLES'
scene.cycles.use_denoising = False
scene.cycles.use_adaptive_sampling = True
scene.cycles.adaptive_threshold = 0.024
scene.cycles.adaptive_min_samples = 16
scene.cycles.max_bounces = 6
scene.cycles.diffuse_bounces = 3
scene.cycles.sample_clamp_indirect = 2
scene.render.image_settings.file_format = 'PNG'
scene.render.image_settings.color_mode = 'RGB'
scene.render.film_transparent = False
scene.view_settings.view_transform = 'Standard'
scene.world = bpy.data.worlds.new('Studio')
scene.world.use_nodes = True
sky = scene.world.node_tree.nodes['Background']
sky.inputs['Color'].default_value = (0.88, 0.925, 1, 1)
sky.inputs['Strength'].default_value = 0.42


def material(color, glaze=False):
    mat = bpy.data.materials.new('ABS')
    mat.use_nodes = True
    bsdf = mat.node_tree.nodes.get('Principled BSDF')
    bsdf.inputs['Base Color'].default_value = (*color, 1)
    bsdf.inputs['Roughness'].default_value = 0.13 if glaze else 0.24
    bsdf.inputs['Coat Weight'].default_value = 0.42 if glaze else 0.24
    bsdf.inputs['Coat Roughness'].default_value = 0.12 if glaze else 0.24
    return mat


points = []
for part in loop['pieces']:
    name = part['id']
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(part['verts'], [], part['faces'])
    bm = bmesh.new()
    bm.from_mesh(mesh)
    bmesh.ops.recalc_face_normals(bm, faces=list(bm.faces))
    for edge in bm.edges:
        edge.smooth = edge.is_manifold and edge.calc_face_angle(0) < 0.69
    for face in bm.faces:
        face.smooth = True
    bm.to_mesh(mesh)
    bm.free()
    obj = bpy.data.objects.new(name, mesh)
    scene.collection.objects.link(obj)
    obj.data.materials.append(material(part['color']))
    # Give the two zero-thickness contact surfaces a visible edge for print.
    if name in ['funnel/rim', 'merge/guide']:
        shell = obj.modifiers.new('Outer display shell', 'SOLIDIFY')
        shell.thickness = 0.0018
        shell.offset = 0
    if name in ['funnel/rim', 'merge/guide'] or name.startswith('seat'):
        bevel = obj.modifiers.new('Soft edges', 'BEVEL')
        bevel.width = 0.00072
        bevel.segments = 3
    points.extend(Vector(v) for v in part['verts'])

bpy.ops.mesh.primitive_uv_sphere_add(
    segments=64, ring_count=32, radius=loop['radius'], location=loop['marble']
)
marble = bpy.context.object
marble.data.materials.append(material((0.85, 0.009, 0.045), True))
bpy.ops.object.shade_smooth()


def light(location, watts, width, height, color):
    data = bpy.data.lights.new('Softbox', 'AREA')
    data.shape = 'RECTANGLE'
    data.size, data.size_y = width, height
    data.energy = watts
    data.color = color
    obj = bpy.data.objects.new('Softbox', data)
    scene.collection.objects.link(obj)
    obj.location = location
    obj.rotation_euler = (Vector((0.08, -0.37, 0.17)) - obj.location).to_track_quat('-Z', 'Y').to_euler()


light((-0.76, 0.25, 1.2), 14, 0.87, 0.61, (1, 0.944, 0.87))
light((0.73, -0.86, 1.1), 13, 0.91, 0.23, (0.85, 0.93, 1))
light((-1.2, -0.85, 0.61), 5, 0.54, 0.65, (1, 1, 1))

# A contact shadow grounds the blocks on the white page. The studio floor
# never enters the component graph or the physical model.
bpy.ops.mesh.primitive_plane_add(size=12, location=(0, 0, loop['floor'] - 0.00001))
floor = bpy.context.object
ground = material((1, 1, 1))
nodes, links = ground.node_tree.nodes, ground.node_tree.links
ao = nodes.new('ShaderNodeAmbientOcclusion')
ao.inputs['Distance'].default_value = 0.055
ao.samples = 3
ao.inputs['Color'].default_value = (1.12, 1.12, 1.12, 1)
paper = nodes.new('ShaderNodeEmission')
links.new(ao.outputs['Color'], paper.inputs['Color'])
links.new(paper.outputs[0], nodes['Material Output'].inputs['Surface'])
ground.cycles.emission_sampling = 'NONE'
floor.visible_diffuse = False
floor.visible_glossy = False
floor.data.materials.append(ground)

cam = bpy.data.cameras.new('Plate')
cam.type = 'ORTHO'
camera = bpy.data.objects.new('Plate', cam)
scene.collection.objects.link(camera)
scene.camera = camera


def render(angle, elevation, width, samples, path):
    aspect = 1.16
    scene.render.resolution_x = width
    scene.render.resolution_y = round(width / aspect)
    scene.render.resolution_percentage = 100
    scene.cycles.samples = samples
    a, h = map(math.radians, (angle, elevation))
    toward = Vector((-math.cos(a) * math.cos(h), math.sin(a) * math.cos(h), math.sin(h)))
    rot = (-toward).to_track_quat('-Z', 'Y')
    camera.rotation_euler = rot.to_euler()
    inv = rot.inverted()
    coords = [inv @ p for p in points]
    lo, hi = [Vector(map(f, zip(*coords))) for f in (min, max)]
    camera.location = rot @ ((hi + lo) / 2 - Vector((0, 0.006, 0))) + toward * 2
    cam.ortho_scale = max(hi.x - lo.x, (hi.y - lo.y) * aspect) * 1.09
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)


render(34, 39, 1508, 128, output)
