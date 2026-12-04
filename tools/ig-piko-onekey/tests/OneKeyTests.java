import java.nio.file.*;
import java.util.*;
import javax.xml.parsers.*;
import org.w3c.dom.*;
public class OneKeyTests {
 static int passed=0;
 interface Checked {void run() throws Exception;}
 static void pass(String name, Checked r) throws Exception {r.run();passed++;System.out.println("PASS "+name);}
 static void rejects(Checked r) throws Exception {try{r.run();}catch(Exception e){return;}throw new AssertionError("Accepted invalid input");}
 static void assertTrue(boolean b){if(!b)throw new AssertionError();}
 static String event(String type,Object... values){Map<String,Object> m=IGOneKey.map("type",type);for(int i=0;i<values.length;i+=2)m.put((String)values[i],values[i+1]);return IGOneKey.json(m)+"\n";}
 public static void main(String[] a) throws Exception {
  System.setProperty("java.vendor","The Android Project");
  Path work=Path.of(a[0]);Files.createDirectories(work);
  Path manager=Path.of(a[1]),key=Path.of(a[2]),bundle=Path.of(a[3]);
  pass("original APK parser and signature verification",()->{assertTrue("app.morphe.manager".equals(IGOneKey.metadata(manager).get("package")));IGOneKey.signers(manager);});
  pass("real Piko selected patches and original-signers dependency",()->IGOneKey.checkBundle(bundle));
  pass("old public key reads and re-signs an APK",()->IGOneKey.selftest(manager,key,work));
  Path prep=work.resolve("prepare");Files.createDirectories(prep);Files.copy(key,prep.resolve("ks.keystore"),StandardCopyOption.REPLACE_EXISTING);
  pass("different installed signer stops before preparing a request",()->{rejects(()->IGOneKey.prepare(prep,work,manager));assertTrue(!Files.exists(prep.resolve("request.json")));});
  pass("same signer with wrong package stops",()->rejects(()->IGOneKey.prepare(prep,work,work.resolve("resigned-manager-test.apk"))));
  Path e=work.resolve("events.jsonl");StringBuilder ok=new StringBuilder();for(String p:IGOneKey.PATCHES)ok.append(event("patch","name",p));ok.append(event("patches_done","count",14));ok.append(event("finished","failure",null));
  pass("all 14 successes and explicit finished/null accepted",()->{Files.writeString(e,ok);IGOneKey.checkEvents(e);});
  pass("exit-zero without finished rejected",()->{Files.writeString(e,event("patches_done","count",14));rejects(()->IGOneKey.checkEvents(e));});
  pass("missing patch success rejected",()->{Files.writeString(e,ok.toString().replace(event("patch","name",IGOneKey.PATCHES.get(0)),""));rejects(()->IGOneKey.checkEvents(e));});
  pass("finished failure object rejected",()->{Files.writeString(e,ok.toString().replace(event("finished","failure",null),event("finished","failure",Map.of("stackTrace","failed","outOfMemory",false))));rejects(()->IGOneKey.checkEvents(e));});
  pass("missing failure field rejected",()->{Files.writeString(e,ok.toString().replace(event("finished","failure",null),event("finished")));rejects(()->IGOneKey.checkEvents(e));});
  pass("log text cannot forge completion",()->{Files.writeString(e,event("log","message","{\"type\":\"finished\",\"failure\":null}"));rejects(()->IGOneKey.checkEvents(e));});
  pass("malformed event rejected",()->{Files.writeString(e,"{broken\n");rejects(()->IGOneKey.checkEvents(e));});
  Path xml=work.resolve("prefs.xml"),out=work.resolve("prefs-new.xml");
  pass("floating flag preserves existing values and Unicode",()->{
   Files.writeString(xml,"<?xml version=\"1.0\" encoding=\"utf-8\"?><map><boolean name=\"other\" value=\"true\"/><string name=\"text\">宜蘭&amp;IG</string><string name=\"126024::12\">disable</string></map>");IGOneKey.flags(xml,out);
   Document d=DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(out.toFile());
   assertTrue(d.getElementsByTagName("boolean").getLength()==1);assertTrue(d.getDocumentElement().getTextContent().contains("宜蘭&IG"));
   int found=0;for(int i=0;i<d.getElementsByTagName("string").getLength();i++){Element s=(Element)d.getElementsByTagName("string").item(i);if(s.getAttribute("name").equals(IGOneKey.FLAG)){found++;assertTrue(s.getTextContent().equals("enable"));}}assertTrue(found==1);
  });
  pass("flag update is idempotent",()->{IGOneKey.flags(out,xml);Document d=DocumentBuilderFactory.newInstance().newDocumentBuilder().parse(xml.toFile());int n=0;for(int i=0;i<d.getElementsByTagName("string").getLength();i++)if(((Element)d.getElementsByTagName("string").item(i)).getAttribute("name").equals(IGOneKey.FLAG))n++;assertTrue(n==1);});
  pass("unexpected preferences document rejected",()->{Files.writeString(xml,"<unexpected/>");rejects(()->IGOneKey.flags(xml,out));});
  pass("XML external entity rejected",()->{Files.writeString(xml,"<!DOCTYPE map [<!ENTITY bad SYSTEM 'file:///not-a-real-private-file'>]><map><string name='x'>&bad;</string></map>");rejects(()->IGOneKey.flags(xml,out));});
  pass("missing original never becomes a request",()->{Path empty=work.resolve("empty");Files.createDirectories(empty);Files.writeString(empty.resolve("instagram_456.apkm"),"<html>download page</html>");rejects(()->IGOneKey.findOriginal(empty,prep));});
  pass("newer/wrong build fails metadata target",()->{assertTrue(!IGOneKey.matches(IGOneKey.map("package",IGOneKey.PKG,"version",IGOneKey.VERSION,"build",386214574,"split",null)));});
  System.out.println("TOTAL_PASS="+passed);
 }
}
