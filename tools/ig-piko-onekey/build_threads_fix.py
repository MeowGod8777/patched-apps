"""Build the small follow-up payload; reuse the verified phone's existing JVM/host."""
from pathlib import Path
import base64,hashlib,subprocess,zipfile

ROOT=Path(__file__).resolve().parent
VERSION='0.1.3'
BUILD=ROOT/'threads-fix-build'
BUILD.mkdir(exist_ok=True)
def run(*args):
    subprocess.run(args,cwd=ROOT,check=True)
stubs={
'android/content/pm/ApplicationInfo.java':'''package android.content.pm; public class ApplicationInfo { public int uid; public String packageName; }''',
'android/content/pm/PackageInfo.java':'''package android.content.pm; public class PackageInfo { public String packageName; public ApplicationInfo applicationInfo; public Signature[] signatures; public SigningInfo signingInfo; }''',
'android/content/pm/Signature.java':'''package android.content.pm; public class Signature { private byte[] b; public Signature(byte[] b){this.b=b.clone();} public byte[] toByteArray(){return b.clone();} public boolean equals(Object o){return o instanceof Signature&&java.util.Arrays.equals(b,((Signature)o).b);} public int hashCode(){return java.util.Arrays.hashCode(b);} }''',
'android/content/pm/SigningInfo.java':'''package android.content.pm; public class SigningInfo { public Signature[] current; public Signature[] history; public Signature[] getApkContentsSigners(){return current;} public Signature[] getSigningCertificateHistory(){return history;} }''',
'android/content/pm/PackageManager.java':'''package android.content.pm; public class PackageManager { public static final int GET_SIGNING_CERTIFICATES=0x08000000; public java.util.Map<String,PackageInfo> apps=new java.util.HashMap<>(); public java.util.Map<Integer,String[]> owners=new java.util.HashMap<>(); public PackageInfo getPackageInfo(String n,int f)throws NameNotFoundException {if(f!=GET_SIGNING_CERTIFICATES)throw new AssertionError(); PackageInfo p=apps.get(n); if(p==null)throw new NameNotFoundException();return p;} public String[] getPackagesForUid(int u){return owners.get(u);} public static class NameNotFoundException extends Exception {} }''',
'android/content/Context.java':'''package android.content; public class Context { public String name; public android.content.pm.PackageManager packages; public String getPackageName(){return name;} public android.content.pm.PackageManager getPackageManager(){return packages;} }''',
'android/os/Process.java':'''package android.os; public class Process { public static int uid=10001; public static int myUid(){return uid;} }''',
'android/util/Base64.java':'''package android.util; public class Base64 { public static final int DEFAULT=0; public static byte[] decode(String s,int f){return java.util.Base64.getDecoder().decode(s);} }''',
'android/util/Log.java':'''package android.util; public class Log { public static int i(String t,String s){return 0;} public static int w(String t,String s){return 0;} }''',
'app/morphe/extension/shared/Utils.java':'''package app.morphe.extension.shared; public class Utils { public static android.content.Context context; public static android.content.Context getContext(){return context;} }''',
}
stubpaths=[]
for name,text in stubs.items():
    p=BUILD/'stubs-src'/name;p.parent.mkdir(parents=True,exist_ok=True);p.write_text(text);stubpaths.append(str(p))
run('java','-m','jdk.compiler/com.sun.tools.javac.Main','-source','8','-target','8','-d',str(BUILD/'stubs'),*stubpaths)
certificate=(ROOT/'resources/threads-meta-certificate.b64').read_text().strip()
assert hashlib.sha256(base64.b64decode(certificate)).hexdigest()=='5367570bad488d8da6a0fab78d9766a1a4c23c3c70fac0ad2e91c8f0bd58b432'
source=BUILD/'IGThreadsTrust.java'
source.write_text((ROOT/'src/IGThreadsTrust.java.in').read_text().replace('@THREADS_CERT_B64@',certificate))
run('java','-m','jdk.compiler/com.sun.tools.javac.Main','-source','8','-target','8','-cp',str(BUILD/'stubs'),'-d',str(BUILD/'extension'),str(source))
run('java','-cp','vendor/r8-8.3.37.jar','com.android.tools.r8.D8','--release','--min-api','28','--output',str(BUILD/'extension.dex.jar'),str(BUILD/'extension/app/morphe/extension/instagram/utils/IGThreadsTrust.class'))
with zipfile.ZipFile(BUILD/'extension.dex.jar') as z:
    dex=z.read('classes.dex')
run('java','-m','jdk.compiler/com.sun.tools.javac.Main','-source','17','-target','17','-cp','vendor/host.jar:helper.jar','-d',str(BUILD/'cli'),'src/IGThreadsFix.java')
fp=subprocess.check_output(['java','-cp',str(BUILD/'cli')+':helper.jar:vendor/host.jar','IGThreadsFix','fingerprint','vendor/patches-3.12.0-dev.7.mpp'],cwd=ROOT,text=True).strip()
assert len(fp)==64
notice='''IG Threads follow-up candidate 0.1.2, GPL-3.0.
Same-key mapping and Threads certificate adapted from SysAdminDoc/HushGram
ba0a3f1938027af9f1c853da519f8782a820e84e, InstagramSignature.java.
Original source credits Andrew Liang and Hushfacebook/HushGram contributors.
Source: https://github.com/SysAdminDoc/HushGram/blob/ba0a3f1938027af9f1c853da519f8782a820e84e/extensions/instagram/src/main/java/app/hushgram/extension/instagram/misc/InstagramSignature.java
Adaptation scope: exact Threads package and existing public repository build key;
existing Piko self-signature handling remains unchanged.
The payload includes the previously verified OneKey helper/ART bootstrap and the
repository's intentionally public build keystore. No new signing key is generated.
Compile-only Android/Utils stubs are not shipped.
'''
(BUILD/'NOTICE.txt').write_text(notice)
jar=BUILD/'threads-fix.jar'
with zipfile.ZipFile(jar,'w',compression=zipfile.ZIP_DEFLATED) as z:
    entries=[('threads-trust.dex',dex),('original-signers.fp',(fp+'\n').encode()),('NOTICE.txt',notice.encode())]
    entries += [(p.relative_to(BUILD/'cli').as_posix(),p.read_bytes()) for p in sorted((BUILD/'cli').rglob('*.class'))]
    for name,data in entries:
        i=zipfile.ZipInfo(name,(2026,12,4,0,0,0));i.compress_type=zipfile.ZIP_DEFLATED;z.writestr(i,data)
components={'threads-fix.jar':jar.read_bytes(),'helper.jar':(ROOT/'helper.jar').read_bytes(),
            'bootstrap.dex.jar':(ROOT/'bootstrap.dex.jar').read_bytes(),'ks.keystore':(ROOT/'vendor/ks.keystore').read_bytes(),
            'NOTICE.txt':notice.encode(),'licenses/xz-java/COPYING':(ROOT/'resources/xz-java-1.10.COPYING').read_bytes()}
with zipfile.ZipFile(ROOT/'vendor/xz-1.10.jar') as xz:
    for name in xz.namelist():
        if not name.endswith('/') and any(k in name.upper() for k in ('LICENSE','COPYING','NOTICE')):
            components['licenses/xz-java/'+name]=xz.read(name)
expected={'helper.jar':'43ea7f5c4bc1e6f74395c11cffc3a7c8caf13bf58338bc5d7c6b85c37cc4f0dc',
          'bootstrap.dex.jar':'4df4e15ebdcd4622ed9c793aeec9b15237c216b142aa88b621e6ac9395217624',
          'ks.keystore':'a399c9779776fd78c5a435c3d311196cee87fadea22756b54a4fdf977924a551'}
for name,digest in expected.items(): assert hashlib.sha256(components[name]).hexdigest()==digest,name
package=BUILD/'followup-payload.zip'
with zipfile.ZipFile(package,'w',compression=zipfile.ZIP_DEFLATED) as z:
    for name,b in components.items():
        i=zipfile.ZipInfo(name,(2026,12,4,0,0,0));i.compress_type=zipfile.ZIP_DEFLATED;z.writestr(i,b)
data=package.read_bytes();sha=hashlib.sha256(data).hexdigest()
template=(ROOT/'src/IG_Piko_ThreadsFix.sh.in').read_text()
script=template.replace('@PAYLOAD_SHA@',sha).replace('@FIX_SHA@',hashlib.sha256(components['threads-fix.jar']).hexdigest())
delivery=BUILD/f'package-{VERSION}';delivery.mkdir(exist_ok=True)
loader=delivery/'run.sh';loader.write_text(script);(delivery/'payload.zip').write_bytes(data)
run('sh','-n',str(loader))
readme=f'''IG Threads follow-up candidate {VERSION}.
Extract both files together. The loader reads payload.zip as a binary file; it
does not read/decode its own script body. Run from Shizuku Runner with root.
IG data/preferences stay in place; the Threads fix itself remains device pending.
'''
out=ROOT/f'IG_Piko_ThreadsFix_v{VERSION}.zip'
with zipfile.ZipFile(out,'w',compression=zipfile.ZIP_DEFLATED) as z:
    for name,b in [('run.sh',script.encode()),('payload.zip',data),('README.txt',readme.encode())]:
        i=zipfile.ZipInfo(name,(2026,12,4,0,0,0));i.compress_type=zipfile.ZIP_DEFLATED;z.writestr(i,b)
bundle_sha=hashlib.sha256(out.read_bytes()).hexdigest()
command="""su -c '
set -e
umask 077
Z=/sdcard/Download/IG_Piko_ThreadsFix_v@VERSION@.zip
H=$(sha256sum "$Z"); echo "ZIP_SHA256=${H%% *}"
[ "${H%% *}" = """+bundle_sha+""" ] || { echo "ZIP 核對不符，已停止"; exit 1; }
D=/data/local/tmp/ig_threads_fix_@VERSION_DIR@
mkdir -p "$D"
chmod 700 "$D"
for B in /data/adb/ksu/bin/busybox /data/adb/magisk/busybox /data/adb/ap/bin/busybox /data/adb/modules/mountify/bin/busybox /system/bin/busybox; do
  if [ -x "$B" ]; then break; fi
done
[ -x "$B" ] || { echo "找不到既有 BusyBox"; exit 1; }
"$B" unzip -oq "$Z" -d "$D"
IG_THREADS_PAYLOAD="$D/payload.zip" sh "$D/run.sh"
'
"""
command=command.replace('@VERSION@',VERSION).replace('@VERSION_DIR@',VERSION.replace('.',''))
(ROOT/f'IG_Piko_ThreadsFix_v{VERSION}_RUN.txt').write_text(command)
print('PAYLOAD_SHA256',sha,'ORIGINAL_METHOD_FP',fp)
print('OUTPUT',out,'BYTES',out.stat().st_size,'SHA256',hashlib.sha256(out.read_bytes()).hexdigest())
print('LOADER_BYTES',loader.stat().st_size)
