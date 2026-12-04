"""Test the delivered full cleanup in disposable trees with real mksh and BusyBox.

No test command is allowed to retain an original phone path. The PackageManager mock
requires pipe-only descriptors and only implements the two read-only package queries.
"""
from pathlib import Path
import hashlib,os,shutil,subprocess,tempfile

root=Path(__file__).resolve().parents[1]
source=(root/'IG_Threads_Update_Cleanup_v0.2.sh').read_text()
bb=(root/'shell-compat/busybox/bin/busybox').resolve()
mksh=root/'shell-compat/mksh/usr/bin/mksh';ash=root/'shell-compat/busybox/bin/ash'
original_ig=b'installed verified IG fixture';original_threads=b'installed verified Threads fixture'
digest=lambda b:hashlib.sha256(b).hexdigest()
modes=['ok','bad_ig','bad_threads','shell_uid','active_ig','active_threads','unknown_key',
       'outside_link','scan_error','delete_error','fake_rm_success','postscan_error','ig_changes','download_alias']
def put(path,data=b'update fixture'):
    path.parent.mkdir(parents=True,exist_ok=True);path.write_bytes(data);return path
def link(src,dest):
    dest.parent.mkdir(parents=True,exist_ok=True)
    try:os.link(src,dest)
    except OSError:shutil.copyfile(src,dest)
    return dest
for shell in (mksh,ash):
 for mode in modes:
  with tempfile.TemporaryDirectory(prefix='cleanup-fixture-',dir=root/'tests') as td:
   p=Path(td).resolve();dl=p/'Download';tmp=p/'local-tmp';dl.mkdir();tmp.mkdir()
   apps=p/'private installed apps';ig=put(apps/'IG/base.apk',original_ig);threads=put(apps/'Threads/base.apk',original_threads)
   prefs=put(apps/'IG/shared_prefs/keep.xml',b'login and floating tab settings')
   outside=p/'outside';outside_sentinel=put(outside/'private-data',b'untouched')
   removed=[]
   for name in ['IG_Piko_OneKey/20261204_113141/large.apk','IG_Piko_ThreadsFix/20261204_140312/Instagram_456_Piko_ThreadsFix_v0.1.apk',
                'IG_Piko_ThreadsFix/20261204_140312/before_Instagram456_Piko.apk','Threads_Hush_OneKey/20261204_151240/before_Threads.apk',
                'Threads_Hush_OneKey/20261204_151240/install.log','deep/subfolder/IG_Piko_ThreadsFix_v0.1.2/run.sh',
                'IG_Piko_OneKey_v0.1.1 (1).sh','IG_Piko_ThreadsFix_v0.1.2 (2).zip','IG_Piko_ThreadsFix_v0.1.2_MKSH_RUN.txt',
                'Threads_Hush_455_Install_v0.1 (1).sh','Threads_455.0.0.55.72_Hush_0.0.18_iQOO12Pro (1).apk',
                'com.instagram.android_456.0.0.53.78-386214534_2dpi_3feat_3efecc63a9e8b27a59d3a21272ff3822_apkmirror.com (1).apkm',
                'another/deep/Morphe-Manager-2.10.2.apk','patches-3.12.0-dev.7 (1).mpp','patches-0.0.18.mpp']:
    removed.append(put(dl/name))
   for name in ['IG_Piko_OneKey_20261204_113141_100/runtime/lib/modules','IG_Piko_ThreadsFix_20261204_140312_200/helper.jar',
                'ig_threads_fix_012/run.sh','ig_threads_fix_013/payload.zip','IG_Piko_ResumeInstall_fixed.sh',
                'IG_Piko_ResumeInstall_pipe.sh','IG_Piko_Cleanup_20261204.sh','Threads_Hush_455_Install_v0.1.sh']:
    removed.append(put(tmp/name))
   public_key=link(root/'vendor/ks.keystore',dl/'ks.keystore');removed.append(public_key)
   removed.append(link(root/'vendor/ks.keystore',dl/'deep/renamed signing material.bin'))
   removed.append(link(root/'vendor/morphe-manager-2.10.2.apk',dl/'deep/renamed installer.bin'))
   removed.append(link(root/'vendor/patches-3.12.0-dev.7.mpp',dl/'deep/arbitrary bundle.bin'))
   nested_link=dl/'IG_Piko_ThreadsFix/external';nested_link.symlink_to(outside,target_is_directory=True)
   preserved=[prefs,outside_sentinel,put(dl/'Instagram/photo.jpg'),put(dl/'Threads/video.mp4'),
              put(dl/'charge_trace_OS7_PL9_DIRECT.sh'),put(dl/'private-other.keystore',b'user private key'),
              put(dl/'patches-0.0.19.mpp'),put(dl/'morphe-manager-2.11.0.apk'),put(dl/'IG_Piko_personal-notes.txt')]
   same_size=dl/'same-size unrelated file.bin'
   with same_size.open('wb') as f:f.seek((root/'vendor/ks.keystore').stat().st_size-1);f.write(b'\0')
   preserved.append(same_size)
   pm=p/'package service'
   pm.write_text('''#!/usr/bin/env python3
import os,stat,sys
from pathlib import Path
assert all(stat.S_ISFIFO(os.fstat(fd).st_mode) for fd in (0,1,2))
assert os.fstat(1).st_ino==os.fstat(2).st_ino
args=sys.argv[1:];assert args[:3]==['path','--user','0'] and len(args)==4,args
folder={'com.instagram.android':'IG','com.instagram.barcelona':'Threads'}[args[3]]
print('package:'+str(Path(os.environ['TEST_ROOT'])/'private installed apps'/folder/'base.apk'))
''');pm.chmod(0o700)
   tools=p/'tools';tools.mkdir()
   getprop=tools/'getprop';getprop.write_text('#!/bin/sh\ncase "$1" in ro.product.model) echo V2329A;;ro.build.version.sdk) echo 37;;*) exit 1;;esac\n');getprop.chmod(0o700)
   target=dl/'Threads_455.0.0.55.72_Hush_0.0.18_iQOO12Pro (1).apk'
   wrapper=p/'busybox-wrapper'
   wrapper.write_text('''#!/usr/bin/env python3
import os,sys
from pathlib import Path
p=Path(os.environ['TEST_ROOT']);mode=os.environ['TEST_MODE'];args=sys.argv[1:]
if args[0]=='find':
 c=p/'find-counter';n=int(c.read_text())+1 if c.exists() else 1;c.write_text(str(n))
 if mode=='scan_error' or (mode=='postscan_error' and n==4):sys.exit(3)
if args[0]=='rm' and args[-1]==os.environ['TEST_DELETE_TARGET']:
 if mode=='delete_error':sys.exit(4)
 if mode=='fake_rm_success':sys.exit(0)
 if mode=='ig_changes':(p/'private installed apps/IG/base.apk').write_bytes(b'independent IG update')
os.execv(os.environ['TEST_BB'],[os.environ['TEST_BB']]+args)
''');wrapper.chmod(0o700)
   if mode=='bad_ig':ig.write_bytes(b'wrong IG')
   if mode=='bad_threads':threads.write_bytes(b'wrong Threads')
   if mode=='active_ig':(tmp/'ig_piko_onekey.lock').mkdir()
   if mode=='active_threads':(tmp/'ig_piko_threads_fix.lock').mkdir()
   if mode=='unknown_key':public_key.unlink();public_key.write_bytes(b'user private signing key, not the repo key');removed.remove(public_key);preserved.append(public_key)
   if mode=='outside_link':
    other=dl/'other';other.mkdir();alias=other/'IG_Piko_OneKey';alias.symlink_to(outside,target_is_directory=True);preserved.append(alias)
   dl_arg=dl
   if mode=='download_alias':dl_arg=p/'sdcard-alias';dl_arg.symlink_to(dl,target_is_directory=True)
   script=source.replace('/sdcard/Download',str(dl_arg)).replace('/data/local/tmp',str(tmp)).replace('/system/bin/pm','"$CM_PM_TEST"')
   assert script.count(str(dl_arg))==source.count('/sdcard/Download')
   assert script.count(str(tmp))==source.count('/data/local/tmp')
   script=script.replace('d3201f17a16842c32b62517b70dbdccd9fc9e8dbd23fe79cc6a529b2a730e3c3',digest(original_ig))
   script=script.replace('6998a8b848a0e527d93c24a48cf93f2de0cd44e711999dcda763fbd46d11e510',digest(original_threads))
   uid='2000' if mode=='shell_uid' else '0'
   script='cm_test_uid() { echo '+uid+'; }\n'+script.replace('$(id -u)','$(cm_test_uid)')
   path=dl/'IG_Threads_Update_Cleanup_v0.2.sh';path.write_text(script);removed.append(path)
   env=dict(os.environ,PATH=str(tools)+':'+os.environ['PATH'],TEST_ROOT=str(p),TEST_MODE=mode,TEST_BB=str(bb),
            TEST_DELETE_TARGET=str(target),IG_THREADS_CLEAN_BB=str(wrapper),CM_PM_TEST=str(pm))
   r=subprocess.run([str(shell),str(path)],capture_output=True,text=True,env=env)
   expected=0 if mode in ('ok','download_alias') else 2 if mode in ('unknown_key','outside_link') else 1
   assert r.returncode==expected,(shell.name,mode,r.returncode,r.stdout,r.stderr)
   assert ('CLEANUP_COMPLETE\n' in r.stdout)==(expected==0),(mode,r.stdout)
   assert all(f.exists() for f in preserved),(mode,[str(f) for f in preserved if not f.exists()])
   assert prefs.read_bytes()==b'login and floating tab settings' and outside_sentinel.read_bytes()==b'untouched'
   if mode!='ig_changes':assert ig.read_bytes()==(b'wrong IG' if mode=='bad_ig' else original_ig)
   assert threads.read_bytes()==(b'wrong Threads' if mode=='bad_threads' else original_threads)
   no_mutation=mode in ('bad_ig','bad_threads','shell_uid','active_ig','active_threads','scan_error')
   if no_mutation:assert all(f.exists() for f in removed),(mode,r.stdout,r.stderr)
   if expected in (0,2):assert all(not f.exists() for f in removed),(mode,[str(f) for f in removed if f.exists()],r.stdout)
   assert not (tmp/'ig_threads_full_cleanup.lock').exists()
   assert not list(tmp.glob('ig_threads_cleanup_*'))
   if expected==0:
    assert 'REMAINING_MATCHES=0' in r.stdout and 'INSTALLED_IG_THREADS_UNCHANGED' in r.stdout
    # Re-running remains safe and removes only the newly downloaded cleanup script itself.
    path.write_text(script);r2=subprocess.run([str(shell),str(path)],capture_output=True,text=True,env=env)
    assert r2.returncode==0 and 'REMOVED_ITEMS=1\n' in r2.stdout and not path.exists(),(mode,r2.stdout,r2.stderr)
   print('PASS',shell.name,mode,'exact scopes, renamed inputs, backup deletion, private data/key protection, honest counts and self-removal')
