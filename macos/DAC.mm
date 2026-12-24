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
AudioObjectPropertyAddress addr(AudioObjectPropertySelector x,AudioObjectPropertyScope scope=kAudioObjectPropertyScopeGlobal){return {x,scope,kAudioObjectPropertyElementMain};}
template<class T> bool get(AudioObjectID o,AudioObjectPropertySelector p,T&v){auto a=addr(p);UInt32 size=sizeof(T);return AudioObjectGetPropertyData(o,&a,0,nullptr,&size,&v)==noErr;}
}
extern "C" {
const char* dac_inventory(){
 @autoreleasepool{
 NSMutableArray* result=[NSMutableArray array];auto a=addr(kAudioHardwarePropertyDevices);UInt32 n=0;
 AudioObjectID def=0;get(kAudioObjectSystemObject,kAudioHardwarePropertyDefaultOutputDevice,def);
 IOHIDDeviceRef ew=find();bool match=ew!=nullptr;if(ew)CFRelease(ew);
 if(AudioObjectGetPropertyDataSize(kAudioObjectSystemObject,&a,0,nullptr,&n)==noErr&&n>0){
 std::vector<AudioObjectID> ids(n/sizeof(AudioObjectID));if(AudioObjectGetPropertyData(kAudioObjectSystemObject,&a,0,nullptr,&n,ids.data())==noErr)for(auto id:ids){
  UInt32 t=0; if(!get(id,kAudioDevicePropertyTransportType,t)||t!=kAudioDeviceTransportTypeUSB)continue;
  auto stream=addr(kAudioDevicePropertyStreams,kAudioObjectPropertyScopeOutput);UInt32 count=0;if(AudioObjectGetPropertyDataSize(id,&stream,0,nullptr,&count)!=noErr||!count)continue;
  CFStringRef name=nullptr;double rate=0;if(!get(id,kAudioObjectPropertyName,name)||!name)continue;NSString*s=CFBridgingRelease(name);get(id,kAudioDevicePropertyNominalSampleRate,rate);
  [result addObject:@{@"name":s,@"rate":@(rate),@"isDefault":@(id==def),@"supported":@(match&&[s isEqualToString:@"SIMGOT EW300 DSP"])}];
 }}
 inventoryJson=json(result);return inventoryJson.c_str();
 }}
const char* dac_error(){return error.c_str();}
const char* dac_snapshot(){return snapshotJson.c_str();}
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
bool dac_selftest(){try{Bytes v(40);for(int i=0;i<5;i++){put(v,i*8,0);put(v,i*8+2,1000);put(v,i*8+4,1000);}if(!bounded(v))return false;put(v,0,30);put(v,8,1);if(bounded(v))return false;auto r=frame(0x24,0x52);if(r[7]!=3||!header(r,0x24,0x52))return false;try{frame(0x66,0x57);return false;}catch(...){return true;}}catch(...){return false;}}
}
