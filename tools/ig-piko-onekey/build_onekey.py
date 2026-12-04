"""Build the standalone Android shell artifact from the tested Java adapter.

The public repository signing key is included as PKCS12 because Morphe's
shrunk JVM host omits the BKS provider mappings. No personal key is used.
"""
from pathlib import Path
import base64,hashlib,zipfile,subprocess
ROOT=Path(__file__).resolve().parent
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
template=(ROOT/'src/IG_Piko_OneKey.sh.in').read_text()
script=template.replace('@HELPER_SHA@',digest)+base64.encodebytes(payload).decode()
dest=ROOT/'IG_Piko_OneKey_v0.1.0.sh';dest.write_text(script,newline='\n')
run('sh','-n',str(dest))
print('OUTPUT',dest)
print('SIZE',dest.stat().st_size)
print('SHA256',hashlib.sha256(dest.read_bytes()).hexdigest())
