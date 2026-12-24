package com.bk.ew300dac;
import java.util.*;
public class ProtocolTest {
    static int count;
    static void check(boolean b,String name){count++;if(!b)throw new AssertionError(name);}
    static void refused(Runnable f){boolean rejected=false;try{f.run();}catch(IllegalArgumentException e){rejected=true;}check(rejected,"must reject");}
    static boolean eq(byte[] a,String s){return Arrays.equals(a,Protocol.hex(s));}
    public static void main(String[] args){
        // Actual payloads from Contour EW300 report #100.
        byte[] raw=Protocol.hex("F5 FF 64 00 20 03 00 00 F7 FF C8 00 20 03 00 00 FC FF 2C 01 E8 03 00 00 D0 FF 40 1F DC 05 00 00 05 00 58 1B F4 01 00 00");
        Protocol.Snapshot s=new Protocol.Snapshot(Protocol.hex("01000000"),Protocol.hex("F8F80000"),Protocol.hex("01000000"),Protocol.hex("312E302E"),raw);
        check(s.band(0).f==100&&s.band(0).g==-11&&s.band(0).q==800,"known band one");
        check(s.band(3).f==8000&&s.band(3).g==-48&&s.band(3).q==1500,"known band four");
        check(s.band(4).f==7000&&s.band(4).g==5,"known band five");
        check(s.on()&&s.firmware().equals("1.0."),"state");
        check(eq(Protocol.read(0x24),"4B24000000520003000000"),"known switch read");
        check(eq(Protocol.read(0x26),"4B26000000520000000000"),"known band read");
        byte[] test=Protocol.testBand(raw);
        check(eq(Arrays.copyOfRange(test,0,8),"F6FFE803E8030000"),"test band encoding");
        check(Arrays.equals(Arrays.copyOfRange(raw,8,40),Arrays.copyOfRange(test,8,40)),"unchanged other bands");
        check(eq(Protocol.write(0x26,Arrays.copyOfRange(test,0,4)),"4B260000005700F6FFE803"),"test write framing");
        byte[] answer=Protocol.hex("4B260000005200F5FF6400");
        check(Protocol.header(answer,11,0x26,0x52),"matching reply");
        check(eq(Protocol.value(answer),"F5FF6400"),"matching data");
        check(!Protocol.header(answer,10,0x26,0x52),"reject short");
        check(!Protocol.header(answer,11,0x27,0x52),"reject wrong register");
        check(!Protocol.header(answer,11,0x26,0x57),"reject wrong op");
        for(int r:new int[]{0,0x24,0x66,0x3b,0x11,0x04,0x01,0x30})refused(()->Protocol.write(r,new byte[4]));
        refused(()->Protocol.read(0x3b));
        refused(()->Protocol.edit(0,0,1));refused(()->Protocol.edit(100,Double.NaN,1));refused(()->Protocol.edit(100,5,1));refused(()->Protocol.edit(100,0,0));
        Protocol.Band[] edits={Protocol.edit(100,1,1),Protocol.edit(200,-1,1),Protocol.edit(300,2,1),Protocol.edit(7000,-2,1),Protocol.edit(8000,0,1)};
        Protocol.checkNew(edits);check(Protocol.raw(edits).length==40,"valid profile");
        edits[4]=Protocol.edit(8000,1,1);refused(()->Protocol.checkNew(edits));
        Protocol.validateRaw(raw);refused(()->Protocol.validateRaw(new byte[40]));
        check(s.same(new Protocol.Snapshot(s.ctrl,s.gain,s.flags,s.fw,raw)),"original restored");
        check(!s.same(new Protocol.Snapshot(s.ctrl,s.gain,s.flags,s.fw,test)),"changed test differs");
        check(!s.sameGuard(new Protocol.Snapshot(s.ctrl,Protocol.hex("F7F80000"),s.flags,s.fw,raw)),"gain changes detected");
        System.out.println("PASS: "+count+" protocol assertions using captured response fixture");
    }
}
