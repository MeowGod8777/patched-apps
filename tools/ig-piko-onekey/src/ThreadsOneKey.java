import app.morphe.patcher.apk.ApkSigner;
import app.morphe.patcher.patch.*;
import app.morphe.manager.patcher.patch.PatchKeysKt;
import com.reandroid.json.JSONObject;
import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.util.stream.*;
import java.util.zip.*;

/** Stock/bundle/event verification and signing for the unmodified Manager 2.10.2 host. */
public final class ThreadsOneKey {
    static final String PKG="com.instagram.barcelona", VERSION="455.0.0.55.72";
    static final String KEY="7762ee243d1157ef3d6de884690ff70a385fc251fe8f491eb6c71f6a8e392e2c";
    // Original and API 33+ v3.1 rotated Meta signers, pinned in HushThreads v0.0.18 FamilySignatureTrust.
    static final Set<String> META=Set.of("5367570bad488d8da6a0fab78d9766a1a4c23c3c70fac0ad2e91c8f0bd58b432",
        "8f38da6b4dc34b1900353bde4630043198cbe3ef7214151f86679cd000c90500");
    static final String BUNDLE="d2ea9f291e71aaebaeb5ab0d91ff054185eabd14077c74c206afd67554c83005";
    static final String STOCK="5b1fb7805763762b33057d1f7813a2d435e637ad064a7267edf24c6041010cf9";
    static final Set<Integer> BUILDS=Set.of(512508344,512508348,512508358,512508359,
        512508360,512508368,512508369,512508370,512508371);
    static final Set<String> EXCLUDED=Set.of("Change app name","Change package name","Change version code",
        "Remove share targets","Trust user-added certificates");
    static final List<String> PATCHES=List.of("Block background-return feed refresh","Disable analytics",
        "Disable screenshot detection","Disable swipe to Search","Disable video autoplay","Filter comments",
        "Full size profile pictures","Hide ads","Hide ghost post bubbles","Hide suggested users",
        "Hide the Instagram button","HushThreads settings","Max image quality","Open links in browser",
        "Pure black dark mode","Remove the advertising ID","Restore screens on re-signed builds",
        "Sanitize sharing links","Save photos and videos","Show exact post times","Spoof SIM region");

    public static void main(String[] a) throws Exception {
        System.setProperty("java.vendor","The Android Project");
        switch(a[0]) {
            case "bundle": bundle(Path.of(a[1])); break;
            case "stock": System.out.println("STOCK_VERIFIED "+validateStock(Path.of(a[1]),Path.of(a[2]))); break;
            case "events": events(Path.of(a[1])); break;
            case "release-sign": releaseSign(Path.of(a[1]),Path.of(a[2]),Path.of(a[3]),Path.of(a[4]),Path.of(a[5])); break;
            default: throw new IOException("Unknown command");
        }
    }
    static void bundle(Path mpp) throws Exception {
        if(!IGOneKey.sha(mpp).equals(BUNDLE))throw new SecurityException("Unexpected HushThreads bundle");
        var loaded=new PatchLoader.Jar(Set.of(mpp.toFile()));
        var available=PatchKeysKt.keyedFor(loaded,PKG,FormFactor.MOBILE);
        if(available.size()!=26)throw new IOException("Unexpected bundle patch count");
        Set<String> selected=available.entrySet().stream().filter(e->e.getValue().getDefault())
            .map(Map.Entry::getKey).collect(Collectors.toSet());
        if(!selected.equals(new HashSet<>(PATCHES)))throw new IOException("Default patch selection changed");
        if(!available.keySet().containsAll(EXCLUDED))throw new IOException("Excluded patch names changed");
        Set<Patch> closure=new HashSet<>();
        for(String name:PATCHES)IGOneKey.dependencies(available.get(name),closure);
        for(Patch p:closure)if(p.getName()!=null&&EXCLUDED.contains(p.getName()))throw new IOException("Unwanted patch in dependency closure: "+p.getName());
        for(String name:PATCHES)if(available.get(name).getCompatibility().stream()
            .noneMatch(c->PKG.equals(c.getPackageName())&&c.supports(VERSION)))
            throw new IOException("Patch does not support Threads 455: "+name);
        System.out.println("HUSH_BUNDLE_VERIFIED selected="+PATCHES.size()+" dependencies="+closure.size()+" rename=false");
    }
    static boolean target(Map<String,Object> m) {
        return PKG.equals(m.get("package"))&&VERSION.equals(m.get("version"))&&BUILDS.contains(m.get("build"))
            &&m.get("split")==null&&Integer.valueOf(28).equals(m.get("minSdk"));
    }
    static void requireMeta(Path file) throws Exception {
        Set<String> signers=IGOneKey.signers(file);
        if(signers.size()!=1||!META.containsAll(signers))throw new SecurityException("Not signed by a pinned original Threads Meta certificate");
    }
    static boolean hasArm64(Path apk) throws IOException {
        try(ZipFile z=new ZipFile(apk.toFile())){
            return z.stream().anyMatch(e->e.getName().startsWith("lib/arm64-v8a/")&&e.getName().endsWith(".so"));
        }
    }
    static Map<String,Object> validateStock(Path source,Path work) throws Exception {
        try(ZipFile zip=new ZipFile(source.toFile())) {
            if(zip.getEntry("AndroidManifest.xml")!=null) {
                var m=IGOneKey.metadata(source);if(!target(m)||!hasArm64(source))throw new IOException("Not a supported arm64 Threads 455 APK");
                requireMeta(source);return m;
            }
            var apks=Collections.list(zip.entries()).stream().filter(e->!e.isDirectory()&&e.getName().endsWith(".apk")).toList();
            if(apks.isEmpty()||apks.size()>256)throw new IOException("Invalid split bundle");
            Map<String,Object> base=null;boolean arm64=false;Set<String> splitNames=new HashSet<>();
            Path probe=work.resolve("stock-probe.apk");
            try {
                for(ZipEntry e:apks) {
                    if(e.getSize()<0||e.getSize()>1024L*1024*1024)throw new IOException("Invalid split size");
                    try(InputStream in=zip.getInputStream(e)){Files.copy(in,probe,StandardCopyOption.REPLACE_EXISTING);}
                    var m=IGOneKey.metadata(probe);requireMeta(probe);
                    if(!PKG.equals(m.get("package"))||(m.get("version")!=null&&!VERSION.equals(m.get("version")))||!BUILDS.contains(m.get("build")))
                        throw new SecurityException("Split package/version differs");
                    if(m.get("split")==null) {if(base!=null||!target(m))throw new IOException("Invalid/duplicate base APK");base=m;}
                    else if(!splitNames.add(String.valueOf(m.get("split"))))throw new IOException("Duplicate split APK");
                    arm64|=hasArm64(probe);
                    if(base!=null&&!base.get("build").equals(m.get("build")))throw new IOException("Mixed versionCode splits");
                }
            } finally {Files.deleteIfExists(probe);}
            if(base==null||!arm64)throw new IOException("Bundle lacks a supported base or arm64 native libraries");
            // Also check every split's build against the base when the base was not the first entry.
            for(ZipEntry e:apks)try(InputStream in=zip.getInputStream(e)) {
                Files.copy(in,probe,StandardCopyOption.REPLACE_EXISTING);
                if(!base.get("build").equals(IGOneKey.metadata(probe).get("build")))throw new IOException("Mixed split builds");
            } finally {Files.deleteIfExists(probe);}
            return base;
        }
    }
    static void events(Path file) throws Exception {
        Set<String> done=new HashSet<>();boolean finished=false;int count=-1;
        for(String line:Files.readAllLines(file)) {
            JSONObject o=new JSONObject(line);String t=o.optString("type");
            if(t.equals("patch")) {String n=o.getString("name");if(!done.add(n))throw new IOException("Duplicate patch completion");}
            if(t.equals("patch_failed"))throw new IOException("Patch failed: "+o.optString("name"));
            if(t.equals("patches_done"))count=o.getInt("count");
            if(t.equals("finished")) {Object f=o.opt("failure");if(finished||!o.has("failure")||(f!=null&&!f.equals(JSONObject.NULL)))throw new IOException("Patcher failure");finished=true;}
        }
        if(!finished||count!=PATCHES.size()||!done.equals(new HashSet<>(PATCHES)))throw new IOException("Incomplete patch event receipt");
        System.out.println("ALL_HUSH_PATCHES_VERIFIED "+done.size());
    }
    static void releaseSign(Path work,Path stock,Path mpp,Path keyfile,Path output) throws Exception {
        if(!IGOneKey.sha(stock).equals(STOCK))throw new SecurityException("Stock bundle differs from the verified build input");
        var input=validateStock(stock,work);bundle(mpp);events(work.resolve("events.jsonl"));
        Path unsigned=work.resolve("unsigned.apk");
        if(!input.equals(IGOneKey.metadata(unsigned))||!hasArm64(unsigned))
            throw new IOException("Patched output package/version/build/ABI differs");
        var key=IGOneKey.key(keyfile);
        if(!IGOneKey.digest(key.getCertificate().getEncoded()).equals(KEY))throw new SecurityException("Build key differs");
        ApkSigner.INSTANCE.newApkSigner(IGOneKey.ALIAS,key).signApk(unsigned.toFile(),output.toFile(),28);
        if(!input.equals(IGOneKey.metadata(output))||!IGOneKey.signers(output).equals(Set.of(KEY))||!hasArm64(output))
            throw new SecurityException("Signed output verification failed");
        Files.writeString(work.resolve("output.sha256"),IGOneKey.sha(output));
        System.out.println("THREADS_SIGNED_APK_VERIFIED "+IGOneKey.sha(output));
        System.out.println("OUTPUT_METADATA "+IGOneKey.metadata(output));
        System.out.println("OUTPUT_SIGNER "+IGOneKey.signers(output));
    }
}
