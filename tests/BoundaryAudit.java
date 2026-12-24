package com.bk.ew300dac;
import java.util.*;
public final class BoundaryAudit {
 static int count,fail;
 static void expect(String name,boolean yes,Runnable action){
   count++;boolean passed=true;
   try{action.run();}catch(IllegalArgumentException e){passed=false;}
   if(passed!=yes){fail++;System.out.println("GAP "+name+" expected "+(yes?"accept":"reject")+", observed "+(passed?"accept":"reject"));}
 }
 static Protocol.Band[] with(Protocol.Band a){Protocol.Band[] b=Presets.bands(0);b[0]=a;return b;}
 public static void main(String[] args){
  for(int hz:new int[]{19,20,21,11999,12000,12001})
   for(double db:new double[]{-12.1,-12,-11.9,0,2.9,3,3.1,Double.NaN,Double.POSITIVE_INFINITY})
    for(double q:new double[]{.199,.2,.201,4.999,5,5.001,Double.NaN}){
    boolean allow=hz>=20&&hz<=12000&&Double.isFinite(db)&&db>=-12&&db<=3&&Double.isFinite(q)&&q>=.2&&q<=5;
    expect("editor "+hz+" "+db+" "+q,allow,()->{Protocol.Band[] b=with(Protocol.edit(hz,db,q));Protocol.checkNew(b);byte[] raw=Protocol.raw(b);ProfileStore.check(raw);ProfileStore.importProfile(ProfileStore.exportProfile("Boundary",raw));});
   }
   for(int x=0;x<=30;x++)for(int y=0;y<=30;y++){
    final int u=x,v=y;
    expect("combined boost "+u+" "+v,u+v<=30,()->{Protocol.Band[] b=with(Protocol.edit(50,u/10d,1));b[1]=Protocol.edit(150,v/10d,1);Protocol.checkNew(b);});
   }
   int validated=count,normalFailures=fail;
   System.out.println("Normal editor/import limits: "+(validated-normalFailures)+"/"+validated+" passed");
   Protocol.Band[] forged={new Protocol.Band(19,0,1000,0,0),new Protocol.Band(12001,0,1000,0,0),new Protocol.Band(100,-121,1000,0,0),new Protocol.Band(100,0,199,0,0),new Protocol.Band(100,0,5001,0,0)};
   for(Protocol.Band b:forged){expect("direct checkNew bypass "+b.f+"/"+b.g+"/"+b.q,false,()->Protocol.checkNew(with(b)));expect("import rejects forged "+b.f+"/"+b.g+"/"+b.q,false,()->ProfileStore.check(Protocol.raw(with(b))));}
   for(int reg=0;reg<256;reg++){final int r=reg;expect("write register "+r,r>=0x26&&r<=0x2f,()->Protocol.write(r,new byte[4]));}
   System.out.println("Total: "+(count-fail)+"/"+count+" pass; "+fail+" defense-in-depth gaps.");
   System.out.println("No USB hardware connected; these are software tests only.");
   if(fail!=0)throw new AssertionError("Boundary failures: "+fail);
 }
}
