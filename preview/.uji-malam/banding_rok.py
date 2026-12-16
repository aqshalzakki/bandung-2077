import bpy,sys,os,math
from pathlib import Path
root=Path.cwd(); output=root/'preview/crouch-mixamo/varian-rok';output.mkdir(parents=True,exist_ok=True)
source=(root/'assets/characters/bangun_heroine_game.py').read_text()
source=source[:source.index('bpy.ops.object.select_all(action="DESELECT")')]
for extra in [.25,.45,.65]:
 code=source.replace('a = t * (0.35 + 0.65 * depan)',f'a = t * (0.35 + {extra} * depan)')
 sys.argv=['blender','--',str(root/'assets/characters')]
 ns={};exec(code,ns)
 rig=ns['rig'];scene=ns['scene']
 for tr in rig.animation_data.nla_tracks:tr.mute=True
 scene.render.engine='BLENDER_WORKBENCH';scene.display.shading.light='STUDIO';scene.display.shading.color_type='TEXTURE'
 scene.render.resolution_x=420;scene.render.resolution_y=700;scene.render.resolution_percentage=100
 world=bpy.data.worlds.new('W');scene.world=world;world.color=(.75,.75,.75)
 cam=bpy.data.objects.new('Cam',bpy.data.cameras.new('Cam'));scene.collection.objects.link(cam);scene.camera=cam
 cam.data.type='ORTHO';cam.data.ortho_scale=1.9;cam.location=(4,0,.85);cam.rotation_euler=(math.pi/2,0,math.pi/2)
 for name,f in [('crouch_idle',11),('crouch_walk',14)]:
  ns['pakai'](ns['actions'][name]);scene.frame_set(f)
  scene.render.filepath=str(output/f'{name}_{round(.35+extra,2)}.png');bpy.ops.render.render(write_still=True)
