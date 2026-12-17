import sys, os, time
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent))
sys.dont_write_bytecode=True
from kit import *
import importlib
start=time.time()
importlib.import_module('town' if low else {'A':'baifu','B':'yunjian','C':'yudeng'}[key]).build()
if not low:
    import weather
    weather.finish()
if 'empty' not in opt and not low:
    import staffage
    staffage.build()
bpy.context.view_layer.update()
print('City',code,'objects',len(main.all_objects),'vertices',sum(len(x.data.vertices) for x in main.all_objects if x.type=='MESH'),'materials',len(mats),'took',time.time()-start,flush=True)
if 'inspect' in opt:
    import inspect_asset
    inspect_asset.report()
if 'only' in opt:pass
elif game:
    import realtime
    realtime.export()
else:
    import studio
    studio.stage()

