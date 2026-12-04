"""Build the standalone Android shell artifact from the tested Java adapter.

The public repository signing key is included as PKCS12 because Morphe's
shrunk JVM host omits the BKS provider mappings. No personal key is used.
"""
from pathlib import Path
import base64,hashlib,zipfile,subprocess
ROOT=Path(__file__).resolve().parent
VERSION='0.1.1'
compat=ROOT/'resources/compat-signing.p12'
if not compat.exists():
    compat.write_bytes(base64.b64decode((ROOT/'resources/compat-signing.p12.b64').read_text()))
def run(*args):subprocess.run(args,cwd=ROOT,check=True)
run('java','-m','jdk.compiler/com.sun.tools.javac.Main','-source','17','-target','17',
    '-cp','vendor/host.jar','-d','classes','src/IGOneKey.java')
jar=ROOT/'helper.jar'
with zipfile.ZipFile(jar,'w',compression=zipfile.ZIP_DEFLATED) as z:
    for parent in ['classes','resources']:
        for p in sorted((ROOT/parent).rglob('*')):
            if p.is_file():
                if p.suffix=='.b64':continue
                name=p.relative_to(ROOT/parent).as_posix()
                info=zipfile.ZipInfo(name,(2026,12,4,0,0,0));info.compress_type=zipfile.ZIP_DEFLATED
                z.writestr(info,p.read_bytes())
payload=jar.read_bytes();digest=hashlib.sha256(payload).hexdigest()
run('java','-m','jdk.compiler/com.sun.tools.javac.Main','-source','8','-target','8',
    '-cp','vendor/xz-1.10.jar','-d','bootstrap-classes','src/IGBootstrap.java')
run('java','-cp','vendor/r8-8.3.37.jar','com.android.tools.r8.D8','--release','--min-api','26',
    '--output','bootstrap.dex.jar','bootstrap-classes/IGBootstrap.class','vendor/xz-1.10.jar')
boot=(ROOT/'bootstrap.dex.jar').read_bytes()
archive=ROOT/'payload.zip'
with zipfile.ZipFile(archive,'w',compression=zipfile.ZIP_DEFLATED) as z:
    for name,b in [('helper.jar',payload),('bootstrap.dex.jar',boot)]:
        info=zipfile.ZipInfo(name,(2026,12,4,0,0,0));info.compress_type=zipfile.ZIP_DEFLATED;z.writestr(info,b)
    with zipfile.ZipFile(ROOT/'vendor/xz-1.10.jar') as xz:
        for name in xz.namelist():
            if any(k in name.upper() for k in ['LICENSE','COPYING','NOTICE']) and not name.endswith('/'):
                info=zipfile.ZipInfo('licenses/xz-java/'+name,(2026,12,4,0,0,0));info.compress_type=zipfile.ZIP_DEFLATED;z.writestr(info,xz.read(name))
combined=archive.read_bytes()
template=(ROOT/'src/IG_Piko_OneKey.sh.in').read_text()
script=template.replace('@HELPER_SHA@',digest).replace('@BOOTSTRAP_SHA@',hashlib.sha256(boot).hexdigest()).replace('@PAYLOAD_SHA@',hashlib.sha256(combined).hexdigest())+base64.encodebytes(combined).decode()
dest=ROOT/f'IG_Piko_OneKey_v{VERSION}.sh';dest.write_text(script,newline='\n')
run('sh','-n',str(dest))
print('OUTPUT',dest)
print('SIZE',dest.stat().st_size)
print('SHA256',hashlib.sha256(dest.read_bytes()).hexdigest())
