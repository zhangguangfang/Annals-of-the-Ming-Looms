"""Create a clean, portable Godot project archive and expand into a previously empty test folder."""
import hashlib,sys,zipfile,json,tempfile,shutil
from pathlib import Path
root=Path(__file__).resolve().parents[1]
base=root/'Godot'
dest=root/'Packages'
dest.mkdir(exist_ok=True)
archive=dest/'Fuyue-City-Godot.zip'
files=[p for p in base.rglob('*') if p.is_file() and '.godot' not in p.parts]
files=sorted(files)
def digest(p):
    return hashlib.sha256(p.read_bytes()).hexdigest()
with zipfile.ZipFile(archive,'w',zipfile.ZIP_DEFLATED,compresslevel=5) as z:
    for f in files:
        z.write(f,'Fuyue-City-Godot/'+f.relative_to(base).as_posix())
temp=Path(tempfile.mkdtemp(prefix='Portability-',dir=root/'Tests'))
with zipfile.ZipFile(archive) as z:
    assert z.testzip()==None
    z.extractall(temp)
other=temp/'Fuyue-City-Godot'
assert all(digest(f)==digest(other/f.relative_to(base)) for f in files)
assert not (other/'.godot').exists()
for mod,scene in [('Fuyue_City','Review'),('Fuyue_City_2D','Sheet')]:
    folder=temp/('Only-'+mod)
    shutil.copytree(other/mod,folder/mod)
    config=(other/'project.godot').read_text(encoding='utf8').replace('Fuyue_City/Review.tscn',mod+'/'+scene+'.tscn')
    (folder/'project.godot').write_text(config,encoding='utf8')
(root/'Tests'/'tempdir.txt').write_text(temp.name,encoding='utf8')
print('PORTABLE',len(files),temp.name,archive.stat().st_size,digest(archive))

