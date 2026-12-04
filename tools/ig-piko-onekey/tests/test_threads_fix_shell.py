"""Exercise the delivered script's actual install function with pipe-only pm FDs."""
from pathlib import Path
import base64, hashlib, os, subprocess, tempfile, zipfile, io, re

root=Path(__file__).resolve().parents[1]
shell_exe=os.environ.get("IG_TEST_SHELL","sh")
with zipfile.ZipFile(root/'IG_Piko_ThreadsFix_v0.1.3.zip') as bundle:
    assert bundle.testzip() is None
    source=bundle.read('run.sh').decode()
    payload=bundle.read('payload.zip')
assert '__IG_THREADS_PAYLOAD_BASE64__' not in source
expected=re.search(r'^PAYLOAD_SHA=(\w+)$',source,re.M).group(1)
assert hashlib.sha256(payload).hexdigest()==expected
with zipfile.ZipFile(io.BytesIO(payload)) as package:
    for name,sha in {'helper.jar':'43ea7f5c4bc1e6f74395c11cffc3a7c8caf13bf58338bc5d7c6b85c37cc4f0dc',
                     'bootstrap.dex.jar':'4df4e15ebdcd4622ed9c793aeec9b15237c216b142aa88b621e6ac9395217624',
                     'ks.keystore':'a399c9779776fd78c5a435c3d311196cee87fadea22756b54a4fdf977924a551'}.items():
        assert hashlib.sha256(package.read(name)).hexdigest()==sha
    assert any(n.startswith('licenses/xz-java/') for n in package.namelist())
    core=package.read('threads-fix.jar')
with zipfile.ZipFile(io.BytesIO(core)) as z:
    assert all(not n.startswith(('android/','app/morphe/extension/shared/')) for n in z.namelist())
    assert 'threads-trust.dex' in z.namelist() and 'original-signers.fp' in z.namelist()
start=source.index('install_apk() {\n')
end=source.index('\n}\n',start)+3
function=source[start:end].replace('/system/bin/pm','"$PM_TEST"')
with tempfile.TemporaryDirectory() as td:
    p=Path(td); apk=p/'APK with spaces.apk'; apk.write_bytes(bytes(range(256))*4096+b'\x11')
    sink=p/'pm-test'
    sink.write_text('''#!/usr/bin/env python3
import os,sys,stat
from pathlib import Path
for fd in (0,1,2): assert stat.S_ISFIFO(os.fstat(fd).st_mode),fd
assert os.fstat(1).st_ino==os.fstat(2).st_ino
a=sys.argv[1:]
b=sys.stdin.buffer.read()
assert a==['install','-r','--user','0','-S',str(len(b)),'--','-'],a
Path(os.environ['SINK']).write_bytes(b)
mode=os.environ['MODE']
print('diagnostic stderr',file=sys.stderr)
print('Success' if mode in ('ok','false_success') else 'Failure [TEST]')
sys.exit(1 if mode in ('fail','false_success') else 0)
''');sink.chmod(0o700)
    script=p/'test.sh'
    script.write_text('set -eu\nOUT=$2\nPM_TEST=$3\n'+function+'\nif install_apk "$1"; then exit 0; else exit 7; fi\n')
    for mode in ('ok','fail','false_success','false_exit_zero'):
        received=p/(mode+'.bin')
        with (p/'caller.log').open('w') as f:
            r=subprocess.run([shell_exe,str(script),str(apk),str(p),str(sink)],stdin=subprocess.DEVNULL,
                             stdout=f,stderr=f,env=dict(os.environ,MODE=mode,SINK=str(received)))
        assert r.returncode==(0 if mode=='ok' else 7),(mode,(p/'caller.log').read_text())
        assert received.read_bytes()==apk.read_bytes()
        assert 'diagnostic stderr' in (p/'install.log').read_text()
        print('PASS actual install function:',mode,'exact bytes, -- delimiter, pipe descriptors and result gate')
print('PASS binary payload hash and no Android/Utils stub classes packaged')
print('PASS original OneKey helper, ART bootstrap and public key hashes; XZ notices included')
