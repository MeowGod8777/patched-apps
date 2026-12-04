"""Exercise actual binary loader from stdin, without a readable script $0."""
from pathlib import Path
import base64,hashlib,io,json,os,re,subprocess,tempfile,zipfile

root=Path(__file__).resolve().parents[1]
shell_exe=os.environ.get("IG_TEST_SHELL","sh")
old=root/'IG_Piko_ThreadsFix_v0.1.1.sh'
original=old.read_bytes()
expected_old=re.search(rb'^PAYLOAD_SHA=(\w+)$',original,re.M).group(1).decode()
old_command='sed \'1,/^__IG_THREADS_PAYLOAD_BASE64__$/d\' "$1" | base64 -d'
with tempfile.TemporaryDirectory() as td:
    p=Path(td)
    # These are reproduced failure modes, not claims about the user's phone.
    marker_cr=p/'marker-cr.sh'
    marker_cr.write_bytes(original.replace(b'\n__IG_THREADS_PAYLOAD_BASE64__\n',b'\n__IG_THREADS_PAYLOAD_BASE64__\r\n',1))
    decoded=subprocess.run([shell_exe,'-c',old_command,'sh',str(marker_cr)],capture_output=True)
    assert hashlib.sha256(decoded.stdout).hexdigest()!=expected_old
    print('REPRODUCED old exact-marker pipeline fails when marker carries CR')
    unrelated=p/'runner-shell';unrelated.write_text('# Runner shell, not the downloaded script\n')
    decoded=subprocess.run([shell_exe,'-c','sed \'1,/^__IG_THREADS_PAYLOAD_BASE64__$/d\' "$0" | base64 -d',str(unrelated)],capture_output=True)
    assert hashlib.sha256(decoded.stdout).hexdigest()!=expected_old
    print('REPRODUCED old self-reader fails when $0 belongs to Runner shell')
    outer=root/'IG_Piko_ThreadsFix_v0.1.3.zip'
    with zipfile.ZipFile(outer) as z:
        assert z.testzip() is None
        assert set(z.namelist())=={'run.sh','payload.zip','README.txt'}
        source=z.read('run.sh').decode();payload=z.read('payload.zip')
        assert '\r' not in source and '__IG_THREADS_PAYLOAD_BASE64__' not in source
        z.extractall(p/'bundle')
    assert zipfile.ZipFile(io.BytesIO(payload)).testzip() is None
    expected=re.search(r'^PAYLOAD_SHA=(\w+)$',source,re.M).group(1)
    assert hashlib.sha256(payload).hexdigest()==expected
    command=(root/'IG_Piko_ThreadsFix_v0.1.3_RUN.txt').read_text()
    assert hashlib.sha256(outer.read_bytes()).hexdigest() in command
    assert 'IG_THREADS_PAYLOAD="$D/payload.zip" sh "$D/run.sh"' in command
    def func(name):
        if name=='ig_sha256':return next(s for s in source.splitlines() if s.startswith('ig_sha256() {'))
        start=source.index(name+'() {\n');end=source.index('\n}\n',start)+3
        return source[start:end]
    work=p/'private work';work.mkdir()
    binary=p/'tool data with spaces.zip'
    shell='set -eu\nWORK=$1\nPAYLOAD_SHA='+expected+'\nstop() { echo "STOP: $*" >&2; exit 7; }\n'+func('ig_sha256')+'\n'+func('load_payload')+'\nload_payload\n'
    for mode in ('ok','truncated','corrupt','missing'):
        binary.write_bytes(payload)
        staged=work/'payload.zip'
        if staged.exists():staged.unlink()
        if mode=='truncated':binary.write_bytes(payload[:-100])
        if mode=='corrupt':binary.write_bytes(b'bad'+payload[3:])
        if mode=='missing':binary.unlink()
        # sh -s intentionally has no script pathname; the binary payload is explicit.
        r=subprocess.run([shell_exe,'-s','--',str(work)],input=shell,text=True,capture_output=True,
                         env=dict(os.environ,IG_THREADS_PAYLOAD=str(binary)),cwd=p)
        assert r.returncode==(0 if mode=='ok' else 7),(mode,r.stdout,r.stderr)
        if mode=='ok':assert staged.read_bytes()==payload
        else:assert not staged.exists()
        print('PASS stdin binary loader:',mode)
    print('PASS bundled LF source, ZIP CRCs, explicit payload path and launcher bundle hash')
