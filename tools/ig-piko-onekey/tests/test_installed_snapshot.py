"""Exercise the actual installed-APK snapshot transaction with no historical Download file."""
from pathlib import Path
import hashlib,os,subprocess,tempfile,zipfile

root=Path(__file__).resolve().parents[1]
shell_exe=os.environ.get("IG_TEST_SHELL","sh")
with zipfile.ZipFile(root/'IG_Piko_ThreadsFix_v0.1.3.zip') as bundle:
    source=bundle.read('run.sh').decode()
assert '20261204_113141' not in source
assert 'BASE=/sdcard/Download/' not in source
def function(name):
    if name=='ig_sha256': return next(line for line in source.splitlines() if line.startswith('ig_sha256() {'))
    start=source.index(name+'() {\n');end=source.index('\n}\n',start)+3
    return source[start:end]
with tempfile.TemporaryDirectory() as td:
    p=Path(td);work=p/'private work';out=p/'download backup';work.mkdir();out.mkdir()
    apk=p/'installed base with spaces.apk';original=bytes(range(256))*8192+b'installed'
    script=p/'snapshot.sh'
    script.write_text('''set -eu
IG_PATH=$1; WORK=$2; OUT=$3
stop() { echo "STOP: $*" >&2; exit 7; }
say() { echo "$*"; }
cp() {
    /bin/cp "$@"
    case "$SNAPSHOT_MODE:$2" in
        mutate_source:"$WORK/installed-before.apk") printf changed >> "$IG_PATH";;
        corrupt_snapshot:"$WORK/installed-before.apk") printf broken > "$2";;
        corrupt_backup:"$OUT/before_Instagram456_Piko.apk") printf broken > "$2";;
    esac
}
'''+function('ig_sha256')+'\n'+function('snapshot_installed')+'\nsnapshot_installed\n')
    for mode in ('ok','mutate_source','corrupt_snapshot','corrupt_backup','missing'):
        apk.write_bytes(original)
        for parent in (work,out):
            for child in parent.iterdir(): child.unlink()
        if mode=='missing': apk.unlink()
        r=subprocess.run([shell_exe,str(script),str(apk),str(work),str(out)],env=dict(os.environ,SNAPSHOT_MODE=mode),capture_output=True,text=True)
        assert r.returncode==(0 if mode=='ok' else 7),(mode,r.stdout,r.stderr)
        if mode=='ok':
            expected=hashlib.sha256(original).hexdigest()
            assert (work/'installed-before.apk').read_bytes()==original
            assert (out/'before_Instagram456_Piko.apk').read_bytes()==original
            assert (out/'before.sha256').read_text().strip()==expected
            assert expected!='65eab2f9d0d5367894fb3d2480e64c0b6743d15b3aa212d49328deefc3f36055'
        else:
            assert not (out/'before.sha256').exists()
        print('PASS installed snapshot:',mode)

    # The actual cached runtime assets were decoded/verified in the earlier bootstrap tests.
    cached=root/'tests/art-bootstrap'
    valid=p/'runtime cache with spaces';(valid/'runtime/lib').mkdir(parents=True)
    (valid/'java').write_bytes((cached/'java').read_bytes());(valid/'java').chmod(0o700)
    (valid/'runtime/lib/modules').symlink_to(cached/'runtime/lib/modules')
    (valid/'host.jar').symlink_to(cached/'host.jar')
    cache_script=p/'cache.sh'
    cache_script.write_text('set -eu\n'+function('ig_sha256')+'\n'+function('cache_ok')+'\ncache_ok "$1"\n')
    result=subprocess.run([shell_exe,str(cache_script),str(valid)],capture_output=True,text=True)
    assert result.returncode==0,(result.stdout,result.stderr)
    (valid/'host.jar').unlink();(valid/'host.jar').write_bytes(b'corrupt host')
    result=subprocess.run([shell_exe,str(cache_script),str(valid)],capture_output=True,text=True)
    assert result.returncode!=0
    print('PASS timestamp-independent cache lookup accepts real runtime hashes and rejects changed host')
