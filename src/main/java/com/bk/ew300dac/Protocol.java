package com.bk.ew300dac;

import java.util.*;
/** EW300 only. Register framing adapted from Contour KtCodec/UnknownTest under Apache-2.0. */
final class Protocol {
    static final int VID=0x31b2, PID=0x0111, REPORT=0x4b, READ=0x52, WRITE=0x57;
    static final String NAME="SIMGOT EW300 DSP";
    // Exact report descriptor from Contour device report #100.
    static final byte[] DESC=hex("05 0C 09 01 A1 01 85 01 15 00 25 01 75 01 95 02 09 E9 09 EA 81 02 95 04 09 CD 09 CF 09 B6 09 B5 81 02 95 02 81 01 06 01 FF 85 4B 75 08 95 0A 09 01 81 03 95 0A 09 02 91 02 85 54 75 08 95 0A 09 03 81 03 95 0A 09 04 91 02 C0");
    static int u(byte b){return b&255;}
    static int le(byte[] b,int pos){return u(b[pos]) | u(b[pos+1])<<8;}
    static byte[] hex(String s){s=s.replaceAll("\\s+","");if(s.length()%2!=0)throw new IllegalArgumentException("Bad hex");byte[] b=new byte[s.length()/2];for(int i=0;i<b.length;i++)b[i]=(byte)Integer.parseInt(s.substring(i*2,i*2+2),16);return b;}
    static String hex(byte[] b){StringBuilder s=new StringBuilder();for(byte x:b)s.append(String.format(Locale.US,"%02X",u(x)));return s.toString();}
    static boolean bandReg(int r){return r>=0x26&&r<=0x2f;}
    static byte[] read(int r){
        if(!(bandReg(r)||r==0x24||r==0x66||r==0x01||r==0x04))throw new IllegalArgumentException("Read not allowlisted");
        byte[] f=frame(r,READ,new byte[4]);if(r==0x24)f[7]=3;return f;
    }
    static byte[] write(int r,byte[] data){
        if(!bandReg(r)||data==null||data.length!=4)throw new IllegalArgumentException("Only five PEQ bands writable");
        return frame(r,WRITE,data);
    }
    private static byte[] frame(int reg,int op,byte[] v){return new byte[]{(byte)REPORT,(byte)reg,0,0,0,(byte)op,0,v[0],v[1],v[2],v[3]};}
    static boolean header(byte[] b,int n,int r,int op){return n==11&&b.length>=11&&u(b[0])==REPORT&&u(b[1])==r&&b[2]==0&&b[3]==0&&b[4]==0&&u(b[5])==op&&b[6]==0;}
    static byte[] value(byte[] b){return Arrays.copyOfRange(b,7,11);}
    static final class Band{
        final int f,g,q,type,reserved; // f stored Hz, g dB*10, q Q*1000
        Band(int f,int g,int q,int type,int reserved){this.f=f;this.g=g;this.q=q;this.type=type;this.reserved=reserved;}
        boolean plausible(){return f>=10&&f<=24000&&g>=-300&&g<=300&&q>0&&q<=20000&&(type==0||type==3||type==4);}
        byte[] gf(){return new byte[]{(byte)g,(byte)(g>>8),(byte)f,(byte)(f>>8)};}
        byte[] qt(){return new byte[]{(byte)q,(byte)(q>>8),(byte)type,(byte)reserved};}
    }
    static Band decode(byte[] gf,byte[] qt){return new Band(le(gf,2),(short)le(gf,0),le(qt,0),u(qt[2]),u(qt[3]));}
    static Band edit(int f,double gain,double q){
        if(f<20||f>12000||!Double.isFinite(gain)||gain<-12||gain>3||!Double.isFinite(q)||q<0.2||q>5)throw new IllegalArgumentException("Limits: raw 20–12000 Hz, −12 to +3 dB, Q 0.2–5");
        return new Band(f,(int)Math.round(gain*10),(int)Math.round(q*1000),0,0);
    }
    static void checkNew(Band[] b){if(b==null||b.length!=5)throw new IllegalArgumentException("Five bands required");
        int boost=0;for(Band x:b){if(x==null||!x.plausible()||x.type!=0||x.reserved!=0||x.f<20||x.f>12000||x.g<-120||x.g>30||x.q<200||x.q>5000)throw new IllegalArgumentException("New peak filter exceeds conservative app limits");boost+=Math.max(0,x.g);}
        if(boost>30)throw new IllegalArgumentException("For this beta, total positive gains must be at most +3 dB");}
    static final class Snapshot {
        final byte[] ctrl,gain,flags,fw,raw;
        Snapshot(byte[] c,byte[] gain,byte[] flags,byte[] fw,byte[] raw){
            if(c.length!=4||gain.length!=4||flags.length!=4||fw.length!=4||raw.length!=40)throw new IllegalArgumentException("Incomplete hardware read");
            this.ctrl=c.clone();this.gain=gain.clone();this.flags=flags.clone();this.fw=fw.clone();this.raw=raw.clone();
            if(u(c[0])>3)throw new IllegalArgumentException("Unrecognized EQ control");
            for(int i=0;i<5;i++)if(!band(i).plausible())throw new IllegalArgumentException("Unrecognized PEQ contents");
        }
        Band band(int i){return decode(Arrays.copyOfRange(raw,8*i,8*i+4),Arrays.copyOfRange(raw,8*i+4,8*i+8));}
        byte[] register(int r){if(!bandReg(r))throw new IllegalArgumentException();int n=(r-0x26)*4;return Arrays.copyOfRange(raw,n,n+4);}
        boolean on(){return (ctrl[0]&1)!=0;}
        String firmware(){return new String(fw,java.nio.charset.StandardCharsets.US_ASCII);}
        boolean sameGuard(Snapshot b){return Arrays.equals(ctrl,b.ctrl)&&Arrays.equals(gain,b.gain)&&Arrays.equals(flags,b.flags)&&Arrays.equals(fw,b.fw);}
        boolean same(Snapshot b){return sameGuard(b)&&Arrays.equals(raw,b.raw);}
    }
    static String fingerprint(Snapshot s){return hex(s.ctrl)+hex(s.gain)+hex(s.flags)+hex(s.fw)+hex(s.raw);}
    static boolean proofMatches(String key,Snapshot s,String storedKey,String base,String last){
        if(key==null||s==null||!key.equals(storedKey))return false;
        String f=fingerprint(s);return f.equals(base)||f.equals(last);
    }
    static byte[] raw(Band[] b){byte[] r=new byte[40];for(int i=0;i<5;i++){System.arraycopy(b[i].gf(),0,r,i*8,4);System.arraycopy(b[i].qt(),0,r,i*8+4,4);}return r;}
    static Band[] bands(byte[] raw){validateRaw(raw);Band[] b=new Band[5];for(int i=0;i<5;i++)b[i]=decode(Arrays.copyOfRange(raw,i*8,i*8+4),Arrays.copyOfRange(raw,i*8+4,i*8+8));return b;}
    static void checkNewRaw(byte[] raw){checkNew(bands(raw));}
    // Order gain decreases ahead of increases to avoid transient combined positive boost.
    // Raw restore remains exact, including legitimate pre-existing values outside the edit envelope.
    static int[] writeOrder(byte[] before,byte[] target){
        Band[] a=bands(before),b=bands(target);int[] order=new int[10];boolean[] used=new boolean[10];int n=0;
        for(int i=0;i<5;i++)if(b[i].g<a[i].g){order[n++]=0x26+i*2;used[i*2]=true;}
        for(int i=0;i<10;i++)if(!used[i])order[n++]=0x26+i;
        return order;
    }
    static final class Probe {
        final String label;final byte[] raw;
        Probe(String label,byte[] raw){this.label=label;this.raw=raw.clone();}
    }
    // Build only bounded, single-filter changes to a previously valid baseline. Other bands are preserved.
    // Gain ceiling is remaining +3 dB headroom; never claim physical maximum or change global gain.
    static List<Probe> rangeProbes(byte[] before){
        checkNewRaw(before);Band[] baseline=bands(before);int i=0;for(int j=1;j<5;j++)if(baseline[j].g>baseline[i].g)i=j;
        int other=0;for(int j=0;j<5;j++)if(j!=i)other+=Math.max(0,baseline[j].g);
        double ceiling=(30-other)/10d;
        Band[] candidates={edit(20,-1,1),edit(12000,-1,1),edit(1000,-12,1),edit(1000,ceiling,1),edit(1000,-1,.2),edit(1000,-1,5)};
        String[] names={"20 stored Hz","12000 stored Hz","−12 dB",String.format(Locale.US,"%+.1f dB (available boost)",ceiling),"Q 0.2","Q 5.0"};
        List<Probe> result=new ArrayList<>();Set<String> seen=new HashSet<>();
        for(int j=0;j<candidates.length;j++){Band[] b=baseline.clone();b[i]=candidates[j];checkNew(b);byte[] raw=raw(b);if(!Arrays.equals(raw,before)&&seen.add(hex(raw)))result.add(new Probe(names[j],raw));}
        return result;
    }
    static String guardFingerprint(Snapshot s){return hex(s.ctrl)+hex(s.gain)+hex(s.flags)+hex(s.fw);}
    static byte[] testBand(byte[] r){byte[] a=r.clone();Band b=edit(1000,-1,1);System.arraycopy(b.gf(),0,a,0,4);System.arraycopy(b.qt(),0,a,4,4);return a;}
    static void validateRaw(byte[] raw){if(raw.length!=40)throw new IllegalArgumentException("Invalid backup");
        for(int i=0;i<5;i++)if(!decode(Arrays.copyOfRange(raw,i*8,i*8+4),Arrays.copyOfRange(raw,i*8+4,i*8+8)).plausible())throw new IllegalArgumentException("Invalid backup band");}
}
