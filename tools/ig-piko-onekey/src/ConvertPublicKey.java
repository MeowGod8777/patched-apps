import java.nio.file.*;
import java.io.*;
import java.security.*;
import org.bouncycastle.jce.provider.BouncyCastleProvider;
/** Build-time conversion only, for the already-public repository build key. */
public class ConvertPublicKey {
 public static void main(String[] a) throws Exception {
  Security.addProvider(new BouncyCastleProvider());
  char[] pass="123456789".toCharArray();
  KeyStore bks=KeyStore.getInstance("BKS","BC");
  try(InputStream in=Files.newInputStream(Path.of(a[0]))){bks.load(in,pass);}
  KeyStore p12=KeyStore.getInstance("PKCS12","SUN");p12.load(null,pass);
  String alias="andrewliang";
  p12.setKeyEntry(alias,bks.getKey(alias,pass),pass,bks.getCertificateChain(alias));
  try(OutputStream out=Files.newOutputStream(Path.of(a[1]))){p12.store(out,pass);}
  System.out.println("PUBLIC_KEY_CONVERSION_PASS "+java.util.HexFormat.of().formatHex(MessageDigest.getInstance("SHA-256").digest(bks.getCertificate(alias).getEncoded())));
 }
}
