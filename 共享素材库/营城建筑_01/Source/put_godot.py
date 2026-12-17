"""Add the two portable packages to the existing local asset library. Append-only docs."""
from pathlib import Path
import argparse,hashlib,shutil,json,re,sys
root=Path(__file__).resolve().parents[1]
opts=argparse.ArgumentParser()
opts.add_argument('library',type=Path)
opts.add_argument('--commit',action='store_true')
args=opts.parse_args()
dst=args.library.resolve(strict=True)
src=root/'Godot'
names=['Fuyue_City','Fuyue_City_2D']
def sha(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()
def list_files(base):
    return [p for n in names for p in (base/n).rglob('*') if p.is_file() and '.godot' not in p.parts]
files=list_files(src)
core=dst/'project.godot'
startup=sha(core)
assert len([x for x in files if x.suffix=='.glb'])==6
assert len([x for x in files if x.suffix=='.png' and x.parent.name=='Sprites'])==12
assert (src/'ASSET_LICENSES.md').is_file()
for s in files:
    f=dst/s.relative_to(src)
    assert f.resolve().is_relative_to(dst)
    if f.exists() and sha(s)!=sha(f):
        raise FileExistsError(f)
    if s.suffix in ['.tscn','.gd','.gdshader','.import','.uid']:
        t=s.read_text(encoding='utf8')
        assert not re.search(r'(?<![a-zA-Z])[A-Za-z]:[\\/]',t)
def uid(f):
    t=f.read_text(encoding='utf8')
    m=re.search('uid://[a-z0-9]+',t)
    return m.group(0) if m else ''
incoming={uid(p):p.name for p in files if p.suffix in ['.import','.uid'] and uid(p)}
for f in dst.rglob('*'):
    if not f.is_file() or f.suffix not in ['.import','.uid'] or f.relative_to(dst).parts[0] in names+['.godot']:continue
    if uid(f) in incoming:raise ValueError('UID already belongs to '+str(f))
mod='## 负岳 · 营城建筑 01'
docs={'README.md':mod+'''

本次新增的模块各自独立，保留原素材库默认启动项。

- [三维建筑](Fuyue_City/Guide.md) 打开 `Fuyue_City/Review.tscn` 按 F6，1 / 2 / 3 切换白浮水车、云笺书院、鱼灯酒楼。左键环绕，滚轮缩放，N 昼夜，L 近远景，A 营业，P 人物，F 灯会。
- [2D 等距建筑](Fuyue_City_2D/Guide.md) 打开 `Fuyue_City_2D/Sheet.tscn` 按 F6，使用 N 或 A 查看 12 张透明素材。可以只复制 Fuyue_City_2D。
''','ASSET_LICENSES.md':mod+'\n\n'+(src/'ASSET_LICENSES.md').read_text(encoding='utf8').partition('\n')[2].strip()+'\n'}
for n in docs:assert (dst/n).is_file()
print('PREFLIGHT',len(files),'portable files',len(incoming),'UIDs')
if not args.commit:sys.exit()
for s in files:
    target=dst/s.relative_to(src)
    target.parent.mkdir(parents=True,exist_ok=True)
    if not target.exists():
        with s.open('rb') as inp,target.open('xb') as out:
            shutil.copyfileobj(inp,out,1024*1024)
    assert sha(target)==sha(s)
for n,extra in docs.items():
    f=dst/n
    old=f.read_bytes()
    if mod not in old.decode('utf-8-sig'):
        backup=root/'Tests'/('godot-before-'+n)
        if not backup.exists():backup.write_bytes(old)
        newline='\r\n' if b'\r\n' in old else '\n'
        text=(newline*2+extra.replace('\n',newline)).encode('utf8')
        assert f.read_bytes()==old
        with f.open('ab') as fp:fp.write(text)
        assert f.read_bytes()==old+text
assert sha(core)==startup
(root/'Tests'/'godot-install.json').write_text(json.dumps({'startup_sha256':startup,'files':{s.relative_to(src).as_posix():sha(s) for s in files}},indent=2),encoding='utf8')
print('GODOT_INSTALLED',len(files),'files, startup preserved')

