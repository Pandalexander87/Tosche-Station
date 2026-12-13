"""Run with Blender in background. Writes the native mesh and its preview."""
import bpy, json, math
from collections import defaultdict
from pathlib import Path
from mathutils import Vector

root = Path(__file__).resolve().parent.parent
bpy.ops.wm.read_factory_settings(use_empty=True)
palette = dict(iron="374955", graphite="222C35", copper="AE6138", bone="D5C6A4", light="65F2D4", rubber="2C353A")
materials = {}
for key, value in palette.items():
    m = bpy.data.materials.new(key)
    m.use_nodes = True
    p = m.node_tree.nodes.get("Principled BSDF")
    rgb = [int(value[i:i+2], 16) / 255 for i in (0,2,4)]
    linear = [((c + .055) / 1.055)**2.4 if c > .04045 else c / 12.92 for c in rgb]
    p.inputs["Base Color"].default_value = (*linear, 1)
    p.inputs["Roughness"].default_value = .4
    p.inputs["Metallic"].default_value = .45 if key in ("copper","iron") else .15
    if key == "light":
        p.inputs["Emission Color"].default_value = (*linear,1)
        p.inputs["Emission Strength"].default_value = 1.7
    materials[key] = m

meshes = []
def finish(o, name, material, bevel):
    o.name = name
    o.data.materials.append(materials[material])
    if bevel:
        b = o.modifiers.new("Edge machining", 'BEVEL')
        b.width = bevel
        b.segments = 2
    meshes.append((o, material))
    return o

def slab(name, coord, size, mat, bevel=.025, lean=0):
    bpy.ops.mesh.primitive_cube_add(size=1, location=coord)
    o = bpy.context.object
    o.dimensions = size
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    o.rotation_euler.y = math.radians(lean)
    return finish(o, name, mat, bevel)

def plate(name, x, y, z, outline, depth, mat, bevel=.018):
    # Outline uses x/height in counterclockwise order viewed from the front.
    n = len(outline)
    vertices=[(x+a, y+offset, z+b) for offset in (-depth/2,depth/2) for a,b in outline]
    faces=[tuple(range(n)),tuple(reversed(range(n,2*n)))]
    faces.extend(((i+1)%n,i,i+n,(i+1)%n+n) for i in range(n))
    mesh=bpy.data.meshes.new(name); mesh.from_pydata(vertices,[],faces); mesh.update()
    o=bpy.data.objects.new(name,mesh); bpy.context.collection.objects.link(o)
    return finish(o,name,mat,bevel)

for side in [-1,1]:
    x = side*.30
    slab("Greave sole",(x,-.08,.095),(.51,.80,.19),"graphite",.04)
    slab("Toe plate",(x,-.20,.23),(.49,.61,.26),"bone",.07)
    slab("Lower leg",(x,.02,.58),(.41,.46,.74),"iron",.07)
    plate("Shin face",x,-.235,.59,[(-.15,-.25),(.13,-.25),(.19,.18),(0,.28),(-.19,.17)],.075,"bone")
    slab("Knee",(x,-.16,.95),(.46,.46,.3),"copper",.08)
    slab("Thigh",(x,.015,1.17),(.46,.47,.57),"graphite",.07)
    slab("Hip wing",(side*.445,.02,1.31),(.16,.54,.45),"iron",.03,side*-9)
slab("Pelvis",(0,0,1.36),(.91,.57,.39),"iron",.08)
slab("Belt",(0,-.045,1.49),(1.00,.60,.14),"graphite",.035)
slab("Belt clasp",(0,-.355,1.49),(.21,.05,.12),"copper")
plate("Cuirass",0,0,1.84,[(-.38,-.33),(.38,-.33),(.60,.11),(.54,.34),(-.54,.34),(-.60,.11)],.66,"iron",.065)
plate("Breastplate",0,-.34,1.90,[(-.32,-.22),(0,-.30),(.34,-.22),(.52,.16),(.39,.23),(-.46,.23),(-.53,.14)],.1,"bone",.035)
slab("Chest stripe",(-.18,-.405,1.96),(.105,.027,.34),"copper",.008,-24)
for i in range(3):
    slab("Charge gauge",(.22+i*.067,-.404,2.017),(.042,.023,.068),"light",.007)
slab("Pack",(0,.40,1.92),(.78,.37,.73),"graphite",.07)
for side in [-1,1]:
    slab("Raised collar",(side*.32,0,2.22),(.23,.58,.18),"copper",.035,side*-12)
    slab("Pauldron",(side*.65,0,2.03),(.51,.69,.38),"bone",.08,side*-10)
    slab("Arm",(side*.72,0,1.72),(.31,.39,.50),"rubber",.065)
    slab("Bracer",(side*.77,-.065,1.48),(.37,.52,.43),"iron",.06)
    slab("Gauntlet",(side*.77,-.11,1.25),(.32,.39,.25),"graphite",.045)
plate("Helmet",0,-.015,2.47,[(-.22,-.23),(.22,-.23),(.31,-.02),(.25,.23),(.12,.31),(-.16,.31),(-.29,.16),(-.31,-.02)],.52,"bone",.04)
plate("Face guard",0,-.296,2.45,[(-.15,-.19),(.15,-.19),(.25,.06),(.21,.13),(-.22,.13),(-.25,.06)],.085,"graphite")
slab("Visor",(0,-.35,2.51),(.42,.035,.048),"light",.012)
for i in [-1,0,1]:
    slab("Mask vent",(i*.072,-.35,2.35),(.031,.025,.084),"iron",.005)
shield=[(-.26,-.51),(-.07,-.64),(.24,-.51),(.36,.33),(.23,.52),(-.25,.52),(-.39,.30)]
plate("Tower shield",-.86,-.36,1.48,shield,.19,"graphite",.045)
plate("Shield face",-.86,-.465,1.48,[(a*.91,b*.93) for a,b in shield],.045,"copper")
plate("Inset shield",-.86,-.497,1.49,[(a*.75,b*.83) for a,b in shield],.035,"iron")
for z in (1.53,1.69):
    plate("Shield chevron",-.86,-.526,z,[(-.18,0),(0,-.095),(.18,0),(.18,.045),(0,-.035),(-.18,.045)],.022,"bone",.006)
slab("Pulse driver",(.78,-.24,1.42),(.27,.68,.30),"iron",.04)
slab("Emitter",(.78,-.58,1.42),(.20,.07,.21),"copper",.02)
slab("Core",(.78,-.625,1.42),(.09,.035,.10),"light",.012)

# Export the evaluated mesh in SceneKit's Y-up coordinates. Normals are calculated
# in the native loader per triangle to preserve the armour's flat facets.
bpy.context.view_layer.update()
groups=defaultdict(lambda: {"positions":[],"indices":[]})
deps=bpy.context.evaluated_depsgraph_get()
for obj,mat in meshes:
    ev=obj.evaluated_get(deps); mesh=ev.to_mesh(); mesh.calc_loop_triangles()
    group=groups[mat]; start=len(group["positions"])//3
    for v in mesh.vertices:
        p=ev.matrix_world @ v.co
        group["positions"].extend(round(c,5) for c in (p.x,p.z,-p.y))
    for t in mesh.loop_triangles:
        group["indices"].extend(start+i for i in t.vertices)
    ev.to_mesh_clear()
result=[dict(color=int(palette[k],16), glow=k=="light", **v) for k,v in groups.items()]
(root/"Resources"/"iron-warden.json").write_text(json.dumps(result,separators=(',',':')))

scene=bpy.context.scene; world=bpy.data.worlds.new("Studio")
scene.world=world; world.use_nodes=True; world.node_tree.nodes["Background"].inputs[0].default_value=(.34,.39,.46,1)
world.node_tree.nodes["Background"].inputs[1].default_value=.7
bpy.ops.mesh.primitive_plane_add(size=200)
plane=bpy.context.object
floor=bpy.data.materials.new("Slate"); floor.diffuse_color=(.09,.13,.16,1); plane.data.materials.append(floor)
def aim(o,point): o.rotation_euler=(Vector(point)-o.location).to_track_quat('-Z','Y').to_euler()
for pos,power,size in [((-4,-4,6),650,5),((4,-2,4),380,4),((1,4,5),820,3)]:
    bpy.ops.object.light_add(type='AREA',location=pos); o=bpy.context.object; o.data.energy=power; o.data.shape='DISK'; o.data.size=size; aim(o,(0,0,1.3))
bpy.ops.object.camera_add(location=(3.3,-8,3.6)); cam=bpy.context.object; aim(cam,(-.14,0,1.4)); cam.data.type='ORTHO'; cam.data.ortho_scale=3.65
scene.camera=cam; scene.render.engine='CYCLES'; scene.cycles.samples=48; scene.cycles.use_denoising=False
scene.render.resolution_x=600; scene.render.resolution_y=600; scene.render.resolution_percentage=100
scene.render.filepath=str(root/"Art"/"Iron-Warden.png"); bpy.ops.render.render(write_still=True)
