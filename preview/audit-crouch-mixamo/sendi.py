import bpy,json,sys
from pathlib import Path
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.scene.render.fps=30
rows=[]
for name in ['Idle Crouching','Idle Crouching Aiming','Crouch Idle','Crouch Walking','Crouched Walking (1)','Crouched Walking']:
 bpy.ops.import_scene.fbx(filepath=str(Path('C:/Users/devso/Downloads')/(name+'.fbx')))
 arm=next(o for o in bpy.data.objects if o.type=='ARMATURE')
 act=arm.animation_data.action
 f0,f1=act.frame_range
 samples=[]
 for phase in [.2,.5,.7]:
  bpy.context.scene.frame_set(round(f0+(f1-f0)*phase))
  d={}
  for side in ['Left','Right']:
   for part in ['UpLeg','Leg','Foot','ToeBase']:
    bn='mixamorig:'+side+part
    if bn in arm.pose.bones:
     d[side+part]=[round(v,4) for v in arm.matrix_world @ arm.pose.bones[bn].head]
  samples.append(d)
 row={'file':name,'samples':samples}
 rows.append(row)
 print('JOINTS',json.dumps(row))
 bpy.ops.object.select_all(action='SELECT');bpy.ops.object.delete(use_global=False)
Path('preview/audit-crouch-mixamo/sendi_sumber.json').write_text(json.dumps(rows,indent=2))
