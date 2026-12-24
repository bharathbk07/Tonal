package com.bk.ew300dac;
import java.util.*;
public class PresetTest {
 public static void main(String[] args){
  Set<String> unique=new HashSet<>();
  if(Presets.NAMES.length!=19)throw new AssertionError("Expected nineteen presets");
  for(int i=0;i<Presets.NAMES.length;i++){Protocol.Band[] b=Presets.bands(i);Protocol.checkNew(b);Protocol.validateRaw(Protocol.raw(b));
    if(!unique.add(Protocol.hex(Protocol.raw(b))))throw new AssertionError("Repeated preset");
    for(Protocol.Band z:b)if(z.f<20||z.f>12000||z.g<-120||z.g>30||z.q<200||z.q>5000)throw new AssertionError("Out of range");
    System.out.println(Presets.NAMES[i]+": 5 valid bands • positive gain "+Arrays.stream(b).mapToInt(x->Math.max(0,x.g)).sum()/10d+" dB");
  }
  System.out.println("PASS: nineteen distinct valid hardware presets");
 }
}
