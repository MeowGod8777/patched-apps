import app.morphe.patcher.apk.ApkSigner;
import com.android.tools.smali.dexlib2.Opcode;
import com.android.tools.smali.dexlib2.Opcodes;
import com.android.tools.smali.dexlib2.builder.*;
import com.android.tools.smali.dexlib2.builder.instruction.*;
import com.android.tools.smali.dexlib2.dexbacked.DexBackedDexFile;
import com.android.tools.smali.dexlib2.iface.*;
import com.android.tools.smali.dexlib2.iface.instruction.*;
import com.android.tools.smali.dexlib2.immutable.*;
import com.android.tools.smali.dexlib2.immutable.reference.ImmutableMethodReference;
import com.android.tools.smali.dexlib2.writer.pool.DexPool;
import com.reandroid.archive.*;
import com.reandroid.archive.writer.*;
import java.io.*;
import java.nio.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.security.*;
import java.util.*;
import java.util.zip.*;

/** Patch only the Piko signer helper in the known, already-patched IG artifact. */
public final class IGThreadsFix {
    static final String HISTORICAL_SHA = "65eab2f9d0d5367894fb3d2480e64c0b6743d15b3aa212d49328deefc3f36055";
    static final String KEY_SHA = "7762ee243d1157ef3d6de884690ff70a385fc251fe8f491eb6c71f6a8e392e2c";
    static final String ORIGINAL = "Lapp/morphe/extension/instagram/utils/InstagramSignature;";
    static final String ADDED = "Lapp/morphe/extension/instagram/utils/IGThreadsTrust;";
    static final String PACKAGE_INFO = "Landroid/content/pm/PackageInfo;";
    static final String LIST = "Ljava/util/List;";
    static byte[] resource(String name) throws IOException {
        try (InputStream in = IGThreadsFix.class.getResourceAsStream("/" + name)) {
            if (in == null) throw new IOException("Missing payload " + name);
            return in.readAllBytes();
        }
    }
    static DexBackedDexFile dex(byte[] data) { return new DexBackedDexFile(Opcodes.forApi(28), ByteBuffer.wrap(data)); }
    static Method method(ClassDef c) {
        List<Method> found = new ArrayList<>();
        for (Method m : c.getMethods()) if (m.getName().equals("originalSigners")
            && m.getParameterTypes().equals(List.of(PACKAGE_INFO)) && LIST.equals(m.getReturnType())) found.add(m);
        if (found.size() != 1) throw new IllegalStateException("Unexpected original signer method shape");
        return found.get(0);
    }
    static String fingerprint(Method m, int skip) throws Exception {
        if (m.getImplementation() == null) throw new IOException("Signer method has no body");
        StringBuilder s = new StringBuilder("registers=" + m.getImplementation().getRegisterCount() + "\n");
        int n = 0;
        for (Instruction i : m.getImplementation().getInstructions()) {
            if (n++ < skip) continue;
            s.append(i.getOpcode().name()).append('/').append(i.getCodeUnits());
            if (i instanceof RegisterRangeInstruction r) s.append(" r:").append(r.getStartRegister()).append(',').append(r.getRegisterCount());
            else if (i instanceof FiveRegisterInstruction r) s.append(" r:").append(r.getRegisterCount()).append(',').append(r.getRegisterC()).append(',').append(r.getRegisterD()).append(',').append(r.getRegisterE()).append(',').append(r.getRegisterF()).append(',').append(r.getRegisterG());
            else if (i instanceof ThreeRegisterInstruction r) s.append(" r:").append(r.getRegisterA()).append(',').append(r.getRegisterB()).append(',').append(r.getRegisterC());
            else if (i instanceof TwoRegisterInstruction r) s.append(" r:").append(r.getRegisterA()).append(',').append(r.getRegisterB());
            else if (i instanceof OneRegisterInstruction r) s.append(" r:").append(r.getRegisterA());
            if (i instanceof ReferenceInstruction r) s.append(" ref:").append(r.getReference());
            if (i instanceof OffsetInstruction r) s.append(" offset:").append(r.getCodeOffset());
            if (i instanceof WideLiteralInstruction r) s.append(" literal:").append(r.getWideLiteral());
            s.append('\n');
        }
        return IGOneKey.digest(s.toString().getBytes(StandardCharsets.UTF_8));
    }
    static boolean target(ClassDef c) { return ORIGINAL.equals(c.getType()); }
    static byte[] patchDex(byte[] input, byte[] extra, String expected, Path output) throws Exception {
        DexBackedDexFile before = dex(input), injected = dex(extra);
        List<ClassDef> classes = new ArrayList<>();
        int changed = 0;
        for (ClassDef c : before.getClasses()) {
            if (c.getType().equals(ADDED)) throw new IOException("Fix is already present");
            if (!target(c)) { classes.add(c); continue; }
            Method m = method(c);
            if (!fingerprint(m, 0).equals(expected)) throw new IOException("Original helper fingerprint differs; refusing a blind edit");
            MethodImplementation old = m.getImplementation();
            if ((m.getAccessFlags() & 8) == 0 || old.getRegisterCount() < 2) throw new IOException("Signer register/flags differ");
            MutableMethodImplementation body = new MutableMethodImplementation(old);
            Label original = body.newLabelForIndex(0);
            body.addInstruction(0, new BuilderInstruction3rc(Opcode.INVOKE_STATIC_RANGE,
                old.getRegisterCount() - 1, 1, new ImmutableMethodReference(ADDED, "signers", List.of(PACKAGE_INFO), LIST)));
            body.addInstruction(1, new BuilderInstruction11x(Opcode.MOVE_RESULT_OBJECT, 0));
            body.addInstruction(2, new BuilderInstruction21t(Opcode.IF_EQZ, 0, original));
            body.addInstruction(3, new BuilderInstruction11x(Opcode.RETURN_OBJECT, 0));
            Method replacement = new ImmutableMethod(m.getDefiningClass(), m.getName(), m.getParameters(),
                m.getReturnType(), m.getAccessFlags(), m.getAnnotations(), m.getHiddenApiRestrictions(), body);
            List<Method> methods = new ArrayList<>();
            for (Method each : c.getMethods()) methods.add(each.equals(m) ? replacement : each);
            classes.add(new ImmutableClassDef(c.getType(), c.getAccessFlags(), c.getSuperclass(), c.getInterfaces(),
                c.getSourceFile(), c.getAnnotations(), c.getFields(), methods));
            changed++;
        }
        if (changed != 1) throw new IOException("Expected exactly one original helper class");
        Set<String> existing = new HashSet<>(); for (ClassDef c : classes) existing.add(c.getType());
        if (injected.getClasses().size() != 1 || !injected.getClasses().iterator().next().getType().equals(ADDED))
            throw new IOException("Unexpected injected class set");
        for (ClassDef c : injected.getClasses()) {
            if (!existing.add(c.getType())) throw new IOException("Duplicate injected class");
            classes.add(c);
        }
        DexPool.writeTo(output.toString(), new ImmutableDexFile(before.getOpcodes(), classes));
        byte[] result = Files.readAllBytes(output);
        verifyPatchedDex(input, result, expected);
        return result;
    }
    static void verifyPatchedDex(byte[] original, byte[] result, String expected) throws Exception {
        DexBackedDexFile old = dex(original), now = dex(result);
        if (now.getClasses().size() != old.getClasses().size() + 1) throw new IOException("Unexpected DEX class count");
        ClassDef c = now.getClasses().stream().filter(IGThreadsFix::target).findFirst().orElseThrow();
        Method m = method(c);
        List<? extends Instruction> code = toList(m.getImplementation().getInstructions());
        if (code.size() < 5 || code.get(0).getOpcode() != Opcode.INVOKE_STATIC_RANGE
            || !((ReferenceInstruction)code.get(0)).getReference().toString().equals(ADDED + "->signers(" + PACKAGE_INFO + ")" + LIST)
            || code.get(1).getOpcode() != Opcode.MOVE_RESULT_OBJECT || code.get(2).getOpcode() != Opcode.IF_EQZ
            || ((OffsetInstruction)code.get(2)).getCodeOffset() != 3 || code.get(3).getOpcode() != Opcode.RETURN_OBJECT)
            throw new IOException("Injected fallback control flow differs");
        if (!fingerprint(m, 4).equals(expected)) throw new IOException("Original helper body was not retained exactly");
        Map<String, ClassDef> after = new HashMap<>(); for (ClassDef x : now.getClasses()) after.put(x.getType(), x);
        for (ClassDef x : old.getClasses()) {
            ClassDef y = after.get(x.getType());
            if (y == null) throw new IOException("Class removed");
            List<Method> a = toList(x.getMethods()), b = toList(y.getMethods());
            if (a.size() != b.size()) throw new IOException("Existing methods removed or added");
            for (int i = 0; i < a.size(); i++) {
                Method am = a.get(i), bm = b.get(i);
                if (!am.toString().equals(bm.toString())) throw new IOException("Method identity changed");
                if (target(x) && am.getName().equals("originalSigners")) continue;
                if (am.getImplementation() != null && !fingerprint(am,0).equals(fingerprint(bm,0)))
                    throw new IOException("Unrelated method changed: " + am);
            }
        }
        System.out.println("SINGLE_HELPER_DEX_VERIFIED original_body=preserved classes_added=1");
    }
    static <T> List<T> toList(Iterable<? extends T> items) { List<T> r = new ArrayList<>(); for(T t : items)r.add(t); return r; }
    static boolean signatureEntry(String n) { return n.matches("(?i)META-INF/(MANIFEST\\.MF|[^/]+\\.(SF|RSA|DSA|EC))"); }
    static void archive(Path input, Path output, String name, byte[] changed) throws Exception {
        try (ArchiveFile source = new ArchiveFile(input.toFile())) {
            Map<String,InputSource> entries = source.mapEntrySource();
            InputSource old = entries.get(name);
            if (old == null) throw new IOException("Changed DEX entry missing");
            entries.entrySet().removeIf(e -> signatureEntry(e.getKey()));
            ByteInputSource replacement = new ByteInputSource(changed,name); replacement.copyAttributes(old);
            entries.put(name,replacement);
            try (ApkFileWriter writer = new ApkFileWriter(output.toFile(),entries.values().toArray(InputSource[]::new))) {
                // Preserve the host's original-signature metadata/unknown signing-block IDs;
                // the unchanged Morphe signer refreshes the real signature after the DEX edit.
                writer.setApkSignatureBlock(source.getApkSignatureBlock());
                ZipAligner align = ZipAligner.apkAligner();
                align.setFileAlignment(ZipAligner.PREDICATE_NATIVE_LIBS,16384);
                writer.setZipAligner(align); writer.write();
            }
        }
        verifyArchive(input,output,name,changed);
    }
    static Map<String,ArchiveEntry> entries(Archive a) throws Exception {
        Map<String,ArchiveEntry> out = new LinkedHashMap<>();
        Iterator<ArchiveEntry> all = a.iterator();
        while (all.hasNext()) {
            ArchiveEntry e = all.next();
            if (out.put(e.getName(),e) != null) throw new IOException("Duplicate ZIP entry");
        }
        return out;
    }
    static String hashStream(InputStream in) throws Exception {
        try(in){MessageDigest d=MessageDigest.getInstance("SHA-256");byte[] b=new byte[65536];int n;while((n=in.read(b))!=-1)d.update(b,0,n);return HexFormat.of().formatHex(d.digest());}
    }
    static void requireSnapshot(Path input, Path installed, String expected) throws Exception {
        if (!expected.matches("[0-9a-f]{64}") || !expected.equals(IGOneKey.sha(input))
            || !expected.equals(IGOneKey.sha(installed)))
            throw new IOException("Installed IG differs from this run's snapshot; refusing to overwrite it");
    }
    static void verifyBeforeApk(Path input, String expected) throws Exception {
        requireSnapshot(input,input,expected);
        if(!IGOneKey.matches(IGOneKey.metadata(input)) || !Set.of(KEY_SHA).equals(IGOneKey.signers(input)))
            throw new IOException("Backup package/version/build/signature differs");
        String expectedMethod=new String(resource("original-signers.fp"),StandardCharsets.UTF_8).trim();
        int found=0;
        try(ZipFile z=new ZipFile(input.toFile())){
            for(ZipEntry e:Collections.list(z.entries())) if(e.getName().matches("classes([0-9]+)?\\.dex")){
                for(ClassDef c:dex(z.getInputStream(e).readAllBytes()).getClasses()){
                    if(c.getType().equals(ADDED))throw new IOException("Backup contains the follow-up fix, not the original baseline");
                    if(target(c)){
                        if(!fingerprint(method(c),0).equals(expectedMethod))throw new IOException("Backup Piko helper fingerprint differs");
                        found++;
                    }
                }
            }
        }
        if(found!=1)throw new IOException("Backup does not have the expected Piko helper");
        System.out.println("ROLLBACK_APK_VERIFIED "+expected);
    }
    static void verifyArchive(Path input,Path output,String changedName,byte[] changed) throws Exception {
        try(ArchiveFile a=new ArchiveFile(input.toFile()); ArchiveFile b=new ArchiveFile(output.toFile());
            ZipFile z=new ZipFile(output.toFile())) {
            Map<String,ArchiveEntry> before=entries(a), after=entries(b);
            before.keySet().removeIf(IGThreadsFix::signatureEntry); after.keySet().removeIf(IGThreadsFix::signatureEntry);
            if(!before.keySet().equals(after.keySet()))throw new IOException("Unexpected ZIP entry change");
            int unchanged=0, aligned=0;
            for(String name:before.keySet()){
                ArchiveEntry left=before.get(name),right=after.get(name);
                if(name.equals(changedName)){
                    if(!hashStream(z.getInputStream(z.getEntry(name))).equals(IGOneKey.digest(changed)))throw new IOException("Changed DEX ZIP hash differs");
                }else{
                    if(left.getMethod()!=right.getMethod()||left.getSize()!=right.getSize()
                        || !hashStream(a.openRawInputStream(left)).equals(hashStream(b.openRawInputStream(right))))
                        throw new IOException("Unchanged archive entry differs: "+name);
                    unchanged++;
                }
                if(right.getMethod()==0){
                    // ArchiveEntry reports the data offset, not the local-header offset.
                    long start=right.getFileOffset();
                    int alignment=name.startsWith("lib/")&&name.endsWith(".so")?16384:4;
                    if(start%alignment!=0)throw new IOException("Stored entry alignment differs: "+name+" @"+start);
                    aligned++;
                }
            }
            System.out.println("ARCHIVE_VERIFIED unchanged_raw_entries="+unchanged+" stored_aligned="+aligned);
        }
    }
    public static void main(String[] a) throws Exception {
        System.setProperty("java.vendor","The Android Project");
        if(a.length==2&&a[0].equals("fingerprint")){
            try(ZipFile z=new ZipFile(a[1])){
                byte[] bytes=z.getInputStream(z.getEntry("extensions/instagram.mpe")).readAllBytes();
                ClassDef c=dex(bytes).getClasses().stream().filter(IGThreadsFix::target).findFirst().orElseThrow();
                System.out.println(fingerprint(method(c),0));
            }return;
        }
        if(a.length==3&&a[0].equals("rollback-check")){verifyBeforeApk(Path.of(a[1]),a[2]);return;}
        if(a.length!=7||!a[0].equals("apply"))throw new IllegalArgumentException("apply input installed threads work keystore snapshot-sha256");
        Path input=Path.of(a[1]), installed=Path.of(a[2]), threads=Path.of(a[3]), work=Path.of(a[4]), key=Path.of(a[5]);
        String snapshotSha=a[6];
        requireSnapshot(input,installed,snapshotSha);
        System.out.println("INSTALLED_SNAPSHOT_VERIFIED "+snapshotSha+" historical_hash_match="+HISTORICAL_SHA.equals(snapshotSha));
        if(!IGOneKey.matches(IGOneKey.metadata(input))||!IGOneKey.matches(IGOneKey.metadata(installed)))throw new IOException("IG metadata differs");
        Map<String,Object> peerMetadata=IGOneKey.metadata(threads);
        if(!"com.instagram.barcelona".equals(peerMetadata.get("package")))throw new IOException("Threads package differs");
        Set<String> expected=Set.of(KEY_SHA);
        Set<String> peerSigners=IGOneKey.signers(threads);
        System.out.println("THREADS_PEER "+peerMetadata+" signer_sha256="+peerSigners);
        if(!expected.equals(IGOneKey.signers(input))||!expected.equals(IGOneKey.signers(installed))||!expected.equals(peerSigners))throw new IOException("IG and Threads must both carry the existing repository build key");
        ApkSigner.PrivateKeyCertificatePair pair=IGOneKey.key(key);
        if(!KEY_SHA.equals(IGOneKey.digest(pair.getCertificate().getEncoded())))throw new IOException("Signing key differs");
        Files.createDirectories(work);
        byte[] payload=resource("threads-trust.dex");
        String expectedMethod=new String(resource("original-signers.fp"),StandardCharsets.UTF_8).trim();
        String changedName=null; byte[] originalDex=null;
        try(ZipFile z=new ZipFile(input.toFile())){
            int n=0;
            for(ZipEntry e:Collections.list(z.entries()))if(e.getName().matches("classes([0-9]+)?\\.dex")){
                byte[] data=z.getInputStream(e).readAllBytes();n++;
                if(n%8==0)System.out.println("DEX_SCAN "+n);
                if(dex(data).getClasses().stream().anyMatch(IGThreadsFix::target)){
                    if(changedName!=null)throw new IOException("Duplicate original helper");
                    changedName=e.getName();originalDex=data;
                }
            }
        }
        if(changedName==null)throw new IOException("Expected Piko helper absent");
        System.out.println("TARGET "+changedName+"; patch only signer helper");
        byte[] patched=patchDex(originalDex,payload,expectedMethod,work.resolve("patched.dex"));
        Path unsigned=work.resolve("unsigned.apk"),signed=work.resolve("Instagram_456_Piko_ThreadsFix_v0.1.apk");
        archive(input,unsigned,changedName,patched);
        requireSnapshot(input,installed,snapshotSha);
        ApkSigner.INSTANCE.newApkSigner("andrewliang",pair).signApk(unsigned.toFile(),signed.toFile(),28);
        if(!IGOneKey.matches(IGOneKey.metadata(signed))||!expected.equals(IGOneKey.signers(signed)))throw new IOException("Signed APK verification failed");
        verifyArchive(input,signed,changedName,patched);
        Files.writeString(work.resolve("output.sha256"),IGOneKey.sha(signed)+"\n");
        System.out.println("THREADS_FIX_APK_VERIFIED "+IGOneKey.sha(signed));
    }
}
