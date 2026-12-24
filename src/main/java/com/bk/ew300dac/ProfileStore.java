package com.bk.ew300dac;
import java.nio.charset.StandardCharsets;
import java.util.*;

/** A bounded, versioned local-only profile library. Names and data are copied. */
final class ProfileStore {
    static final int LIMIT=30;
    static String name(String x){
        if(x==null)throw new IllegalArgumentException("Enter a name");
        x=x.trim();if(x.isEmpty()||x.codePointCount(0,x.length())>32||x.chars().anyMatch(c->Character.isISOControl(c)))throw new IllegalArgumentException("Use 1–32 visible characters");
        return x;
    }
    static void check(byte[] raw){
        Protocol.validateRaw(raw);Protocol.Band[] p=new Protocol.Band[5];
        for(int i=0;i<5;i++){Protocol.Band b=Protocol.decode(Arrays.copyOfRange(raw,i*8,i*8+4),Arrays.copyOfRange(raw,i*8+4,i*8+8));
            if(b.type!=0||b.reserved!=0||b.f<20||b.f>12000||b.g<-120||b.g>30||b.q<200||b.q>5000)throw new IllegalArgumentException("Profile exceeds supported edit limits");p[i]=b;}
        Protocol.checkNew(p);
    }
    static Map<String,byte[]> decode(String data){
        Map<String,byte[]> m=new TreeMap<>(String.CASE_INSENSITIVE_ORDER);
        if(data==null||data.isEmpty())return m;
        if(data.length()>12000||!data.startsWith("v1\n"))throw new IllegalArgumentException("Unrecognized profile library");
        for(String line:data.substring(3).split("\n")){
            if(line.isEmpty())continue;String[] p=line.split(":",-1);if(p.length!=2)throw new IllegalArgumentException("Bad profile data");
            String n=name(new String(Base64.getDecoder().decode(p[0]),StandardCharsets.UTF_8));
            byte[] raw=Protocol.hex(p[1]);check(raw);
            if(m.put(n,raw)!=null||m.size()>LIMIT)throw new IllegalArgumentException("Duplicate or too many profiles");
        }return m;
    }
    static String encode(Map<String,byte[]> m){
        if(m.size()>LIMIT)throw new IllegalArgumentException("Maximum "+LIMIT+" profiles");
        StringBuilder s=new StringBuilder("v1\n");Set<String> used=new TreeSet<>(String.CASE_INSENSITIVE_ORDER);
        for(Map.Entry<String,byte[]> e:m.entrySet()){String n=name(e.getKey());if(!used.add(n))throw new IllegalArgumentException("Duplicate name");check(e.getValue());
            s.append(Base64.getEncoder().encodeToString(n.getBytes(StandardCharsets.UTF_8))).append(':').append(Protocol.hex(e.getValue())).append('\n');}
        return s.toString();
    }
    static String exportProfile(String n,byte[] raw){
        Map<String,byte[]> single=new TreeMap<>();single.put(name(n),raw.clone());return "EW300-STUDIO\n"+encode(single);
    }
    static Map.Entry<String,byte[]> importProfile(String text){
        if(text==null||!text.trim().startsWith("EW300-STUDIO\n"))throw new IllegalArgumentException("Paste a Studio profile export");
        Map<String,byte[]> m=decode(text.trim().substring("EW300-STUDIO\n".length()));if(m.size()!=1)throw new IllegalArgumentException("Expected one profile");
        return m.entrySet().iterator().next();
    }
}
