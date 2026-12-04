import java.io.*;
import java.security.MessageDigest;
import java.util.zip.*;
import org.tukaani.xz.XZInputStream;

/** Android ART bootstrap. Needs app_process, not a preinstalled JVM or BusyBox XZ. */
public final class IGBootstrap {
    static final String MANAGER_SHA = "51f182516d93f46bf783e9e1878301ca9153cc3c44dc22f0d0a882f1469e4226";
    static final int MEMORY_KIB = 128 * 1024;
    static final long PROGRESS_BYTES = 8L * 1024 * 1024;
    public static void main(String[] args) {
        try {
            if (args.length != 2) throw new IOException("Usage: IGBootstrap manager.apk output-directory");
            File manager = new File(args[0]), root = new File(args[1]);
            if (!MANAGER_SHA.equals(sha(manager))) throw new IOException("Manager SHA-256 mismatch");
            if (!root.isDirectory() && !root.mkdirs()) throw new IOException("Cannot create output directory");
            try (ZipFile apk = new ZipFile(manager)) {
                asset(apk, "assets/jvm/arm64-v8a.zip.xz", new File(root,"runtime.zip"), true,
                    25581320L,"0be97f3febc57e13added4f0a932bf985a2e0c9e5ec0fe86c17400bc06a20771", "1/4 JVM libraries");
                unpack(new File(root,"runtime.zip"), new File(root,"runtime"));
                asset(apk, "assets/jvm/modules.xz", new File(root,"runtime/lib/modules"), true,
                    40544639L,"f076132b62772065686185c50a18271ad830cd1acbd1ba50bccde7157eb4e415", "2/4 JVM modules");
                asset(apk, "assets/jvm/patcher-host.jar.xz", new File(root,"host.jar"), true,
                    21279338L,"8565a5f087d4c238212c36b0b5e15d3e5bd5bc247aed8f62546bc04bb2d80ce2", "3/4 Patcher host");
                asset(apk, "lib/arm64-v8a/libjava_exec.so", new File(root,"java"), false,
                    6176L,"66220f9a31a8717f0001371a21aba1520dd9b0d4f49422928636dd38dd9f2970", "4/4 JVM launcher");
            }
            System.out.println("BOOTSTRAP_PASS assets=4 sha256=verified");
        } catch (Throwable t) {
            System.err.println("BOOTSTRAP_FAILED: " + t);
            t.printStackTrace();
            System.exit(2);
        }
    }
    static void asset(ZipFile apk, String name, File target, boolean compressed, long expectedSize,
                      String expectedHash, String phase) throws Exception {
        System.out.println("[BOOT] " + phase + " start");
        ZipEntry entry = apk.getEntry(name);
        if (entry == null) throw new IOException("Missing asset: " + name);
        File parent = target.getParentFile();
        if (!parent.isDirectory() && !parent.mkdirs()) throw new IOException("Cannot create " + parent);
        File part = new File(target.getPath() + ".part");
        MessageDigest digest = MessageDigest.getInstance("SHA-256");
        long size = 0, next = PROGRESS_BYTES;
        try (InputStream raw = apk.getInputStream(entry);
             InputStream input = compressed ? new XZInputStream(raw, MEMORY_KIB) : raw;
             OutputStream out = new BufferedOutputStream(new FileOutputStream(part))) {
            byte[] buffer = new byte[256 * 1024];
            for (int n; (n = input.read(buffer)) != -1;) {
                size += n;
                if (size > expectedSize) throw new IOException("Asset size overflow: " + name);
                digest.update(buffer, 0, n); out.write(buffer, 0, n);
                if (size >= next) {
                    System.out.println("[BOOT] " + phase + " " + size/1048576 + "/" + expectedSize/1048576 + " MiB");
                    next += PROGRESS_BYTES;
                }
            }
        } catch (Throwable t) { part.delete(); throw t; }
        if (size != expectedSize || !hex(digest.digest()).equals(expectedHash)) {
            part.delete(); throw new IOException("Decoded asset integrity mismatch: " + name);
        }
        if (!part.renameTo(target)) throw new IOException("Cannot complete " + target);
        System.out.println("[BOOT] " + phase + " SHA256_OK");
    }
    static void unpack(File zip, File directory) throws Exception {
        if (!directory.isDirectory() && !directory.mkdirs()) throw new IOException("Cannot make runtime directory");
        String prefix = directory.getCanonicalPath() + File.separator;
        int files = 0;
        try (ZipInputStream in = new ZipInputStream(new BufferedInputStream(new FileInputStream(zip)))) {
            for (ZipEntry e; (e = in.getNextEntry()) != null;) {
                File target = new File(directory, e.getName());
                if (!target.getCanonicalPath().startsWith(prefix)) throw new IOException("Unsafe runtime zip entry");
                if (e.isDirectory()) { if (!target.isDirectory() && !target.mkdirs()) throw new IOException("Cannot make runtime subdirectory"); }
                else {
                    if (!target.getParentFile().isDirectory() && !target.getParentFile().mkdirs()) throw new IOException("Cannot make runtime parent");
                    try (OutputStream out = new BufferedOutputStream(new FileOutputStream(target))) {
                        byte[] b = new byte[256*1024]; for(int n;(n=in.read(b))!=-1;) out.write(b,0,n);
                    }
                    files++;
                }
                in.closeEntry();
            }
        }
        if (files == 0) throw new IOException("Empty runtime archive");
        System.out.println("[BOOT] Runtime files unpacked: " + files);
    }
    static String sha(File f) throws Exception {
        MessageDigest d=MessageDigest.getInstance("SHA-256");
        try(InputStream in=new FileInputStream(f)){byte[] b=new byte[256*1024];for(int n;(n=in.read(b))!=-1;)d.update(b,0,n);}
        return hex(d.digest());
    }
    static String hex(byte[] data) {
        char[] digits="0123456789abcdef".toCharArray(), out=new char[data.length*2];
        for(int i=0;i<data.length;i++){out[i*2]=digits[(data[i]&255)>>>4];out[i*2+1]=digits[data[i]&15];}
        return new String(out);
    }
}
