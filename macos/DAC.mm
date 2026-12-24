// EW300 protocol adapted from Tonal Android / Contour, Apache-2.0; see ../NOTICE.
#import <Foundation/Foundation.h>
#import <CoreAudio/CoreAudio.h>
#import <IOKit/hid/IOHIDManager.h>
#import <IOKit/hid/IOHIDKeys.h>
#include "DAC.h"
#include <array>
#include <vector>
#include <string>
#include <algorithm>
#include <cmath>
#include <stdexcept>
#include <cstring>
#include <unistd.h>

namespace {
using Bytes=std::vector<uint8_t>;
constexpr uint8_t description[]={0x05,0x0C,0x09,0x01,0xA1,0x01,0x85,0x01,0x15,0x00,0x25,0x01,0x75,0x01,0x95,0x02,0x09,0xE9,0x09,0xEA,0x81,0x02,0x95,0x04,0x09,0xCD,0x09,0xCF,0x09,0xB6,0x09,0xB5,0x81,0x02,0x95,0x02,0x81,0x01,0x06,0x01,0xFF,0x85,0x4B,0x75,0x08,0x95,0x0A,0x09,0x01,0x81,0x03,0x95,0x0A,0x09,0x02,0x91,0x02,0x85,0x54,0x75,0x08,0x95,0x0A,0x09,0x03,0x81,0x03,0x95,0x0A,0x09,0x04,0x91,0x02,0xC0};
static std::string inventoryJson="[]",snapshotJson="{}",error,proofIdentity;
static Bytes proof,readIdentityGuard;
static void require(bool cond,const char*s){if(!cond)throw std::runtime_error(s);}
static bool bandreg(int r){return r>=0x26&&r<=0x2f;}
static bool readable(int r){return bandreg(r)||r==0x24||r==0x66||r==0x01||r==0x04;}
int le(const Bytes &v,int i){return v.at(i)|(v.at(i+1)<<8);}
int gain(const Bytes &v,int i){return int16_t(le(v,i*8));}
void put(Bytes&v,int pos,int n){v.at(pos)=uint8_t(n);v.at(pos+1)=uint8_t(n>>8);}
bool plausible(const Bytes&v){if(v.size()!=40)return false;for(int i=0;i<5;i++){int p=i*8,f=le(v,p+2),g=gain(v,i),q=le(v,p+4),t=v[p+6];if(f<10||f>24000||g< -300||g>300||q<1||q>20000||(t!=0&&t!=3&&t!=4))return false;}return true;}
bool bounded(const Bytes&v){if(!plausible(v))return false;int sum=0;for(int i=0;i<5;i++){int p=i*8,g=gain(v,i);if(le(v,p+2)<20||le(v,p+2)>12000||g< -120||g>30||le(v,p+4)<200||le(v,p+4)>5000||v[p+6]||v[p+7])return false;sum+=std::max(0,g);}return sum<=30;}
Bytes frame(int r,int op,const Bytes &value=Bytes(4)){
 require((op==0x52&&readable(r))||(op==0x57&&bandreg(r)),"Register not allowlisted");
 require(value.size()==4,"Bad frame value");Bytes b={0x4b,uint8_t(r),0,0,0,uint8_t(op),0,value[0],value[1],value[2],value[3]};
 if(op==0x52&&r==0x24)b[7]=3;return b;
}
bool header(const Bytes&v,int r,int op){return v.size()==11&&v[0]==0x4b&&v[1]==r&&!v[2]&&!v[3]&&!v[4]&&v[5]==op&&!v[6];}
struct Snap{
 Bytes ctrl,g,flags,fw,raw;
 Bytes guard()const{Bytes a=ctrl;for(auto*v:{&g,&flags,&fw})a.insert(a.end(),v->begin(),v->end());return a;}
 Bytes fingerprint()const{Bytes a=guard();a.insert(a.end(),raw.begin(),raw.end());return a;}
 bool eligible()const{return ctrl.size()==4&&ctrl[0]<=3&&(ctrl[0]&1)&&g.size()==4&&int8_t(g[0])<=0&&int8_t(g[1])<=0&&fw.size()==4&&fw[0]=='1'&&fw[1]=='.'&&fw[2]=='0'&&fw[3]=='.'&&bounded(raw);}
};
NSNumber* num(IOHIDDeviceRef d,CFStringRef k){id p=(__bridge id)IOHIDDeviceGetProperty(d,k);return [p isKindOfClass:NSNumber.class]?p:nil;}
NSString* str(IOHIDDeviceRef d,CFStringRef k){id p=(__bridge id)IOHIDDeviceGetProperty(d,k);return [p isKindOfClass:NSString.class]?p:nil;}
bool matches(IOHIDDeviceRef d){
 id desc=(__bridge id)IOHIDDeviceGetProperty(d,CFSTR(kIOHIDReportDescriptorKey));
 return [num(d,CFSTR(kIOHIDVendorIDKey)) intValue]==0x31b2&&[num(d,CFSTR(kIOHIDProductIDKey)) intValue]==0x0111&&[num(d,CFSTR(kIOHIDVersionNumberKey)) intValue]==0x0101&&[str(d,CFSTR(kIOHIDProductKey)) isEqualToString:@"SIMGOT EW300 DSP"]&&[str(d,CFSTR(kIOHIDTransportKey)) isEqualToString:@"USB"]&&[desc isKindOfClass:NSData.class]&&[desc isEqualToData:[NSData dataWithBytes:description length:sizeof(description)]];
}
IOHIDDeviceRef find(){
 IOHIDManagerRef m=IOHIDManagerCreate(kCFAllocatorDefault,kIOHIDOptionsTypeNone);if(!m)return nullptr;
 NSDictionary *q=@{@kIOHIDVendorIDKey:@0x31b2,@kIOHIDProductIDKey:@0x0111};
 IOHIDManagerSetDeviceMatching(m,(__bridge CFDictionaryRef)q);
 CFSetRef set=IOHIDManagerCopyDevices(m);IOHIDDeviceRef found=nullptr;
 if(set){NSArray* a=[(__bridge NSSet*)set allObjects];for(id x in a){IOHIDDeviceRef d=(__bridge IOHIDDeviceRef)x;if(matches(d)){if(found){CFRelease(found);found=nullptr;break;}found=(IOHIDDeviceRef)CFRetain(d);}}CFRelease(set);}
 CFRelease(m);return found;
}
struct Link{
 IOHIDDeviceRef d=nullptr;uint8_t buffer[64]{};Bytes reply;int reg=-1,op=-1;bool opened=false,scheduled=false;std::string identity;
 static void callback(void* ctx,IOReturn result,void*,IOHIDReportType type,uint32_t id,uint8_t* data,CFIndex size){
   auto*self=(Link*)ctx;if(result||type!=kIOHIDReportTypeInput||id!=0x4b||!data||size<1||size>11)return;
   Bytes v(data,data+size);if(size==10)v.insert(v.begin(),0x4b);
   if(header(v,self->reg,self->op))self->reply=Bytes(v.begin()+7,v.end());
 }
 Link(){
  d=find();require(d,"No unique, matching EW300 DSP HID interface");
  try{
   NSString* serial=str(d,CFSTR(kIOHIDSerialNumberKey));require(serial.length>0,"No stable DAC identity");
   identity=serial.UTF8String;
   IOReturn r=IOHIDDeviceOpen(d,kIOHIDOptionsTypeNone);if(r!=kIOReturnSuccess)throw std::runtime_error("Cannot open DAC HID; check Input Monitoring permission or close other DAC tools");
   opened=true;IOHIDDeviceScheduleWithRunLoop(d,CFRunLoopGetCurrent(),kCFRunLoopDefaultMode);scheduled=true;
   IOHIDDeviceRegisterInputReportCallback(d,buffer,sizeof(buffer),callback,this);
  }catch(...){close();throw;}
 }
 ~Link(){close();}
 void close(){if(d){if(scheduled)IOHIDDeviceUnscheduleFromRunLoop(d,CFRunLoopGetCurrent(),kCFRunLoopDefaultMode);if(opened)IOHIDDeviceClose(d,kIOHIDOptionsTypeNone);CFRelease(d);d=nullptr;}}
 Bytes request(int r,int operation,Bytes value=Bytes(4),bool optional=false){
  reg=-1;op=-1;reply.clear();CFRunLoopRunInMode(kCFRunLoopDefaultMode,.020,false);
  auto packet=frame(r,operation,value);reg=r;op=operation;
  IOReturn ret=IOHIDDeviceSetReport(d,kIOHIDReportTypeOutput,0x4b,packet.data(),packet.size());
  require(ret==kIOReturnSuccess,"HID output report failed (DAC may have disconnected or permissions denied)");
  double deadline=CFAbsoluteTimeGetCurrent()+.7;
  while(reply.empty()&&CFAbsoluteTimeGetCurrent()<deadline)CFRunLoopRunInMode(kCFRunLoopDefaultMode,.025,true);
  reg=-1;op=-1;if(reply.empty()&&!optional){char msg[90];snprintf(msg,sizeof(msg),"No correlated HID response (register 0x%02X); check Input Monitoring",r);throw std::runtime_error(msg);}
  return reply;
 }
 Snap read(){
  Snap s;s.ctrl=request(0x24,0x52);
  for(int r=0x26;r<=0x2f;r++){Bytes v=request(r,0x52);s.raw.insert(s.raw.end(),v.begin(),v.end());}
  s.fw=request(0x04,0x52);s.g=request(0x66,0x52);s.flags=request(0x01,0x52);
  require(s.ctrl==request(0x24,0x52)&&s.ctrl[0]<=3&&plausible(s.raw),"Inconsistent hardware snapshot");
  return s;
 }
 void write(const Snap &before,const Bytes &to){
  require(before.eligible()&&bounded(to),"Safety limits or firmware guard failed");
  std::vector<int> order;
  for(int i=0;i<5;i++)if(gain(to,i)<gain(before.raw,i))order.push_back(0x26+i*2);
  for(int r=0x26;r<=0x2f;r++)if(std::find(order.begin(),order.end(),r)==order.end())order.push_back(r);
  for(int r:order){
   int i=(r-0x26)*4;Bytes old(before.raw.begin()+i,before.raw.begin()+i+4),v(to.begin()+i,to.begin()+i+4);
   if(old==v)continue;
   Bytes ack=request(r,0x57,v,true);require(ack.empty()||ack==Bytes({3,0,0,0}),"Unexpected hardware acknowledgement");
   usleep(30000);require(request(r,0x52)==v,"Register readback mismatch");
  }
  Snap back=read();require(back.guard()==before.guard()&&back.raw==to,"Full readback/guard verification failed");
 }
};
NSData* data(const Bytes &b){return [NSData dataWithBytes:b.data() length:b.size()];}
Bytes bytes(id obj){if(![obj isKindOfClass:NSData.class])return {};NSData* d=obj;const uint8_t*p=(const uint8_t*)d.bytes;return Bytes(p,p+d.length);}
NSString* backupPath(BOOL pending){
 NSString* root=[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/Tonal"];
 return [root stringByAppendingPathComponent:pending?@"dac-pending.plist":@"dac-original.plist"];
}
NSDictionary* load(BOOL pending){return [NSDictionary dictionaryWithContentsOfFile:backupPath(pending)];}
void save(BOOL pending,const Link&l,const Snap&s){
 NSString* path=backupPath(pending);
 if(!pending&&[[NSFileManager defaultManager] fileExistsAtPath:path])return;
 NSError *e=nil;require([[NSFileManager defaultManager] createDirectoryAtPath:path.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:&e],"Cannot create recovery store");
 NSDictionary* v=@{@"identity":[NSString stringWithUTF8String:l.identity.c_str()],@"guard":data(s.guard()),@"raw":data(s.raw)};
 require([v writeToFile:path atomically:YES],"Failed to persist recovery snapshot");
}
void clearPending(){NSError *e=nil;require([[NSFileManager defaultManager] removeItemAtPath:backupPath(YES) error:&e],"Verified write, but pending backup remains; recover before further writes");}
Bytes backed(NSDictionary* b,const Link&l,const Snap&s){require(b&&[b[@"identity"] isEqualToString:[NSString stringWithUTF8String:l.identity.c_str()]]&&bytes(b[@"guard"])==s.guard(),"Backup DAC identity or guard differs");Bytes v=bytes(b[@"raw"]);require(bounded(v),"Invalid backup");return v;}
bool proven(const Link&l,const Snap&s){return proofIdentity==l.identity&&proof==s.fingerprint();}
std::string json(id obj){NSData*d=[NSJSONSerialization dataWithJSONObject:obj options:0 error:nil];return d?std::string((const char*)d.bytes,d.length):"{}";}
void publish(const Link&l,const Snap&s){
 NSMutableArray* a=[NSMutableArray array];for(int i=0;i<5;i++){int p=i*8;[a addObject:@{@"id":@(i),@"frequency":@(le(s.raw,p+2)),@"gain":@(gain(s.raw,i)/10.0),@"q":@(le(s.raw,p+4)/1000.0)}];}
 NSMutableArray *orig=[NSMutableArray array];NSDictionary* ob=load(NO);Bytes ov=bytes(ob[@"raw"]);bool hasOriginal=ob&&[ob[@"identity"] isEqualToString:[NSString stringWithUTF8String:l.identity.c_str()]]&&bytes(ob[@"guard"])==s.guard()&&bounded(ov);
 if(hasOriginal)for(int i=0;i<5;i++){int p=i*8;[orig addObject:@{@"id":@(i),@"frequency":@(le(ov,p+2)),@"gain":@(gain(ov,i)/10.0),@"q":@(le(ov,p+4)/1000.0)}];}
 snapshotJson=json(@{@"bands":a,@"originalBands":orig,@"firmware":[[NSString alloc] initWithData:data(s.fw) encoding:NSASCIIStringEncoding]?:@"Unknown",@"eqOn":@((s.ctrl[0]&1)!=0),@"leftGain":@(int8_t(s.g[0])/2.0),@"rightGain":@(int8_t(s.g[1])/2.0),@"eligible":@(s.eligible()),@"verified":@(proven(l,s)),@"pending":@(load(YES)!=nil),@"original":@(hasOriginal)});
}
template<class F> bool run(F f){@autoreleasepool{error.clear();try{f();return true;}catch(const std::exception&e){error=e.what();proof.clear();proofIdentity.clear();return false;}}}
// A vendor-page link is discovery only: it must never qualify an EW300 write.
bool dawnPro2(NSString *name, NSString *maker){
 return [name caseInsensitiveCompare:@"DAWN PRO2"]==NSOrderedSame && [maker caseInsensitiveCompare:@"MOONDROP"]==NSOrderedSame && name.length>0 && maker.length>0;
}
// Dawn Pro 2 read protocol independently implemented using Moondrop Hub and
// MiyukiVigil/Hub_Moon (MIT) public protocol analysis. No networking or vendor code bundled.
constexpr uint8_t dawnDesc[]={0x05,0x0c,0x09,0x01,0xa1,0x01,0x85,0x03,0x15,0x00,0x25,0x03,0x75,0x01,0x95,0x02,0x09,0xe9,0x09,0xea,0x81,0x02,0x75,0x01,0x95,0x02,0x09,0xcd,0x09,0xcf,0x81,0x02,0x75,0x01,0x95,0x04,0x81,0x01,0x06,0x01,0xff,0x85,0x4b,0x75,0x08,0x95,0x3f,0x09,0x01,0x81,0x03,0x95,0x3f,0x09,0x02,0x91,0x02,0x85,0x54,0x75,0x08,0x95,0x3f,0x09,0x03,0x81,0x03,0x95,0x3f,0x09,0x04,0x91,0x02,0xc0};
std::string dawnJson="{}";
IOHIDDeviceRef findDawn(){
 IOHIDManagerRef manager=IOHIDManagerCreate(kCFAllocatorDefault,kIOHIDOptionsTypeNone);
 if(!manager)return nullptr;
 NSDictionary* query=@{@kIOHIDVendorIDKey:@0x35d8,@kIOHIDProductIDKey:@0x011d};
 IOHIDManagerSetDeviceMatching(manager,(__bridge CFDictionaryRef)query);
 CFSetRef set=IOHIDManagerCopyDevices(manager);IOHIDDeviceRef found=nullptr;
 if(set){for(id x in (__bridge NSSet*)set){
  auto d=(__bridge IOHIDDeviceRef)x;
  id desc=(__bridge id)IOHIDDeviceGetProperty(d,CFSTR(kIOHIDReportDescriptorKey));
  if(!dawnPro2(str(d,CFSTR(kIOHIDProductKey)),str(d,CFSTR(kIOHIDManufacturerKey))) ||
     ![str(d,CFSTR(kIOHIDTransportKey)) isEqualToString:@"USB"]||
     [num(d,CFSTR(kIOHIDVersionNumberKey)) intValue]!=1||
     ![desc isKindOfClass:NSData.class]||
     ![desc isEqualToData:[NSData dataWithBytes:dawnDesc length:sizeof(dawnDesc)]])continue;
  if(found){CFRelease(found);found=nullptr;break;}found=(IOHIDDeviceRef)CFRetain(d);
 }CFRelease(set);}
 CFRelease(manager);return found;
}
Bytes dawnFrame(int sub,int index=-1){
 require(sub==12||sub==15||sub==35||sub==3||sub==9||sub==0,"Dawn command not allowlisted");
 require((sub==9 && index>=0 && index<8)||(sub!=9&&index==-1),"Invalid Dawn band");
 Bytes f(64);f[0]=0x4b;f[1]=0x80;f[2]=sub;if(sub==9)f[5]=index;
 // Single read-only state word documented by Hub Moon for Dawn Pro 2 firmware 1.5.
 // No arbitrary address access, mode write, flash, or firmware operations.
 if(sub==0){f[3]=8;f[4]=0x8c;f[5]=0x64;f[6]=0x10;f[7]=0;}
 return f;
}
struct DawnReadLink{
 IOHIDDeviceRef dev=nullptr;bool opened=false,scheduled=false;uint8_t buffer[64]{};Bytes reply;int want=-1,index=-1;
 static void receive(void* context,IOReturn result,void*,IOHIDReportType type,uint32_t id,uint8_t* bytes,CFIndex len){
  auto*p=(DawnReadLink*)context;
  if(result||type!=kIOHIDReportTypeInput||id!=0x4b||!bytes||(len!=63&&len!=64))return;
  Bytes v(bytes,bytes+len);if(len==63)v.insert(v.begin(),0x4b);
  if(v[0]==0x4b&&v[1]==0x80&&v[2]==p->want&&(p->want!=9||v[5]==p->index)&&(p->want!=0||(v[3]==8&&v[4]==0x8c&&v[5]==0x64&&v[6]==0x10&&v[7]==0)))p->reply=std::move(v);
 }
 DawnReadLink(){
  dev=findDawn();require(dev,"Dawn Pro 2 exact USB HID identity not found");
  try{require(IOHIDDeviceOpen(dev,kIOHIDOptionsTypeNone)==kIOReturnSuccess,"Dawn HID open failed; close other DAC tools or check permission");
   opened=true;IOHIDDeviceScheduleWithRunLoop(dev,CFRunLoopGetCurrent(),kCFRunLoopDefaultMode);scheduled=true;
   IOHIDDeviceRegisterInputReportCallback(dev,buffer,sizeof(buffer),receive,this);
  }catch(...){close();throw;}
 }
 ~DawnReadLink(){close();}
 void close(){if(dev){if(scheduled)IOHIDDeviceUnscheduleFromRunLoop(dev,CFRunLoopGetCurrent(),kCFRunLoopDefaultMode);if(opened)IOHIDDeviceClose(dev,kIOHIDOptionsTypeNone);CFRelease(dev);dev=nullptr;}}
 Bytes ask(int sub,int i=-1){
  want=-1;reply.clear();CFRunLoopRunInMode(kCFRunLoopDefaultMode,.02,false);
  auto f=dawnFrame(sub,i);want=sub;index=i;
  require(IOHIDDeviceSetReport(dev,kIOHIDReportTypeOutput,0x4b,f.data(),f.size())==kIOReturnSuccess,"Dawn read request failed");
  double until=CFAbsoluteTimeGetCurrent()+.9;while(reply.empty()&&CFAbsoluteTimeGetCurrent()<until)CFRunLoopRunInMode(kCFRunLoopDefaultMode,.03,true);
  want=-1;require(reply.size()==64,"Dawn read timed out or response did not match");return reply;
 }
 void setPre(int raw){
  require(raw>=-24*256&&raw<=0,"Only non-positive Dawn pre-gain permitted");
  Bytes f(64);f[0]=0x4b;f[1]=1;f[2]=35;f[4]=uint8_t(raw);f[5]=uint8_t(raw>>8);
  require(IOHIDDeviceSetReport(dev,kIOHIDReportTypeOutput,0x4b,f.data(),f.size())==kIOReturnSuccess,"Dawn pre-gain transfer failed");
  usleep(40000);require(int16_t(le(ask(35),4))==raw,"Dawn pre-gain readback differs; recovery required");
 }
 void tune(int i,const Bytes& band){
  require(i>=0&&i<8&&band.size()==27,"Invalid Dawn band payload");
  Bytes f(64);f[0]=0x4b;f[1]=1;f[2]=9;f[5]=i;
  std::copy(band.begin(),band.end(),f.begin()+8);f[36]=7;
  require(IOHIDDeviceSetReport(dev,kIOHIDReportTypeOutput,0x4b,f.data(),f.size())==kIOReturnSuccess,"Dawn filter transfer failed");
  Bytes enable(64);enable[0]=0x4b;enable[1]=1;enable[2]=10;enable[3]=i;enable[5]=255;enable[6]=255;enable[7]=255;
  require(IOHIDDeviceSetReport(dev,kIOHIDReportTypeOutput,0x4b,enable.data(),enable.size())==kIOReturnSuccess,"Dawn filter activation failed");
  usleep(40000);auto r=ask(9,i);require(Bytes(r.begin()+8,r.begin()+35)==band,"Dawn filter readback differs; recovery required");
 }
};
struct DawnState{
 std::string serial,fw;int profile=0,pre=0,offset=0,physicalMode=-1;std::array<Bytes,8> bands;
 Bytes flat()const{Bytes b;for(auto&v:bands)b.insert(b.end(),v.begin(),v.end());return b;}
 bool sameIdentity(const DawnState&o)const{return serial==o.serial&&fw==o.fw&&profile==o.profile&&offset==o.offset;}
 bool sameGuard(const DawnState&o)const{return sameIdentity(o)&&pre==o.pre;}
};
std::string dawnProofSerial;
Bytes dawnProof;
Bytes dawnFingerprint(const DawnState&s){Bytes v=s.flat();v.push_back(s.profile);v.push_back(uint8_t(s.pre));v.push_back(uint8_t(s.pre>>8));v.push_back(uint8_t(s.offset));v.push_back(uint8_t(s.offset>>8));return v;}
int32_t signed32(const Bytes& v,int pos){uint32_t n=0;for(int i=0;i<4;i++)n|=uint32_t(v.at(pos+i))<<(8*i);return int32_t(n);}
// Preserve an existing vendor-configured, stable peaking filter even when its
// parameters exceed Tonal's narrower new-edit bounds. Restoration uses exact bytes.
bool restorableDawnBand(const Bytes&v){
 if(v.size()!=27||v[26]!=2||le(v,20)<20||le(v,20)>20000||le(v,22)<25||le(v,22)>5120||int16_t(le(v,24))< -18*256||int16_t(le(v,24))>12*256)return false;
 double a=-signed32(v,12)/1073741824.0,b=-signed32(v,16)/1073741824.0;
 return std::abs(b)<1 && 1+a+b>0 && 1-a+b>0 && signed32(v,0)!=0;
}
bool validDawnBand(const Bytes&v){
 return restorableDawnBand(v)&&le(v,22)>=64&&le(v,22)<=1280&&int16_t(le(v,24))>=-12*256&&int16_t(le(v,24))<=3*256;
}
Bytes makeDawnBand(double f,double g,double q){
 require(std::isfinite(f)&&std::isfinite(g)&&std::isfinite(q)&&f>=20&&f<=20000&&g>=-12&&g<=3&&q>=.25&&q<=5,"Dawn peak filter outside safe bounds");
 int fr=lround(f),gr=lround(g*256),qr=lround(q*256);f=fr;g=gr/256.0;q=qr/256.0;
 double a=pow(10,g/40),w=2*M_PI*f/96000,alpha=sin(w)/(2*q),a0=1+alpha/a;
 double coef[]={ (1+alpha*a)/a0,-2*cos(w)/a0,(1-alpha*a)/a0,2*cos(w)/a0,-(1-alpha/a)/a0 };
 Bytes v(27);for(int i=0;i<5;i++){double scaled=round(coef[i]*1073741824.0);require(scaled>=INT32_MIN&&scaled<=INT32_MAX,"Dawn Q2.30 coefficient overflow");uint32_t x=uint32_t(int32_t(scaled));for(int j=0;j<4;j++)v[4*i+j]=uint8_t(x>>(8*j));}
 put(v,20,fr);put(v,22,qr);put(v,24,gr);v[26]=2;require(validDawnBand(v),"Dawn quantized filter unstable");return v;
}
bool eligibleDawn(const DawnState&s){
 return !s.serial.empty()&&s.fw=="1.5"&&s.profile==9&&s.pre<=0&&s.pre>=-24*256&&s.offset<=0&&s.offset>=-24*256&&std::all_of(s.bands.begin(),s.bands.end(),restorableDawnBand);
}
bool targetDawn(const DawnState&s){double boost=0;for(auto&b:s.bands){if(!validDawnBand(b))return false;boost+=std::max(0,int(int16_t(le(b,24))))/256.0;}return boost<=std::min(3.0,-s.pre/256.0);}
NSString* dawnBackupPath(bool original=false){return [[NSHomeDirectory() stringByAppendingPathComponent:@"Library/Application Support/Tonal"] stringByAppendingPathComponent:original?@"dawn-original.plist":@"dawn-pending.plist"];}
NSDictionary* dawnPending(){return [NSDictionary dictionaryWithContentsOfFile:dawnBackupPath()];}
void saveDawn(const DawnState&s,bool original=false){
 NSString*path=dawnBackupPath(original);NSError*err=nil;
 if(original&&[[NSFileManager defaultManager] fileExistsAtPath:path])return;
 require(![[NSFileManager defaultManager] fileExistsAtPath:path],"Recover pending Dawn write first");
 require([[NSFileManager defaultManager] createDirectoryAtPath:path.stringByDeletingLastPathComponent withIntermediateDirectories:YES attributes:nil error:&err],"Cannot create Dawn recovery directory");
 NSDictionary* obj=@{@"serial":[NSString stringWithUTF8String:s.serial.c_str()],@"firmware":[NSString stringWithUTF8String:s.fw.c_str()],@"profile":@(s.profile),@"pre":@(s.pre),@"offset":@(s.offset),@"bands":data(s.flat())};
 require([obj writeToFile:path atomically:YES],"Cannot persist Dawn recovery");
}
void clearDawn(){NSError*err=nil;require([[NSFileManager defaultManager] removeItemAtPath:dawnBackupPath() error:&err],"Recovery file retained; check before another write");}
DawnState dawnRead(DawnReadLink&link){
 DawnState state;
 NSString* serial=str(link.dev,CFSTR(kIOHIDSerialNumberKey));if(serial.length)state.serial=serial.UTF8String;

 auto version=link.ask(12);auto end=std::find(version.begin()+4,version.end(),0);
 NSString* firmware=[[NSString alloc] initWithBytes:version.data()+4 length:(end-(version.begin()+4)) encoding:NSASCIIStringEncoding];
 require(firmware.length>0 && firmware.length<20,"Unrecognized Dawn firmware");
 auto profile=link.ask(15);auto pre=link.ask(35);auto offset=link.ask(3);
 state.fw=firmware.UTF8String;state.profile=profile[4];state.pre=int16_t(le(pre,4));state.offset=int16_t(le(offset,4));
 if(state.fw=="1.5"){
  try{auto m=link.ask(0);auto value=signed32(m,8);if(value>=0&&value<=9)state.physicalMode=value;}catch(...){state.physicalMode=-1;}
 }
 for(int i=0;i<8;i++){
  auto f=link.ask(9,i);int freq=le(f,28),q=le(f,30),g=int16_t(le(f,32)),type=f[34];
  require(type<=5 && freq<=24000 && q<=5120 && g>=-24*256&&g<=18*256 && (type==0||(freq>=10&&q>0)),"Unexpected Dawn band data");
  state.bands[i]=Bytes(f.begin()+8,f.begin()+35);
 }
 require(profile[4]==link.ask(15)[4]&&state.pre==int16_t(le(link.ask(35),4))&&state.offset==int16_t(le(link.ask(3),4)),"Dawn guard changed during read");
 return state;
}
void dawnPublish(const DawnState&s){
 NSMutableArray*bands=[NSMutableArray array];
 for(int i=0;i<8;i++){auto&v=s.bands[i];[bands addObject:@{@"id":@(i),@"frequency":@(le(v,20)),@"q":@(le(v,22)/256.0),@"gain":@(int16_t(le(v,24))/256.0),@"type":@(v[26])}];}
 dawnJson=json(@{@"firmware":[NSString stringWithUTF8String:s.fw.c_str()],@"profile":@(s.profile),@"physicalMode":@(s.physicalMode),@"preGain":@(s.pre/256.0),@"offset":@(s.offset/256.0),@"bands":bands,@"eligible":@(eligibleDawn(s)),@"verified":@(dawnProofSerial==s.serial&&dawnProof==dawnFingerprint(s)),@"pending":@([[NSFileManager defaultManager]fileExistsAtPath:dawnBackupPath()]),@"original":@([[NSFileManager defaultManager]fileExistsAtPath:dawnBackupPath(true)])});
}
void readDawn(){DawnReadLink l;dawnPublish(dawnRead(l));}
DawnState dawnWrite(DawnReadLink&l,const DawnState&from,const DawnState&to){
 require(from.sameIdentity(to)&&eligibleDawn(from)&&eligibleDawn(to),"Dawn identity, firmware, slot or gain guard failed");
 if(to.pre<from.pre)l.setPre(to.pre);
 // Lower pre-gain and filters first; only exact recovery can restore a previously higher pre-gain. No profile, volume or flash writes.
 std::vector<int>order;for(int i=0;i<8;i++)if(int16_t(le(to.bands[i],24))<int16_t(le(from.bands[i],24)))order.push_back(i);
 for(int i=0;i<8;i++)if(std::find(order.begin(),order.end(),i)==order.end())order.push_back(i);
 for(int i:order)if(from.bands[i]!=to.bands[i])l.tune(i,to.bands[i]);
 if(to.pre>from.pre)l.setPre(to.pre);
 DawnState result=dawnRead(l);require(result.sameGuard(to)&&result.flat()==to.flat()&&(from.physicalMode<0||result.physicalMode==from.physicalMode),"Full Dawn readback or physical mode did not verify; recover pending");return result;
}
DawnState restoreDawnTarget(const DawnState&s,bool original=false){
 NSDictionary*b=[NSDictionary dictionaryWithContentsOfFile:dawnBackupPath(original)];
 require(b&&[b[@"serial"] isEqualToString:[NSString stringWithUTF8String:s.serial.c_str()]]&&[b[@"firmware"] isEqualToString:[NSString stringWithUTF8String:s.fw.c_str()]]&&[b[@"profile"] intValue]==s.profile&&[b[@"pre"] intValue]>=s.pre&&[b[@"offset"] intValue]==s.offset,"Recovery identity or guard differs");
 Bytes v=bytes(b[@"bands"]);require(v.size()==216,"Invalid Dawn backup");DawnState target=s;target.pre=[b[@"pre"] intValue];
 for(int i=0;i<8;i++)target.bands[i]=Bytes(v.begin()+27*i,v.begin()+27*(i+1));
 require(eligibleDawn(target),"Unsafe Dawn recovery snapshot");return target;
}

AudioObjectPropertyAddress addr(AudioObjectPropertySelector x,AudioObjectPropertyScope scope=kAudioObjectPropertyScopeGlobal){return {x,scope,kAudioObjectPropertyElementMain};}
template<class T> bool get(AudioObjectID o,AudioObjectPropertySelector p,T&v){auto a=addr(p);UInt32 size=sizeof(T);return AudioObjectGetPropertyData(o,&a,0,nullptr,&size,&v)==noErr;}
}
extern "C" {
const char* dac_inventory(){
 @autoreleasepool{
 NSMutableArray* result=[NSMutableArray array];auto a=addr(kAudioHardwarePropertyDevices);UInt32 n=0;
 AudioObjectID def=0;get(kAudioObjectSystemObject,kAudioHardwarePropertyDefaultOutputDevice,def);
 IOHIDDeviceRef ew=find();bool match=ew!=nullptr;if(ew)CFRelease(ew);IOHIDDeviceRef md=findDawn();bool dawnMatched=md!=nullptr;if(md)CFRelease(md);
 if(AudioObjectGetPropertyDataSize(kAudioObjectSystemObject,&a,0,nullptr,&n)==noErr&&n>0){
 std::vector<AudioObjectID> ids(n/sizeof(AudioObjectID));if(AudioObjectGetPropertyData(kAudioObjectSystemObject,&a,0,nullptr,&n,ids.data())==noErr)for(auto id:ids){
  UInt32 t=0; if(!get(id,kAudioDevicePropertyTransportType,t)||t!=kAudioDeviceTransportTypeUSB)continue;
  auto stream=addr(kAudioDevicePropertyStreams,kAudioObjectPropertyScopeOutput);UInt32 count=0;if(AudioObjectGetPropertyDataSize(id,&stream,0,nullptr,&count)!=noErr||!count)continue;
  CFStringRef name=nullptr;double rate=0;if(!get(id,kAudioObjectPropertyName,name)||!name)continue;NSString*s=CFBridgingRelease(name);get(id,kAudioDevicePropertyNominalSampleRate,rate);
  CFStringRef vendor=nullptr;NSString* maker=@"";
  if(get(id,kAudioObjectPropertyManufacturer,vendor)&&vendor)maker=CFBridgingRelease(vendor);
  [result addObject:@{@"name":s,@"rate":@(rate),@"isDefault":@(id==def),@"supported":@(match&&[s isEqualToString:@"SIMGOT EW300 DSP"]),@"dawn":@(dawnMatched&&dawnPro2(s,maker))}];
 }}
 inventoryJson=json(result);return inventoryJson.c_str();
 }}
const char* dac_error(){return error.c_str();}
const char* dac_snapshot(){return snapshotJson.c_str();}
const char* dawn_snapshot(){return dawnJson.c_str();}
bool dawn_read(){dawnJson="{}";return run([]{readDawn();});}
bool dawn_test(){dawnJson="{}";dawnProof.clear();dawnProofSerial.clear();return run([]{
 DawnReadLink l;DawnState s=dawnRead(l);require(eligibleDawn(s),"Dawn baseline does not qualify for writes");require(s.physicalMode==9,"Dawn Custom EQ mode is not active; hold both volume buttons and re-read");DawnState target=s;
 // Reduce each positive band to zero for a safe, reversible test.
 for(int i=0;i<8;i++){auto&b=s.bands[i];if(int16_t(le(b,24))>0)target.bands[i]=makeDawnBand(le(b,20),0,std::clamp(le(b,22)/256.0,.25,5.0));}
 if(target.flat()==s.flat()){
  bool done=false;for(int i=0;i<8&&!done;i++){auto&b=s.bands[i];double g=int16_t(le(b,24))/256.0;if(g> -11&&le(b,22)>=64&&le(b,22)<=1280){target.bands[i]=makeDawnBand(le(b,20),g-1,le(b,22)/256.0);done=true;}}
  require(done,"No safe test attenuation available");
 }
 require(eligibleDawn(target),"Dawn test target is not restorable");for(auto&v:target.bands)require(int16_t(le(v,24))<=0,"Test must only reduce positive boost");saveDawn(s);saveDawn(s,true);
 DawnState changed=dawnWrite(l,s,target);DawnState restored=dawnWrite(l,changed,s);clearDawn();dawnProofSerial=s.serial;dawnProof=dawnFingerprint(s);dawnPublish(restored);
 });}
bool dawn_apply(const double*values,double pre){dawnJson="{}";return run([&]{
 DawnReadLink l;DawnState s=dawnRead(l);require(values&&eligibleDawn(s)&&dawnProofSerial==s.serial&&dawnProof==dawnFingerprint(s),"Run reversible Dawn test first");require(s.physicalMode==9,"Dawn Custom EQ mode is not active; hold both volume buttons and re-read");
 require(std::isfinite(pre)&&pre>=-24&&pre<=s.pre/256.0,"Draft pre-gain must not increase current gain");
 DawnState target=s;target.pre=lround(pre*256);for(int i=0;i<8;i++){auto&b=s.bands[i];double f=values[i*3],g=values[i*3+1],q=values[i*3+2];if(f==le(b,20)&&g==int16_t(le(b,24))/256.0&&q==le(b,22)/256.0)continue;target.bands[i]=makeDawnBand(f,g,q);}
 require(targetDawn(target),"Dawn positive boost exceeds pre-gain headroom or +3 dB cap");saveDawn(s);saveDawn(s,true);DawnState result=dawnWrite(l,s,target);clearDawn();dawnProof=dawnFingerprint(result);dawnPublish(result);
 });}
bool dawn_recover(){dawnJson="{}";dawnProof.clear();dawnProofSerial.clear();return run([]{
 DawnReadLink l;DawnState s=dawnRead(l);DawnState target=restoreDawnTarget(s);DawnState restored=dawnWrite(l,s,target);clearDawn();dawnPublish(restored);
 });}
bool dawn_restore_original(){dawnJson="{}";return run([]{
 DawnReadLink l;DawnState s=dawnRead(l);require(eligibleDawn(s)&&dawnProofSerial==s.serial&&dawnProof==dawnFingerprint(s),"Run Dawn reversible test first");
 DawnState target=restoreDawnTarget(s,true);saveDawn(s);DawnState restored=dawnWrite(l,s,target);clearDawn();dawnProof=dawnFingerprint(restored);dawnPublish(restored);
 });}
bool dac_read(){return run([]{Link l;Snap s=l.read();publish(l,s);});}
bool dac_test(){return run([]{
 require(!load(YES),"Pending recovery exists; restore before testing");
 Link l;Snap s=l.read();require(s.eligible(),"Baseline is outside conservative hardware limits; read only");
 save(NO,l,s);save(YES,l,s);Bytes target=s.raw;
 int newGain=gain(target,0)==-10?-20:-10;put(target,0,newGain);
 require(bounded(target),"Test target unsafe");
 l.write(s,target);Snap changed=l.read();l.write(changed,s.raw);Snap restored=l.read();require(restored.fingerprint()==s.fingerprint(),"Original not restored");
 clearPending();proofIdentity=l.identity;proof=restored.fingerprint();publish(l,restored);
 });}
bool dac_apply(const double *v){return run([&]{
 require(v&&!load(YES),"Pending recovery exists; restore before applying");
 Link l;Snap s=l.read();require(proven(l,s)&&s.eligible(),"Run reversible test against current snapshot first");
 Bytes target(40);
 for(int i=0;i<5;i++){double f=v[i*3],g=v[i*3+1],q=v[i*3+2];require(std::isfinite(f)&&std::isfinite(g)&&std::isfinite(q)&&f>=20&&f<=12000&&g>=-12&&g<=3&&q>=.2&&q<=5,"Hardware edit limit exceeded");put(target,i*8,lround(g*10));put(target,i*8+2,lround(f));put(target,i*8+4,lround(q*1000));}
 require(bounded(target),"Total positive hardware gain exceeds +3 dB");save(NO,l,s);save(YES,l,s);
 l.write(s,target);Snap back=l.read();clearPending();proof=back.fingerprint();publish(l,back);
 });}
bool dac_recover(){return run([]{Link l;Snap s=l.read();Bytes target=backed(load(YES),l,s);l.write(s,target);Snap back=l.read();clearPending();proof.clear();publish(l,back);});}
bool dac_restore_original(){return run([]{require(!load(YES),"Recover interrupted write first");Link l;Snap s=l.read();require(proven(l,s),"Test current snapshot before restoring original");Bytes target=backed(load(NO),l,s);save(YES,l,s);l.write(s,target);Snap back=l.read();clearPending();proof=back.fingerprint();publish(l,back);});}
bool dac_selftest(){try{auto wider=makeDawnBand(1000,-2,1);put(wider,24,-14*256);if(!restorableDawnBand(wider)||validDawnBand(wider))return false;if(!validDawnBand(makeDawnBand(1000,-2,1))||dawnFrame(9,7)[5]!=7||dawnFrame(0)[4]!=0x8c||dawnFrame(0)[1]!=0x80||!dawnPro2(@"DAWN PRO2",@"MOONDROP")||dawnPro2(@"DAWN PRO",@"MOONDROP")||dawnPro2(@"DAWN PRO2",@"Other")||dawnPro2(nil,nil))return false;Bytes v(40);for(int i=0;i<5;i++){put(v,i*8,0);put(v,i*8+2,1000);put(v,i*8+4,1000);}if(!bounded(v))return false;put(v,0,30);put(v,8,1);if(bounded(v))return false;auto r=frame(0x24,0x52);if(r[7]!=3||!header(r,0x24,0x52))return false;try{frame(0x66,0x57);return false;}catch(...){return true;}}catch(...){return false;}}
}
