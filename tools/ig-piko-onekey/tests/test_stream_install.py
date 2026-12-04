"""Exercise the actual resume installer pipeline using a fake package-manager sink."""
from pathlib import Path
import hashlib, os, subprocess, tempfile

source=(Path(__file__).resolve().parents[1]/'IG_Piko_ResumeInstall_v0.1.sh').read_text()
line=next(s for s in source.splitlines() if s.startswith('cat "$APK" | /system/bin/pm install'))
with tempfile.TemporaryDirectory() as td:
    root=Path(td);apk=root/'input with spaces.apk';apk.write_bytes(bytes(range(256))*4096+bytes([17,38,0]))
    sink=root/'pm-test'
    sink.write_text('''#!/usr/bin/env python3
import sys,os,hashlib
from pathlib import Path
a=sys.argv[1:]
assert a[:4]==['install','-r','--user','0'] and a[-1]=='-'
size=int(a[a.index('-S')+1]);b=sys.stdin.buffer.read(size)
assert len(b)==size
Path(os.environ['SINK']).write_bytes(b)
if os.environ.get('FAIL')=='1':
 print('Failure [INSTALL_FAILED_TEST]');sys.exit(1)
print('Success')
''');sink.chmod(0o700)
    script=root/'test.sh'
    script.write_text('''set -eu
STATUS=0
APK=$1
JOB=$2
SIZE=$(stat -c %s "$APK")
'''+line.replace('/system/bin/pm','"$3"')+'''
if [ "$STATUS" != 0 ];then exit 7;fi
grep -qx Success "$JOB/install-shell-stream.log"
''')
    for fail in [False,True]:
        received=root/('failed.bin' if fail else 'received.bin')
        env=dict(os.environ,SINK=str(received),FAIL='1' if fail else '0')
        p=subprocess.run(['sh',str(script),str(apk),str(root),str(sink)],env=env,capture_output=True,text=True)
        assert p.returncode==(7 if fail else 0),(p.returncode,p.stdout,p.stderr)
        assert hashlib.sha256(received.read_bytes()).digest()==hashlib.sha256(apk.read_bytes()).digest()
        print('PASS install failure propagates' if fail else 'PASS exact-size streaming and path with spaces')
