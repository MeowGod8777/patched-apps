import app.morphe.patcher.apk.ApkSigner;
import app.morphe.patcher.patch.Patch;
import app.morphe.patcher.patch.PatchLoader;
import app.morphe.manager.patcher.patch.PatchKeysKt;
import app.morphe.patcher.patch.FormFactor;
import com.android.apksig.ApkVerifier;
import com.reandroid.arsc.chunk.xml.AndroidManifestBlock;
import com.reandroid.json.JSONObject;
import java.io.*;
import java.nio.charset.StandardCharsets;
import java.nio.file.*;
import java.security.*;
import java.security.cert.X509Certificate;
import java.util.*;
import java.util.stream.*;
import java.util.zip.*;
import javax.xml.XMLConstants;
import javax.xml.parsers.*;
import javax.xml.transform.*;
import javax.xml.transform.dom.DOMSource;
import javax.xml.transform.stream.StreamResult;
import org.w3c.dom.*;

/** Headless adapter for the unmodified Morphe Manager 2.10.2 patcher host. */
public final class IGOneKey {
    static final String PKG = "com.instagram.android";
    static final String VERSION = "456.0.0.53.78";
    static final int BUILD = 386214534;
    static final String ALIAS = "andrewliang", PASSWORD = "123456789";
    static final String FLAG = "126024::12";
    static final List<String> PATCHES = List.of(
        "Disable ads", "Copy comment", "Improve image viewing", "Hide suggested content",
        "Limit feed to following profiles", "Disable screenshot detection", "View DMs anonymously",
        "View stories anonymously", "View live anonymously", "Save deleted messages",
        "Make ephemeral media permanent", "Add settings", "Unlock developer options", "Recommended flags"
    );
    static final Set<String> META = new HashSet<>();
    static {
        // Both certificates are copied from Piko's v3.12.0-dev.7 InstagramSignature source.
        try (InputStream in = IGOneKey.class.getResourceAsStream("/meta-signers.txt")) {
            if (in != null) for (String line : new String(in.readAllBytes(), StandardCharsets.UTF_8).split("\\R"))
                if (!line.isBlank()) META.add(line.trim());
        } catch (IOException e) { throw new ExceptionInInitializerError(e); }
    }

    public static void main(String[] a) throws Exception {
        System.setProperty("java.vendor", "The Android Project");
        if (a.length == 0) throw new IllegalArgumentException("Missing command");
        switch (a[0]) {
            case "prepare": prepare(Path.of(a[1]), Path.of(a[2]), Path.of(a[3])); break;
            case "events": checkEvents(Path.of(a[1])); break;
            case "sign": sign(Path.of(a[1]), Path.of(a[2]), Path.of(a[3])); break;
            case "flags": flags(Path.of(a[1]), Path.of(a[2])); break;
            case "inspect": System.out.println(metadata(Path.of(a[1]))); break;
            case "bundle": checkBundle(Path.of(a[1])); break;
            case "selftest": selftest(Path.of(a[1]), Path.of(a[2]), Path.of(a[3])); break;
            case "catalog": try (InputStream in = IGOneKey.class.getResourceAsStream("/recommended-flags.json")) {
                if (in == null) throw new IOException("Missing flags catalog");
                Files.copy(in, Path.of(a[1]), StandardCopyOption.REPLACE_EXISTING);
            } break;
            default: throw new IllegalArgumentException("Unknown command: " + a[0]);
        }
    }

    static Map<String,Object> metadata(Path file) throws Exception {
        try (ZipFile z = new ZipFile(file.toFile())) {
            ZipEntry entry = z.getEntry("AndroidManifest.xml");
            if (entry == null) throw new IOException("Not a standalone APK: " + file.getFileName());
            try (InputStream in = z.getInputStream(entry)) {
                AndroidManifestBlock m = AndroidManifestBlock.load(in);
                return map("package", m.getPackageName(), "version", m.getVersionName(),
                    "build", m.getVersionCode(), "minSdk", m.getMinSdkVersion(), "split", m.getSplit());
            }
        }
    }

    static Set<String> signers(Path apk) throws Exception {
        ApkVerifier.Result r = new ApkVerifier.Builder(apk.toFile())
            .setMinCheckedPlatformVersion(28).setMaxCheckedPlatformVersion(37).build().verify();
        if (!r.isVerified() || r.getSignerCertificates().isEmpty())
            throw new SecurityException("APK signature verification failed: " + apk.getFileName());
        Set<String> out = new TreeSet<>();
        for (X509Certificate c : r.getSignerCertificates()) out.add(digest(c.getEncoded()));
        return out;
    }

    static ApkSigner.PrivateKeyCertificatePair key(Path file) throws Exception {
        // The shrunk host does not ship BKS's provider mappings. This is the exact same
        // public repository build key, converted at build time to a standard PKCS12.
        if (!sha(file).equals("a399c9779776fd78c5a435c3d311196cee87fadea22756b54a4fdf977924a551"))
            throw new SecurityException("Unexpected repository keystore");
        try (InputStream in = IGOneKey.class.getResourceAsStream("/compat-signing.p12")) {
            if (in == null) throw new IOException("Missing signing compatibility key");
            KeyStore store = KeyStore.getInstance("PKCS12");
            store.load(in, PASSWORD.toCharArray());
            return new ApkSigner.PrivateKeyCertificatePair((PrivateKey)store.getKey(ALIAS, PASSWORD.toCharArray()),
                (X509Certificate)store.getCertificate(ALIAS));
        }
    }

    static boolean matches(Map<String,Object> m) {
        return PKG.equals(m.get("package")) && VERSION.equals(m.get("version"))
            && Integer.valueOf(BUILD).equals(m.get("build")) && m.get("split") == null;
    }

    static Path findOriginal(Path downloads, Path work) throws Exception {
        List<Path> candidates;
        try (Stream<Path> s = Files.walk(downloads, 2)) {
            candidates = s.filter(Files::isRegularFile)
                .filter(p -> p.getFileName().toString().toLowerCase(Locale.ROOT).matches(".*\\.(apk|apkm|xapk|apks)$"))
                .filter(p -> !p.toString().contains("/IG_Piko_OneKey/") && !p.startsWith(work))
                .sorted(Comparator.comparingLong(IGOneKey::mtime).reversed()).collect(Collectors.toList());
        }
        if (candidates.size() > 1000) throw new IOException("Too many APK files; specify a smaller downloads directory");
        for (Path p : candidates) {
            try (ZipFile z = new ZipFile(p.toFile())) {
                if (z.getEntry("AndroidManifest.xml") != null) {
                    Map<String,Object> m = metadata(p);
                    if (!matches(m)) continue;
                    requireMeta(p);
                    return p;
                }
                List<? extends ZipEntry> apks = Collections.list(z.entries()).stream()
                    .filter(e -> !e.isDirectory() && e.getName().endsWith(".apk"))
                    .sorted(Comparator.comparingInt(e -> baseRank(e.getName()))).collect(Collectors.toList());
                if (apks.isEmpty() || apks.size() > 256) continue;
                Path probe = work.resolve("probe.apk");
                boolean found = false;
                for (ZipEntry e : apks) {
                    try (InputStream in = z.getInputStream(e)) {
                        Files.copy(in, probe, StandardCopyOption.REPLACE_EXISTING);
                    }
                    if (matches(metadata(probe))) { found = true; break; }
                }
                if (!found) { Files.deleteIfExists(probe); continue; }
                // Verify every split, not only base.apk; input paths are never extracted verbatim.
                for (ZipEntry e : apks) {
                    if (e.getSize() < 0 || e.getSize() > 1024L * 1024 * 1024)
                        throw new IOException("Invalid APK split size");
                    try (InputStream in = z.getInputStream(e)) {
                        Files.copy(in, probe, StandardCopyOption.REPLACE_EXISTING);
                    }
                    requireMeta(probe);
                }
                Files.deleteIfExists(probe);
                return p;
            } catch (Exception e) {
                String name = p.getFileName().toString();
                if (name.toLowerCase(Locale.ROOT).contains("instagram") || name.contains("456"))
                    System.out.println("SKIP " + name + ": " + e.getMessage());
            }
        }
        throw new IOException("找不到原版 IG " + VERSION + " / arm64 / build " + BUILD
            + "。請確認下載的是 APK/APKM/XAPK 本體，不是網頁或已修補 APK。");
    }

    static void requireMeta(Path p) throws Exception {
        if (META.size() != 2) throw new SecurityException("Missing pinned Meta certificates");
        Set<String> hashes = signers(p);
        if (!META.containsAll(hashes)) throw new SecurityException("Not signed with Instagram's original certificates");
    }

    static void prepare(Path work, Path downloads, Path installed) throws Exception {
        ApkSigner.PrivateKeyCertificatePair pair = key(work.resolve("ks.keystore"));
        String cert = digest(pair.getCertificate().getEncoded());
        if (!signers(installed).equals(Set.of(cert)))
            throw new SecurityException("目前 IG 簽章與下載的舊簽章不同；停止，未移除或更新 IG。");
        Map<String,Object> before = metadata(installed);
        if (!PKG.equals(before.get("package"))) throw new SecurityException("Installed package mismatch");
        if (((Number) before.get("build")).longValue() > BUILD)
            throw new IOException("Installed IG versionCode is newer; this script never forces a downgrade");
        System.out.println("CURRENT " + before);

        Path original = findOriginal(downloads, work);
        Path input = work.resolve("input." + original.getFileName().toString().replaceAll("^.*\\.", ""));
        Files.copy(original, input, StandardCopyOption.REPLACE_EXISTING);
        checkBundle(work.resolve("patches.mpp"));

        Map<String,Object> request = map("packageName", PKG, "inputFile", input.toString(),
            "outputFile", work.resolve("unsigned.apk").toString(),
            "mergedApkFile", work.resolve("merged.apk").toString(),
            "temporaryDir", work.resolve("tmp").toString(),
            "workspaceDir", work.resolve("patch-workspace").toString(),
            "bundles", List.of(map("uid", 1, "patchesFile", work.resolve("patches.mpp").toString(),
                "patches", PATCHES, "options", Map.of())),
            "stripUnusedNativeLibs", false,
            "device", map("supportedAbis", List.of("arm64-v8a", "armeabi-v7a"),
                "localeTags", List.of("zh-TW", "en-US"), "densityDpi", Integer.parseInt(System.getenv().getOrDefault("IG_DENSITY", "480"))));
        Files.createDirectories(work.resolve("tmp"));
        Files.writeString(work.resolve("request.json"), json(request));
        Files.writeString(work.resolve("commands.jsonl"), json(map("type", "run", "requestFile", work.resolve("request.json").toString())) + "\n");
        Files.writeString(work.resolve("before.sha256"), sha(installed));
        Files.writeString(work.resolve("plan.json"), json(map("original", original.toString(), "inputSha256", sha(input),
            "before", before, "signerSha256", cert, "patches", PATCHES)) + "\n");
        System.out.println("INPUT " + original.getFileName());
        System.out.println("PATCHES " + PATCHES.size() + "; original signer handling is an included dependency");
    }

    static void checkBundle(Path file) throws Exception {
        Collection<Patch> loaded = new PatchLoader.Jar(Set.of(file.toFile()));
        Map<String,Patch> available = PatchKeysKt.keyedFor(loaded, PKG, FormFactor.MOBILE);
        for (String p : PATCHES) if (!available.containsKey(p)) throw new IOException("Required patch missing: " + p);
        Set<Patch> closure = new HashSet<>();
        for (String p : PATCHES) dependencies(available.get(p), closure);
        if (closure.stream().noneMatch(p -> String.valueOf(p.getDeclaredAs$morphe_patcher()).contains("originalSignersPatch")))
            throw new IOException("Original signers dependency is absent; refusing to regress deep links");

        System.out.println("BUNDLE_SELECTION_PASS explicit=" + PATCHES.size() + " dependencies=" + closure.size());
    }

    static void dependencies(Patch p, Set<Patch> out) {
        if (out.add(p)) for (Patch d : p.getDependencies()) dependencies(d, out);
    }

    static void checkEvents(Path file) throws Exception {
        Set<String> done = new HashSet<>(); boolean finished = false; int finishedCount = 0;
        try (BufferedReader r = Files.newBufferedReader(file)) {
            for (String line; (line = r.readLine()) != null;) {
                JSONObject o = new JSONObject(line);
                String type = o.optString("type");
                if (type.equals("patch")) done.add(o.getString("name"));
                if (type.equals("patch_failed")) throw new IOException("Patch failed: " + o.optString("name"));
                if (type.equals("patches_done")) finishedCount = o.getInt("count");
                if (type.equals("finished")) {
                    Object failure = o.opt("failure");
                    if (!o.has("failure") || (failure != null && !failure.equals(JSONObject.NULL)))
                        throw new IOException("Patcher failed: " + failure);
                    finished = true;
                }
            }
        }
        if (!finished || !done.containsAll(PATCHES) || finishedCount != PATCHES.size())
            throw new IOException("修補未完整通過：成功 " + done.size() + "/" + PATCHES.size());
        System.out.println("ALL_PATCHES_VERIFIED " + done.size());
    }

    static void sign(Path work, Path installed, Path output) throws Exception {
        if (!sha(installed).equals(Files.readString(work.resolve("before.sha256")).trim()))
            throw new IOException("IG changed during patching; refusing to install over a moving target");
        Path unsigned = work.resolve("unsigned.apk");
        if (!matches(metadata(unsigned))) throw new IOException("Output package/version/build mismatch");
        ApkSigner.PrivateKeyCertificatePair pair = key(work.resolve("ks.keystore"));
        String expected = digest(pair.getCertificate().getEncoded());
        ApkSigner.INSTANCE.newApkSigner(ALIAS, pair).signApk(unsigned.toFile(), output.toFile(), 28);
        if (!matches(metadata(output)) || !signers(output).equals(Set.of(expected)))
            throw new SecurityException("Signed output verification failed");
        Files.writeString(work.resolve("output.sha256"), sha(output));
        System.out.println("SIGNED_APK_VERIFIED " + sha(output));
    }

    static void flags(Path source, Path target) throws Exception {
        DocumentBuilderFactory f = DocumentBuilderFactory.newInstance();
        f.setFeature("http://apache.org/xml/features/disallow-doctype-decl", true);
        f.setFeature("http://xml.org/sax/features/external-general-entities", false);
        f.setFeature("http://xml.org/sax/features/external-parameter-entities", false);
        f.setXIncludeAware(false); f.setExpandEntityReferences(false);
        Document d = Files.isRegularFile(source) ? f.newDocumentBuilder().parse(source.toFile()) : f.newDocumentBuilder().newDocument();
        if (d.getDocumentElement() == null) d.appendChild(d.createElement("map"));
        Element root = d.getDocumentElement();
        if (!root.getTagName().equals("map")) throw new IOException("Unexpected shared preferences format");
        for (Node n = root.getFirstChild(); n != null;) {
            Node next = n.getNextSibling();
            if (n instanceof Element && FLAG.equals(((Element)n).getAttribute("name"))) root.removeChild(n);
            n = next;
        }
        Element s = d.createElement("string"); s.setAttribute("name", FLAG); s.setTextContent("enable"); root.appendChild(s);
        TransformerFactory tf = TransformerFactory.newInstance(); tf.setFeature(XMLConstants.FEATURE_SECURE_PROCESSING, true);
        Transformer t = tf.newTransformer(); t.setOutputProperty(OutputKeys.ENCODING, "UTF-8");
        t.transform(new DOMSource(d), new StreamResult(target.toFile()));
        System.out.println("FLOATING_TAB_FLAG_STAGED " + FLAG + "=enable");
    }

    static void selftest(Path manager, Path keyFile, Path directory) throws Exception {
        Files.createDirectories(directory);
        if (!"app.morphe.manager".equals(metadata(manager).get("package"))) throw new AssertionError("Manifest parser");
        signers(manager);
        ApkSigner.PrivateKeyCertificatePair pair = key(keyFile);
        Path out = directory.resolve("resigned-manager-test.apk");
        ApkSigner.INSTANCE.newApkSigner(ALIAS, pair).signApk(manager.toFile(), out.toFile(), 26);
        if (!signers(out).equals(Set.of(digest(pair.getCertificate().getEncoded())))) throw new AssertionError("Signer round trip");
        System.out.println("SELFTEST_SIGNER_AND_APK_VERIFIER_PASS");
    }

    static int baseRank(String n) { return n.endsWith("/base.apk") || n.equals("base.apk") ? 0 : n.endsWith(PKG + ".apk") ? 1 : 2; }
    static long mtime(Path p) { try { return Files.getLastModifiedTime(p).toMillis(); } catch (IOException e) { return 0; } }
    static String sha(Path p) throws Exception {
        MessageDigest d = MessageDigest.getInstance("SHA-256");
        try (InputStream in = Files.newInputStream(p)) { byte[] b = new byte[1024*1024]; for (int n; (n=in.read(b))>=0;) d.update(b,0,n); }
        return HexFormat.of().formatHex(d.digest());
    }
    static String digest(byte[] b) throws Exception { return HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(b)); }
    static Map<String,Object> map(Object... p) {
        Map<String,Object> m = new LinkedHashMap<>(); for (int i=0;i<p.length;i+=2) m.put((String)p[i],p[i+1]); return m;
    }
    static String json(Object o) {
        if (o == null) return "null";
        if (o instanceof Number || o instanceof Boolean) return o.toString();
        if (o instanceof Map) return ((Map<?,?>)o).entrySet().stream().map(e -> json(e.getKey().toString())+":"+json(e.getValue())).collect(Collectors.joining(",","{","}"));
        if (o instanceof Collection) return ((Collection<?>)o).stream().map(IGOneKey::json).collect(Collectors.joining(",","[","]"));
        StringBuilder b = new StringBuilder("\"");
        for (char c:o.toString().toCharArray()) {
            if (c=='"' || c=='\\') b.append('\\').append(c);
            else if (c<32) b.append(String.format("\\u%04x",(int)c)); else b.append(c);
        }
        return b.append('"').toString();
    }
}
