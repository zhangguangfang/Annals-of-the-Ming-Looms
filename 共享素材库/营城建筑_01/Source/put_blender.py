"""Install only this edition into a chosen local Blender User Library.
An unrelated catalog or a file of the same name is never overwritten."""
from pathlib import Path
import argparse,hashlib,shutil,json,sys
root=Path(__file__).resolve().parents[1]
arg=argparse.ArgumentParser()
arg.add_argument('path',type=Path)
arg.add_argument('--commit',action='store_true')
args=arg.parse_args()
dest=args.path.resolve(strict=True)
studio=root/'Studio'
catalog=dest/'blender_assets.cats.txt'
before=catalog.read_bytes()
lines=before.decode('utf-8-sig').splitlines()
new=(studio/'blender_assets.cats.txt').read_text(encoding='utf-8').splitlines()
assert 'VERSION 1' in lines
add=[]
for entry in new:
    if entry.count(':')!=2 or entry.startswith('#'):continue
    uid,name,_=entry.split(':')
    if entry in lines:continue
    for s in lines:
        if s.startswith('#') or s.count(':')!=2:continue
        u,p,z=s.split(':')
        if uid==u or name==p:raise ValueError('Catalog name/identifier already in use: '+name)
    add.append(entry)
def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()
files={studio/(n+'.blend'):dest/('负岳_'+t+'.blend') for n,t in [('Baifu','白浮水车'),('Yunjian','云笺书院'),('Yudeng','鱼灯酒楼')]}
for a,b in files.items():
    assert a.is_file() and a.stat().st_size>1000000 and b.parent.resolve()==dest
    if b.exists() and sha(a)!=sha(b):raise FileExistsError(b)
print('Catalog lines',add,'assets',[x.name for x in files.values()])
if not args.commit:
    print('CHECK ONLY')
    sys.exit(0)
if add:
    saved=root/'Tests'/('blender_assets.before-'+hashlib.sha256(before).hexdigest()[:10]+'.txt')
    if not saved.exists():saved.write_bytes(before)
    ending=b'\r\n' if b'\r\n' in before else b'\n'
    extra=(b'' if before.endswith(b'\n') else ending)+ending.join(line.encode('utf8') for line in add)+ending
    assert catalog.read_bytes()==before,'Library changed during preflight'
    with catalog.open('ab') as fp:fp.write(extra)
    assert catalog.read_bytes()==before+extra
for a,b in files.items():
    if not b.exists():
        with a.open('rb') as src,b.open('xb') as target:
            shutil.copyfileobj(src,target,1024*1024)
    assert sha(a)==sha(b)
assert catalog.read_bytes().startswith(before)
(root/'Tests'/'blender-install.json').write_text(json.dumps({b.name:sha(b) for b in files.values()},ensure_ascii=False,indent=2),encoding='utf8')
print('BLENDER_INSTALLED',len(files),'catalog entries added',len(add))

