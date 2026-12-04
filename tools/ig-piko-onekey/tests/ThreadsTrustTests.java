import android.content.Context;
import android.content.pm.*;
import app.morphe.extension.instagram.utils.IGThreadsTrust;
import app.morphe.extension.shared.Utils;
import java.io.*;
import java.nio.file.*;
import java.security.KeyStore;
import java.security.MessageDigest;
import java.security.cert.CertificateFactory;
import java.util.*;

public class ThreadsTrustTests {
    static final String IG="com.instagram.android", THREADS="com.instagram.barcelona";
    static int passed;
    static Signature own,other=new Signature(new byte[]{1,2,3});
    static PackageManager pm;
    static Context context;
    static PackageInfo supplied;
    interface Check { void run() throws Exception; }
    static void test(String name, Check c)throws Exception { reset();c.run();passed++;System.out.println("PASS "+name); }
    static void yes(boolean b){if(!b)throw new AssertionError();}
    static PackageInfo info(String name,int uid,Signature...signers){
        PackageInfo p=new PackageInfo();p.packageName=name;p.applicationInfo=new ApplicationInfo();
        p.applicationInfo.packageName=name;p.applicationInfo.uid=uid;
        p.signingInfo=new SigningInfo();p.signingInfo.current=signers;p.signatures=signers;return p;
    }
    static void reset(){
        pm=new PackageManager(); context=new Context();context.name=IG;context.packages=pm;Utils.context=context;
        pm.apps.put(IG,info(IG,10001,own));pm.apps.put(THREADS,info(THREADS,10002,own));
        pm.owners.put(10001,new String[]{IG});pm.owners.put(10002,new String[]{THREADS});
        supplied=info(THREADS,10002,own);
    }
    static void no(){yes(IGThreadsTrust.signers(supplied)==null);}
    public static void main(String[] a)throws Exception {
        KeyStore key=KeyStore.getInstance("PKCS12");
        try(InputStream in=Files.newInputStream(Path.of(a[0]))){key.load(in,"123456789".toCharArray());}
        own=new Signature(key.getCertificate("andrewliang").getEncoded());
        test("same real key maps to a valid original Threads certificate",()->{
            List<Signature> got=IGThreadsTrust.signers(supplied);yes(got!=null&&got.size()==1);
            byte[] der=got.get(0).toByteArray();CertificateFactory.getInstance("X.509").generateCertificate(new ByteArrayInputStream(der));
            yes(HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(der)).equals("5367570bad488d8da6a0fab78d9766a1a4c23c3c70fac0ad2e91c8f0bd58b432"));
        });
        test("IG itself falls through to unchanged Piko implementation",()->yes(IGThreadsTrust.signers(pm.apps.get(IG))==null));
        test("unrelated same-key app is not mapped",()->{supplied=info("com.example.other",10002,own);no();});
        test("lookalike Threads name is not mapped",()->{supplied.packageName=THREADS+".clone";no();});
        test("different current Threads key is not mapped",()->{pm.apps.put(THREADS,info(THREADS,10002,other));no();});
        test("old signer history cannot outlast current rotation",()->{
            PackageInfo p=info(THREADS,10002,other);p.signingInfo.history=new Signature[]{own};p.signatures=new Signature[]{own};pm.apps.put(THREADS,p);no();
        });
        test("supplied stale signer does not override fresh package manager record",()->{pm.apps.put(THREADS,info(THREADS,10002,other));no();});
        test("shared target UID is not widened",()->{pm.owners.put(10002,new String[]{THREADS,"com.example.shared"});no();});
        test("shared own UID is not widened",()->{pm.owners.put(10001,new String[]{IG,"com.example.shared"});no();});
        test("target UID must agree with installed package",()->{supplied.applicationInfo.uid=10003;pm.owners.put(10003,new String[]{THREADS});no();});
        test("supplied application package must agree",()->{supplied.applicationInfo.packageName=IG;no();});
        test("no context leaves native policy",()->{Utils.context=null;no();});
        test("missing package leaves native policy",()->{pm.apps.remove(THREADS);no();});
        test("missing current SigningInfo is not legacy trust",()->{pm.apps.get(THREADS).signingInfo=null;no();});
        test("only the known existing build key is accepted",()->{pm.apps.put(IG,info(IG,10001,other));pm.apps.put(THREADS,info(THREADS,10002,other));no();});
        test("additional current signer does not pass partial equality",()->{pm.apps.put(THREADS,info(THREADS,10002,own,other));no();});
        test("no ApplicationInfo is not mapped",()->{supplied.applicationInfo=null;no();});
        test("null PackageInfo is not mapped",()->yes(IGThreadsTrust.signers(null)==null));
        System.out.println("THREADS_TRUST_PASS="+passed);
    }
}
