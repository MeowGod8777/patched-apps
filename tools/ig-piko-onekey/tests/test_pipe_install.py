"""Check pm receives pipe descriptors even when the caller logs to a file."""
from pathlib import Path
import hashlib
import os
import subprocess
import tempfile

source = (Path(__file__).resolve().parents[1] / 'IG_Piko_ResumeInstall_v0.3.sh').read_text()
start = source.index('INSTALL_STATUS=0\n')
end = source.index('\necho "[IG Resume] Android', start)
block = source[start:end].replace('/system/bin/pm', '"$3"')

with tempfile.TemporaryDirectory() as td:
    root = Path(td)
    apk = root / 'input with spaces.apk'
    apk.write_bytes(bytes(range(256)) * 4096 + b'\x00\x11\x26')
    sink = root / 'pm-test'
    sink.write_text('''#!/usr/bin/env python3
import os, stat, sys
from pathlib import Path
for fd in (0, 1, 2):
    assert stat.S_ISFIFO(os.fstat(fd).st_mode), (fd, os.fstat(fd))
assert os.fstat(1).st_ino == os.fstat(2).st_ino
a = sys.argv[1:]
assert a[:4] == ['install', '-r', '--user', '0'] and a[-2:] == ['--', '-']
size = int(a[a.index('-S')+1])
b = sys.stdin.buffer.read()
assert len(b) == size
Path(os.environ['SINK']).write_bytes(b)
mode = os.environ['MODE']
print('stderr captured', file=sys.stderr)
print('Success' if mode in ('ok', 'false_success') else 'Failure [INSTALL_FAILED_TEST]')
sys.exit(1 if mode in ('fail', 'false_success') else 0)
''')
    sink.chmod(0o700)
    script = root / 'test.sh'
    script.write_text('''set -eu
stop() { echo "STOP: $*" >&2; exit 7; }
APK=$1
JOB=$2
SIZE=$(stat -c %s "$APK")
''' + block + '\n')
    for mode in ('ok', 'fail', 'false_success', 'false_exit_zero'):
        received = root / (mode + '.bin')
        with (root / 'caller.log').open('w') as log:
            p = subprocess.run(['sh', str(script), str(apk), str(root), str(sink)],
                               env=dict(os.environ, SINK=str(received), MODE=mode),
                               stdin=subprocess.DEVNULL, stdout=log, stderr=log)
        assert p.returncode == (0 if mode == 'ok' else 7), (mode, p.returncode, (root/'caller.log').read_text())
        assert hashlib.sha256(received.read_bytes()).digest() == hashlib.sha256(apk.read_bytes()).digest()
        output = (root / 'install-pipe.log').read_text()
        assert 'stderr captured' in output
        print('PASS', mode, 'pipe-only descriptors, exact APK, separate output and status checks')
