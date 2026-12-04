"""Run the delivered installer on real mksh/ash with FIFO-only mock Android services."""
from pathlib import Path
import hashlib,json,os,subprocess,tempfile

root=Path(__file__).resolve().parents[1]
source=(root/'Threads_Hush_455_Install_v0.1.sh').read_text()
shells=[root/'shell-compat/mksh/usr/bin/mksh',root/'shell-compat/busybox/bin/ash']
apk_bytes=bytes(range(256))*4096+b'patched Threads fixture'
ig_bytes=b'link-fixed IG fixture';before=b'previous Threads fixture'
sha=lambda b:hashlib.sha256(b).hexdigest()
for shell in shells:
 for mode in ('ok','bad_apk','bad_ig','failure','fake_success','false_exit_zero','installed_wrong','ig_changed','moving_before'):
  with tempfile.TemporaryDirectory() as td:
   p=Path(td);downloads=p/'Download';downloads.mkdir();tools=p/'tools';tools.mkdir()
   apk=downloads/'Threads_455.0.0.55.72_Hush_0.0.18_iQOO12Pro (1).apk';apk.write_bytes(apk_bytes)
   old=p/'old Threads.apk';old.write_bytes(before);ig=p/'IG.apk';ig.write_bytes(ig_bytes)
   prefs=p/'private app data';prefs.write_bytes(b'login data sentinel')
   (tools/'getprop').write_text('#!/bin/sh\ncase "$1" in ro.product.model) echo V2329A;; ro.build.version.sdk) echo 37;; *) exit 1;; esac\n')
   (tools/'id').write_text('#!/bin/sh\n[ "$1" = -u ] && echo 0\n')
   for f in tools.iterdir():f.chmod(0o700)
   pm=p/'package service'
   pm.write_text('''#!/usr/bin/env python3
import json,os,stat,sys
from pathlib import Path
p=Path(os.environ['TEST_ROOT']);mode=os.environ['TEST_MODE'];args=sys.argv[1:]
for fd in (0,1,2):assert stat.S_ISFIFO(os.fstat(fd).st_mode),(args,fd)
assert os.fstat(1).st_ino==os.fstat(2).st_ino
if args[:1]==['path']:
 assert args[:3]==['path','--user','0']
 if args[3]=='com.instagram.android':target=p/'IG.apk'
 else:
  assert args[3]=='com.instagram.barcelona'
  counter=p/'path-count';n=int(counter.read_text())+1 if counter.exists() else 1;counter.write_text(str(n))
  target=p/('new Threads.apk' if (p/'installed').exists() else 'old Threads.apk')
  if mode=='moving_before' and n==2:target=p/'changed-before.apk';target.write_bytes(b'other installed build')
 print('package:'+str(target));sys.exit(0)
assert args[:1]==['install']
b=sys.stdin.buffer.read();assert args==['install','-r','--user','0','-S',str(len(b)),'--','-'],args
(p/'install-input').write_bytes(b)
print('package service diagnostic',file=sys.stderr)
if mode in ('ok','installed_wrong','ig_changed'):
 (p/'new Threads.apk').write_bytes(b if mode!='installed_wrong' else b'wrong output')
 (p/'installed').touch()
 if mode=='ig_changed':(p/'IG.apk').write_bytes(b'IG changed independently')
print('Success' if mode in ('ok','fake_success','installed_wrong','ig_changed') else 'Failure [TEST]')
sys.exit(1 if mode in ('failure','fake_success') else 0)
''');pm.chmod(0o700)
   script=source.replace('/sdcard/Download',str(downloads)).replace('/system/bin/pm','"$HUSH_PM_TEST"')
   # BusyBox ash may prefer its internal id applet over PATH. Model uid=0 explicitly.
   script='hush_test_uid() { echo 0; }\n'+script.replace('$(id -u)','$(hush_test_uid)')
   script=script.replace('6998a8b848a0e527d93c24a48cf93f2de0cd44e711999dcda763fbd46d11e510',sha(apk_bytes))
   script=script.replace('d3201f17a16842c32b62517b70dbdccd9fc9e8dbd23fe79cc6a529b2a730e3c3',sha(ig_bytes)).replace('HUSH_APK_BYTES=162246240','HUSH_APK_BYTES='+str(len(apk_bytes)))
   if mode=='bad_apk':apk.write_bytes(b'X'+apk_bytes[1:])
   if mode=='bad_ig':ig.write_bytes(b'not the verified IG')
   f=p/'installer.sh';f.write_text(script)
   r=subprocess.run([str(shell),str(f)],capture_output=True,text=True,env=dict(os.environ,PATH=str(tools)+':'+os.environ['PATH'],TEST_ROOT=str(p),TEST_MODE=mode,HUSH_PM_TEST=str(pm)))
   assert r.returncode==(0 if mode=='ok' else 1),(shell,mode,r.returncode,r.stdout,r.stderr)
   assert ('THREADS_INSTALL_VERIFIED' in r.stdout)==(mode=='ok'),(mode,r.stdout)
   assert prefs.read_bytes()==b'login data sentinel'
   installed=mode in ('ok','installed_wrong','ig_changed')
   assert (p/'installed').exists()==installed
   assert ('Threads 已安裝成功' in r.stderr)==(mode in ('installed_wrong','ig_changed')),(mode,r.stderr)
   called=mode not in ('bad_apk','bad_ig','moving_before')
   assert (p/'install-input').exists()==called
   if called:assert (p/'install-input').read_bytes()==apk_bytes
   backups=list(downloads.glob('Threads_Hush_OneKey/*/before_Threads.apk'))
   if mode not in ('bad_apk','bad_ig'):
    assert len(backups)==1 and backups[0].read_bytes()==before
    assert backups[0].with_name('before.sha256').read_text().strip()==sha(before)
   print('PASS',shell.name,mode,'backup, FIFO descriptors, exact stream, -- delimiter, result/hash gates, unchanged data sentinel')
