import java.io.*;
import java.nio.file.*;
import java.util.zip.*;
public class BootstrapTests {
    public static void main(String[] args) throws Exception {
        File root=new File(args[0]);root.mkdirs();
        byte[] data=Files.readAllBytes(Paths.get(args[1]));
        // Header is genuine ARM64 BCJ + LZMA2 + CRC64, with a truncated footer.
        File broken=new File(root,"truncated.zip");
        try(ZipOutputStream z=new ZipOutputStream(new FileOutputStream(broken))){
            z.putNextEntry(new ZipEntry("runtime.xz"));z.write(data,0,data.length-20);z.closeEntry();
        }
        File decoded=new File(root,"must-not-complete.zip");boolean rejected=false;
        try(ZipFile z=new ZipFile(broken)){
            try{IGBootstrap.asset(z,"runtime.xz",decoded,true,25581320L,"0be97f3febc57e13added4f0a932bf985a2e0c9e5ec0fe86c17400bc06a20771","corruption-test");}
            catch(IOException e){rejected=true;}
        }
        if(!rejected||decoded.exists()||new File(decoded+".part").exists())throw new AssertionError("Truncation was accepted");
        System.out.println("PASS truncated ARM64 XZ rejects and removes partial output");
        File traversal=new File(root,"traversal.zip"), out=new File(root,"safe");
        try(ZipOutputStream z=new ZipOutputStream(new FileOutputStream(traversal))){
            z.putNextEntry(new ZipEntry("../escaped"));z.write(1);z.closeEntry();
        }
        rejected=false;try{IGBootstrap.unpack(traversal,out);}catch(IOException e){rejected=true;}
        if(!rejected||new File(root,"escaped").exists())throw new AssertionError("Traversal was accepted");
        System.out.println("PASS runtime zip traversal rejected");
        File bad=new File(root,"bad.apk");Files.write(bad.toPath(),new byte[]{1,2,3});
        if(IGBootstrap.sha(bad).equals(IGBootstrap.MANAGER_SHA))throw new AssertionError("Hash guard");
        System.out.println("PASS unexpected APK fails pinned bootstrap hash");
    }
}
