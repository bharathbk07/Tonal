package com.bk.ew300dac;
import java.util.*;
public final class RangeTest{
 static void check(boolean ok,String label){if(!ok)throw new AssertionError(label);}
 static void transientCheck(byte[] before,byte[] after){
   Protocol.Band[] b=Protocol.bands(before);Protocol.Band[] a=Protocol.bands(after);
   Set<Integer> seen=new HashSet<>();
   for(int reg:Protocol.writeOrder(before,after)){
     check(seen.add(reg)&&Protocol.bandReg(reg),"unique allowed register");
     if((reg-0x26)%2==0){
       int i=(reg-0x26)/2;b[i]=new Protocol.Band(a[i].f,a[i].g,b[i].q,b[i].type,b[i].reserved);
       int boost=Arrays.stream(b).mapToInt(z->Math.max(0,z.g)).sum();check(boost<=30,"transient gain");
     }
   }check(seen.size()==10,"all registers");
 }
 public static void main(String[] args){
  List<byte[]> profiles=new ArrayList<>();
  profiles.add(Protocol.hex("F5FF640020030000F7FFC80020030000FCFF2C01E8030000D0FF401FDC0500000500581BF4010000"));
  for(int i=0;i<Presets.NAMES.length;i++)profiles.add(Protocol.raw(Presets.bands(i)));
  int probes=0;
  for(byte[] a:profiles){
   List<Protocol.Probe> checks=Protocol.rangeProbes(a);
   check(checks.size()>=5&&checks.size()<=6,"bounded probes");
   for(Protocol.Probe p:checks){
    ProfileStore.check(p.raw);check(!Arrays.equals(a,p.raw),"must change");
    int changes=0;for(int i=0;i<5;i++)if(!Arrays.equals(Arrays.copyOfRange(a,i*8,i*8+8),Arrays.copyOfRange(p.raw,i*8,i*8+8)))changes++;
    check(changes==1,"single band");transientCheck(a,p.raw);transientCheck(p.raw,a);probes++;
   }
   for(byte[] b:profiles)transientCheck(a,b);
  }
  System.out.println("PASS: "+probes+" safe-range candidate/restore pairs and "+(profiles.size()*profiles.size())+" preset transitions, including transient boost checks");
 }
}
