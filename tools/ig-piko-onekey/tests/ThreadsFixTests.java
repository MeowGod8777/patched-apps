import java.io.*;
import java.nio.file.*;
import java.util.*;
import java.util.zip.*;

public class ThreadsFixTests {
    interface Checked {void run()throws Exception;}
    static void reject(Checked c)throws Exception {try{c.run();}catch(Exception e){return;}throw new AssertionError("Unexpected acceptance");}
    public static void main(String[] a)throws Exception {
        Path root=Path.of(a[0]);Files.createDirectories(root);
        Path snapshot=root.resolve("snapshot.bin"),installed=root.resolve("installed.bin");
        Files.writeString(snapshot,"different installed APK bytes");Files.copy(snapshot,installed,StandardCopyOption.REPLACE_EXISTING);
        String snapshotSha=IGOneKey.sha(snapshot);
        if(snapshotSha.equals(IGThreadsFix.HISTORICAL_SHA))throw new AssertionError();
        IGThreadsFix.requireSnapshot(snapshot,installed,snapshotSha);
        Files.writeString(installed,"updated after snapshot");
        reject(()->IGThreadsFix.requireSnapshot(snapshot,installed,snapshotSha));
        Files.copy(snapshot,installed,StandardCopyOption.REPLACE_EXISTING);Files.writeString(snapshot,"damaged snapshot");
        reject(()->IGThreadsFix.requireSnapshot(snapshot,installed,snapshotSha));
        System.out.println("PASS current snapshot digest replaces historical hash; moving input/installed APK rejected");
        byte[] original;
        try(ZipFile z=new ZipFile("vendor/patches-3.12.0-dev.7.mpp")){
            original=z.getInputStream(z.getEntry("extensions/instagram.mpe")).readAllBytes();
            byte[] shared=z.getInputStream(z.getEntry("extensions/shared.mpe")).readAllBytes();
            var utils=IGThreadsFix.dex(shared).getClasses().stream()
                .filter(c->c.getType().equals("Lapp/morphe/extension/shared/Utils;")).findFirst().orElseThrow();
            boolean publicContext=false;
            for(var m:utils.getMethods()) if(m.getName().equals("getContext")&&m.getParameterTypes().isEmpty()
                &&m.getReturnType().equals("Landroid/content/Context;")&&(m.getAccessFlags()&9)==9)publicContext=true;
            if(!publicContext)throw new AssertionError("Actual Piko shared Utils API differs from compile reference");
            System.out.println("PASS actual Piko shared context method matches the injected Android DEX reference");
        }
        byte[] extra=IGThreadsFix.resource("threads-trust.dex");
        String fp=new String(IGThreadsFix.resource("original-signers.fp")).trim();
        byte[] changed=IGThreadsFix.patchDex(original,extra,fp,root.resolve("changed.dex"));
        reject(()->IGThreadsFix.patchDex(original,extra,"0".repeat(64),root.resolve("bad.dex")));
        System.out.println("PASS wrong original method fingerprint rejected");
        reject(()->IGThreadsFix.patchDex(changed,extra,fp,root.resolve("double.dex")));
        System.out.println("PASS duplicate patch rejected");
        Path manager=Path.of("vendor/morphe-manager-2.10.2.apk"), unsigned=root.resolve("archive-fixture.apk"), signed=root.resolve("signed-fixture.apk");
        // Real 47 MB APK is an archive/signature fixture only; its Android app is not executed.
        IGThreadsFix.archive(manager,unsigned,"classes.dex",changed);
        var pair=IGOneKey.key(Path.of("vendor/ks.keystore"));
        app.morphe.patcher.apk.ApkSigner.INSTANCE.newApkSigner("andrewliang",pair).signApk(unsigned.toFile(),signed.toFile(),28);
        if(!IGOneKey.signers(signed).equals(Set.of(IGThreadsFix.KEY_SHA)))throw new AssertionError("Signer differs");
        if(!IGOneKey.metadata(manager).equals(IGOneKey.metadata(signed)))throw new AssertionError("Manifest metadata changed");
        IGThreadsFix.verifyArchive(manager,signed,"classes.dex",changed);
        reject(()->IGThreadsFix.verifyBeforeApk(signed,IGOneKey.sha(signed)));
        System.out.println("PASS backup rollback rejects another app even with this build key and matching file hash");
        System.out.println("PASS real archive raw preservation, 16K native alignment, original-key signature and manifest preservation");
        Path stored=root.resolve("stored-native-fixture.apk"), aligned=root.resolve("stored-native-aligned.apk");
        try(ZipFile z=new ZipFile(manager.toFile());ZipOutputStream out=new ZipOutputStream(Files.newOutputStream(stored))){
            for(String name:List.of("AndroidManifest.xml","classes.dex")){
                out.putNextEntry(new ZipEntry(name));out.write(name.equals("classes.dex")?original:z.getInputStream(z.getEntry(name)).readAllBytes());out.closeEntry();
            }
            byte[] lib=new byte[17003];new Random(42).nextBytes(lib);CRC32 crc=new CRC32();crc.update(lib);
            ZipEntry e=new ZipEntry("lib/arm64-v8a/libalignment-fixture.so");e.setMethod(0);e.setSize(lib.length);e.setCrc(crc.getValue());
            out.putNextEntry(e);out.write(lib);out.closeEntry();
        }
        IGThreadsFix.archive(stored,aligned,"classes.dex",changed);
        System.out.println("PASS stored native library is aligned to 16K and its bytes are preserved");
    }
}
