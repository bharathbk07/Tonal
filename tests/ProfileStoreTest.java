package com.bk.ew300dac;
import java.util.*;
public class ProfileStoreTest {
 static int n; static void check(boolean v,String why){n++;if(!v)throw new AssertionError(why);}
 static void reject(Runnable f){boolean b=false;try{f.run();}catch(IllegalArgumentException ex){b=true;}check(b,"bad input rejected");}
 public static void main(String[] args){
   byte[] a=Protocol.raw(Presets.bands(3)),b=Protocol.raw(Presets.bands(5));
   Map<String,byte[]> lib=new TreeMap<>(String.CASE_INSENSITIVE_ORDER);lib.put("Tamil vocals • தமிழ்",a);lib.put("Night",b);
   String encoded=ProfileStore.encode(lib);Map<String,byte[]> back=ProfileStore.decode(encoded);
   check(back.size()==2&&Arrays.equals(back.get("TAMIL VOCALS • தமிழ்"),a),"case-insensitive lookup and Unicode");
   check(Arrays.equals(back.get("Night"),b),"exact raw values");
   Map.Entry<String,byte[]> p=ProfileStore.importProfile(ProfileStore.exportProfile("Night",b));
   check(p.getKey().equals("Night")&&Arrays.equals(p.getValue(),b),"export/import roundtrip");
   reject(()->ProfileStore.importProfile("unrelated"));reject(()->ProfileStore.decode("v9\n"));reject(()->ProfileStore.name(" "));reject(()->ProfileStore.name("bad\nname"));reject(()->ProfileStore.check(new byte[40]));
   Protocol.Band[] boosted=Presets.bands(0);boosted[0]=Protocol.edit(100,3,1);boosted[1]=Protocol.edit(200,3,1);
   reject(()->ProfileStore.check(Protocol.raw(boosted)));
   Map<String,byte[]> big=new HashMap<>();for(int i=0;i<31;i++)big.put("P"+i,b);reject(()->ProfileStore.encode(big));
   Protocol.Snapshot s=new Protocol.Snapshot(Protocol.hex("01000000"),Protocol.hex("F8F80000"),Protocol.hex("01000000"),Protocol.hex("312E302E"),a);
   Protocol.Snapshot changed=new Protocol.Snapshot(s.ctrl,s.gain,s.flags,s.fw,b);
   String proof=Protocol.fingerprint(s),last=Protocol.fingerprint(changed);
   check(Protocol.proofMatches("device",s,"device",proof,last),"remembered initial match");
   check(Protocol.proofMatches("device",changed,"device",proof,last),"remembered applied match");
   check(!Protocol.proofMatches("other",s,"device",proof,last),"wrong cable rejected");
   Protocol.Snapshot changedGain=new Protocol.Snapshot(s.ctrl,Protocol.hex("F7F80000"),s.flags,s.fw,a);
   check(!Protocol.proofMatches("device",changedGain,"device",proof,last),"guard changed, retest");
   check(!Protocol.proofMatches("device",s,"device","",""),"missing proof rejected");
   System.out.println("PASS: "+n+" local profile and remembered-state assertions");
 }
}
