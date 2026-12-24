package com.bk.ew300dac;

import android.hardware.usb.*;
import android.os.SystemClock;
import java.util.*;
import java.io.IOException;

/** Exact-device no-flash transport. Only vendor report 0x4B is used. Never claims USB audio interfaces. */
final class Hardware implements AutoCloseable {
    private final UsbDeviceConnection link;
    private final UsbInterface hid;
    private final UsbEndpoint in,out;
    final String identity;
    final boolean writeQualified;
    static boolean isTarget(UsbDevice d){return d!=null&&d.getVendorId()==Protocol.VID&&d.getProductId()==Protocol.PID&&Protocol.NAME.equals(d.getProductName());}
    static UsbDevice find(UsbManager m){UsbDevice found=null;if(m!=null)for(UsbDevice d:m.getDeviceList().values())if(isTarget(d)){if(found!=null)return null;found=d;}return found;}
    Hardware(UsbManager m,UsbDevice d)throws Exception{
        if(!isTarget(d)||!m.hasPermission(d))throw new IOException("EW300 USB permission or exact name missing");
        UsbInterface i=null;UsbEndpoint eIn=null,eOut=null;
        for(int n=0;n<d.getInterfaceCount();n++){UsbInterface x=d.getInterface(n);
            if(x.getId()==3&&x.getAlternateSetting()==0&&x.getInterfaceClass()==UsbConstants.USB_CLASS_HID&&x.getInterfaceSubclass()==0){
                if(i!=null)throw new IOException("Ambiguous HID interface");i=x;
            }}
        if(i==null)throw new IOException("Expected HID interface 3 not found");
        for(int j=0;j<i.getEndpointCount();j++){UsbEndpoint e=i.getEndpoint(j);
            if(e.getType()==UsbConstants.USB_ENDPOINT_XFER_INT&&e.getMaxPacketSize()==16){if(e.getAddress()==0x82)eIn=e;if(e.getAddress()==0x02)eOut=e;}}
        if(eIn==null||eOut==null||i.getEndpointCount()!=2)throw new IOException("Unexpected HID endpoint layout; no commands sent");
        UsbDeviceConnection c=m.openDevice(d);if(c==null)throw new IOException("Cannot open USB device");
        try{
            byte[] raw=c.getRawDescriptors();if(raw==null||raw.length<18||raw[0]!=18||raw[1]!=1)throw new IOException("No device descriptor");
            int bcd=Protocol.le(raw,12);
            if(!c.claimInterface(i,true))throw new IOException("Could not claim only HID interface");
            byte[] desc=new byte[Protocol.DESC.length];int n=c.controlTransfer(0x81,6,0x2200,3,desc,desc.length,1000);
            if(n!=desc.length||!Arrays.equals(desc,Protocol.DESC))throw new IOException("HID descriptor differs from tested EW300; no EQ commands sent");
            String serial;try{serial=c.getSerial();}catch(Exception e){serial=null;}
            identity=String.format(Locale.US,"31B2:0111/%04X/%s",bcd,serial==null?"no-serial":serial);
            writeQualified=bcd==0x0101;
            link=c;hid=i;in=eIn;out=eOut;
        }catch(Exception ex){try{c.releaseInterface(i);}catch(Exception ignored){}c.close();throw ex;}
    }
    private void drain()throws IOException{byte[] b=new byte[64];for(int i=0;i<16;i++){int n=link.bulkTransfer(in,b,b.length,5);if(n<=0)return;}throw new IOException("Uncontrolled HID traffic");}
    private byte[] request(byte[] packet,int reg,int op,boolean allowNoAck)throws Exception{
        drain();
        int sent=link.bulkTransfer(out,packet,packet.length,1000);
        if(sent!=packet.length)throw new IOException("Short HID send; register "+Integer.toHexString(reg));
        long end=SystemClock.elapsedRealtime()+500;
        byte[] b=new byte[64];
        while(SystemClock.elapsedRealtime()<end){
            int remaining=(int)Math.max(1,end-SystemClock.elapsedRealtime());
            int n=link.bulkTransfer(in,b,b.length,remaining);
            if(n<=0)break;
            if(Protocol.header(b,n,reg,op))return Protocol.value(b);
        }
        if(allowNoAck)return null;throw new IOException("No matching response at 0x"+Integer.toHexString(reg));
    }
    private byte[] read(int r)throws Exception{return request(Protocol.read(r),r,Protocol.READ,false);}
    Protocol.Snapshot snapshot()throws Exception{
        byte[] control=read(0x24),r=new byte[40];
        for(int reg=0x26;reg<=0x2f;reg++)System.arraycopy(read(reg),0,r,(reg-0x26)*4,4);
        byte[] fw=read(0x04),g=read(0x66),flags=read(0x01),finish=read(0x24);
        if(!Arrays.equals(control,finish))throw new IOException("EQ switch changed while reading");
        return new Protocol.Snapshot(control,g,flags,fw,r);
    }
    void checkWritable(Protocol.Snapshot s)throws Exception{
        if(!writeQualified||!s.firmware().startsWith("1.0."))throw new IOException("Firmware revision differs from reference; read only");
        if(!s.on())throw new IOException("Hardware EQ is off. This beta never changes the switch.");
        if(s.gain[0]>0||s.gain[1]>0)throw new IOException("Unexpected positive digital gain; no writes");
        for(int i=0;i<5;i++){Protocol.Band b=s.band(i);if(b.type!=0||b.reserved!=0)throw new IOException("Current non-peak/reserved values; read only");}
    }
    void writeNewRaw(byte[] target,Protocol.Snapshot before)throws Exception{Protocol.checkNewRaw(target);writeRaw(target,before);}
    void writeRaw(byte[] target,Protocol.Snapshot before)throws Exception{
        checkWritable(before);Protocol.validateRaw(target);
        for(int reg:Protocol.writeOrder(before.raw,target)){
            int i=(reg-0x26)*4;
            byte[] v=Arrays.copyOfRange(target,i,i+4);
            if(Arrays.equals(v,before.register(reg)))continue;
            // Strict allow-list in Protocol.write. A missing write ACK is followed by correlated readback.
            byte[] ack=request(Protocol.write(reg,v),reg,Protocol.WRITE,true);
            if(ack!=null&&!Arrays.equals(ack,new byte[]{3,0,0,0}))throw new IOException("Unexpected write acknowledgement at "+Integer.toHexString(reg));
            SystemClock.sleep(30);
            if(!Arrays.equals(read(reg),v))throw new IOException("Readback mismatch at "+Integer.toHexString(reg));
        }
        Protocol.Snapshot back=snapshot();
        if(!before.sameGuard(back)||!Arrays.equals(back.raw,target))throw new IOException("Full state verification failed");
    }
    @Override public void close(){try{link.releaseInterface(hid);}finally{link.close();}}
}
