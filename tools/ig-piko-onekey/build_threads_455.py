"""Rebuild the pinned Threads 455 release with the original, unmodified Manager host.

Requires JDK 21+, vendor/morphe-manager-2.10.2.apk and the repository's public ks.keystore.
The APK itself is delivered privately; this script, verifier and receipt stay in Git.
"""
from pathlib import Path
import argparse,hashlib,io,json,lzma,subprocess,urllib.request,zipfile

ROOT=Path(__file__).resolve().parent
parser=argparse.ArgumentParser();parser.add_argument('--output',type=Path,required=True)
args=parser.parse_args();output=args.output.resolve();work=ROOT/'threads-upgrade/full-build'
work.mkdir(parents=True,exist_ok=True);(work/'tmp').mkdir(exist_ok=True)
sha=lambda p:hashlib.sha256(p.read_bytes()).hexdigest()
def check(p,digest):
    if not p.is_file() or sha(p)!=digest:raise ValueError('Missing or mismatched pinned file: '+str(p))
def run(*a):subprocess.run(a,cwd=ROOT,check=True)
def obtain(path,url,digest):
    if not path.exists():
        request=urllib.request.Request(url,headers={'User-Agent':'Mozilla/5.0'})
        with urllib.request.urlopen(request,timeout=60) as src,path.with_suffix('.part').open('wb') as dst:
            while chunk:=src.read(1024*1024):dst.write(chunk)
        path.with_suffix('.part').rename(path)
    check(path,digest)
manager=ROOT/'vendor/morphe-manager-2.10.2.apk'
check(manager,'51f182516d93f46bf783e9e1878301ca9153cc3c44dc22f0d0a882f1469e4226')
host=ROOT/'vendor/host.jar'
if not host.exists():
    with zipfile.ZipFile(manager) as z:host.write_bytes(lzma.decompress(z.read('assets/jvm/patcher-host.jar.xz')))
check(host,'8565a5f087d4c238212c36b0b5e15d3e5bd5bc247aed8f62546bc04bb2d80ce2')
helper=ROOT/'helper.jar'
if not helper.exists():
    with zipfile.ZipFile(ROOT/'IG_Piko_ThreadsFix_v0.1.3.zip') as z:
        with zipfile.ZipFile(io.BytesIO(z.read('payload.zip'))) as inner:helper.write_bytes(inner.read('helper.jar'))
check(helper,'43ea7f5c4bc1e6f74395c11cffc3a7c8caf13bf58338bc5d7c6b85c37cc4f0dc')
key=ROOT/'vendor/ks.keystore'
if not key.exists():key=ROOT.parents[1]/'ks.keystore'
check(key,'a399c9779776fd78c5a435c3d311196cee87fadea22756b54a4fdf977924a551')
stock=ROOT/'threads-upgrade/Threads_455.0.0.55.72_APKPure.xapk'
mpp=ROOT/'threads-upgrade/patches-0.0.18.mpp'
obtain(stock,'https://d.apkpure.com/b/XAPK/com.instagram.barcelona?versionCode=512508369','5b1fb7805763762b33057d1f7813a2d435e637ad064a7267edf24c6041010cf9')
obtain(mpp,'https://github.com/SysAdminDoc/HushThreads/releases/download/v0.0.18/patches-0.0.18.mpp','d2ea9f291e71aaebaeb5ab0d91ff054185eabd14077c74c206afd67554c83005')
classes=ROOT/'threads-upgrade/classes';classes.mkdir(exist_ok=True)
cp=str(classes)+':'+str(helper)+':'+str(host)
run('java','-m','jdk.compiler/com.sun.tools.javac.Main','-source','17','-target','17','-cp',str(helper)+':'+str(host),'-d',str(classes),'src/ThreadsOneKey.java')
run('java','-cp',cp,'ThreadsOneKey','stock',str(stock),str(work))
run('java','-cp',cp,'ThreadsOneKey','bundle',str(mpp))
# Match the explicitly verified default patch names, not a generic "all patches" selection.
receipt=json.loads((ROOT/'Threads_Hush_455_Build_Receipt_20261204.json').read_text())
patches=receipt['patches'];assert len(patches)==21
request=dict(packageName='com.instagram.barcelona',inputFile=str(stock),outputFile=str(work/'unsigned.apk'),
    mergedApkFile=str(work/'merged.apk'),temporaryDir=str(work/'tmp'),workspaceDir=str(work/'workspace'),
    bundles=[dict(uid=1,patchesFile=str(mpp),patches=patches,options={})],stripUnusedNativeLibs=False,
    device=dict(supportedAbis=['arm64-v8a','armeabi-v7a'],localeTags=['zh-TW','en-US'],densityDpi=480))
(work/'request.json').write_text(json.dumps(request))
(work/'commands.jsonl').write_text(json.dumps(dict(type='run',requestFile=str(work/'request.json')))+'\n')
(work/'events.jsonl').write_text('')
# Manager APK supplies its unmodified frameworks/android resources; no engine edits are needed.
with (work/'host.log').open('w') as log:
    subprocess.run(['java','-Xmx3g','-Djava.vendor=The Android Project','-Djava.io.tmpdir='+str(work/'tmp'),
        '-cp',str(host)+':'+str(manager),'app.morphe.manager.patcher.host.HostMainKt',str(work/'commands.jsonl'),
        str(work/'events.jsonl')],cwd=ROOT,stdout=log,stderr=subprocess.STDOUT,check=True,timeout=900)
run('java','-cp',cp,'ThreadsOneKey','release-sign',str(work),str(stock),str(mpp),str(key),str(output))
print('OUTPUT_BYTES',output.stat().st_size,'OUTPUT_SHA256',sha(output))
print('Rebuilds may differ byte-for-byte; update the installer digest and independently verify before delivery.')
