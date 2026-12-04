"""Reproduce the real mksh alias collision; exercise the delivered in-place repair."""
from pathlib import Path
import hashlib, os, re, subprocess, tempfile, zipfile

root = Path(__file__).resolve().parents[1]
mksh = Path(os.environ.get('MKSH_TEST_BIN', root/'shell-compat/mksh/usr/bin/mksh')).resolve()
busybox = Path(os.environ.get('BUSYBOX_TEST_BIN', root/'shell-compat/busybox/bin/busybox')).resolve()
assert mksh.is_file() and busybox.is_file(), 'Set MKSH_TEST_BIN and BUSYBOX_TEST_BIN to real executables'
with zipfile.ZipFile(root/'IG_Piko_ThreadsFix_v0.1.2.zip') as z:
    old = z.read('run.sh').decode()
    payload = z.read('payload.zip')
with zipfile.ZipFile(root/'IG_Piko_ThreadsFix_v0.1.3.zip') as z:
    new = z.read('run.sh').decode()
    assert z.read('payload.zip') == payload, 'Patcher payload must remain byte-identical'
expected = hashlib.sha256(payload).hexdigest()
assert re.search(r'^PAYLOAD_SHA=(\w+)$', new, re.M).group(1) == expected
old_function = next(s for s in old.splitlines() if s.startswith('hash() {'))

def function(source, name):
    if name == 'ig_sha256':
        return next(s for s in source.splitlines() if s.startswith(name+'() {'))
    start = source.index(name+'() {\n')
    return source[start:source.index('\n}\n', start)+3]

with tempfile.TemporaryDirectory() as td:
    p = Path(td)
    data = p/'tool data with spaces.zip'
    data.write_bytes(payload)
    probe = p/'probe.sh'
    probe.write_text('set -eu\n'+old_function+'\nprintf "DIRECT=%s\\nFUNC=%s\\n" '
                     '"$(sha256sum "$1" | cut -d " " -f 1)" "$(hash "$1")"\n')
    r = subprocess.run([str(mksh), str(probe), str(data)], capture_output=True, text=True)
    assert r.returncode == 0 and r.stdout == 'DIRECT='+expected+'\nFUNC=\n', (r.stdout,r.stderr)
    print('REPRODUCED real mksh: direct SHA256 works; hash function call returns empty with exit 0')

    # Run the exact sed line copied into the user-facing repair command.
    (p/'run.sh').write_text(old)
    command = (root/'IG_Piko_ThreadsFix_v0.1.2_MKSH_RUN.txt').read_text()
    line = next(s for s in command.splitlines() if s.startswith('sed '))
    r = subprocess.run([str(mksh), '-c', line], env=dict(os.environ,D=str(p)), capture_output=True, text=True)
    assert r.returncode == 0, (r.stdout,r.stderr)
    fixed = (p/'run-mksh-fixed.sh').read_text()
    assert fixed == old.replace('hash','ig_sha256')
    assert '$(hash ' not in fixed and 'hash() {' not in fixed
    assert re.search(r'^PAYLOAD_SHA=(\w+)$',fixed,re.M).group(1) == expected

    for name, shell in [('mksh',[str(mksh)]), ('busybox-ash',[str(busybox),'ash']), ('posix-sh',['sh'])]:
        for label, source in [('existing-zip-repair',fixed),('rebuilt-0.1.3',new)]:
            work = p/(name+'-'+label);work.mkdir()
            test = p/'loader-test.sh'
            test.write_text('set -eu\nWORK=$1\nPAYLOAD_SHA='+expected+'\n'
                            'stop() { echo "STOP: $*" >&2; exit 7; }\n'
                            +function(source,'ig_sha256')+'\n'+function(source,'load_payload')+'\nload_payload\n')
            for mode in ('ok','truncated','corrupt','missing'):
                data.write_bytes(payload)
                staged = work/'payload.zip'
                if staged.exists():staged.unlink()
                if mode == 'truncated':data.write_bytes(payload[:-1])
                if mode == 'corrupt':data.write_bytes(b'broken'+payload[6:])
                if mode == 'missing':data.unlink()
                r = subprocess.run(shell+[str(test),str(work)], env=dict(os.environ,IG_THREADS_PAYLOAD=str(data)), capture_output=True, text=True)
                assert r.returncode == (0 if mode == 'ok' else 7), (name,label,mode,r.stdout,r.stderr)
                if mode == 'ok':assert staged.read_bytes() == payload
                else:assert not staged.exists()
            print('PASS',name,label,'valid binary accepted; corrupt/truncated/missing rejected')
print('PASS exact in-place repair preserves payload digest; new bundle uses identical patcher payload')
