"""Exercise the delivered deletion scopes on a disposable filesystem using real mksh."""
from pathlib import Path
import hashlib, os, subprocess, tempfile

root=Path(__file__).resolve().parents[1]
source=(root/'IG_Piko_Cleanup_20261204.sh').read_text()
shell=os.environ.get('MKSH_TEST_BIN',str(root/'shell-compat/mksh/usr/bin/mksh'))
expected='d3201f17a16842c32b62517b70dbdccd9fc9e8dbd23fe79cc6a529b2a730e3c3'
fixture=b'verified successful fixture apk'
for mode in ('ok','bad-apk','missing-apk','active-onekey','active-threads'):
    with tempfile.TemporaryDirectory() as td:
        p=Path(td);downloads=p/'sdcard/Download';tmp=p/'data/local/tmp'
        keep=downloads/'IG_Piko_ThreadsFix/20261204_140312'
        current=keep/'Instagram_456_Piko_ThreadsFix_v0.1.apk'
        current.parent.mkdir(parents=True);current.write_bytes(fixture)
        preserved=[keep/'before_Instagram456_Piko.apk',keep/'patch.log',
                   downloads/'morphe-manager-2.10.2.apk',downloads/'patches-3.12.0-dev.7.mpp',
                   downloads/'ks.keystore',downloads/'unrelated.apk',
                   downloads/'IG_Piko_ThreadsFix/20261205_101010/future.apk',
                   tmp/'IG_Piko_OneKey_20261205_101010_1/keep',
                   tmp/'Threads_NewWork/keep']
        removed=[downloads/'IG_Piko_OneKey/20261204_113141/large.apk',
                 downloads/'IG_Piko_ThreadsFix/20261204_135341/payload.zip',
                 downloads/'IG_Piko_OneKey_v0.1.1.sh',downloads/'IG_Piko_ResumeInstall_v0.3.sh',
                 downloads/'IG_Piko_ThreadsFix_v0.1.2.zip',downloads/'IG_Piko_ThreadsFix_v0.1.2_MKSH_RUN.txt',
                 tmp/'IG_Piko_OneKey_20261204_113141_1/runtime/lib/modules',
                 tmp/'IG_Piko_ThreadsFix_20261204_140312_2/helper.jar',
                 tmp/'ig_threads_fix_012/run.sh',tmp/'ig_threads_fix_013/run.sh',
                 tmp/'IG_Piko_ResumeInstall_fixed.sh']
        for path in preserved+removed:path.parent.mkdir(parents=True,exist_ok=True);path.write_bytes(b'preserve or delete fixture')
        if mode=='bad-apk':current.write_bytes(b'corrupt')
        if mode=='missing-apk':current.unlink()
        if mode.startswith('active-'):
            (tmp/('ig_piko_onekey.lock' if mode=='active-onekey' else 'ig_piko_threads_fix.lock')).mkdir()
        # All literal deletion paths must be redirected before this test is run.
        script=source.replace('/sdcard/Download',str(downloads)).replace('/data/local/tmp',str(tmp))
        assert script.count(str(downloads))==source.count('/sdcard/Download')
        assert script.count(str(tmp))==source.count('/data/local/tmp')
        script=script.replace(expected,hashlib.sha256(fixture).hexdigest())
        runner=p/'cleanup.sh';runner.write_text(script)
        r=subprocess.run([shell,str(runner)],capture_output=True,text=True)
        assert r.returncode==(0 if mode=='ok' else 1),(mode,r.returncode,r.stdout,r.stderr)
        assert all(x.exists() for x in preserved),mode
        assert all(x.exists()==(mode!='ok') for x in removed),mode
        assert current.exists()==(mode!='missing-apk')
        print('PASS cleanup scope:',mode,'keeps successful result, backup, shared inputs, unrelated and future files')
