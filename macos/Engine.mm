#import <Foundation/Foundation.h>
#import <CoreAudio/CoreAudio.h>
#import <CoreAudio/AudioHardwareTapping.h>
#import <CoreAudio/CATapDescription.h>
#import <AudioUnit/AudioUnit.h>
#include "Engine.h"
#include <atomic>
#include <cmath>
#include <cstdio>
#include <cstring>
#include <algorithm>
#include <array>
#include <vector>
#include <string>
#include <unistd.h>

namespace {
constexpr int N=10;
constexpr uint64_t CAP=16384;
struct Band{std::atomic<double> f{1000},g{0},q{1};};
Band bands[N];
std::atomic<uint64_t> revision{2},frames{0},underruns{0};
std::atomic<bool> bypass{false},matchLevel{true};
std::atomic<double> preamp{0},peak{0},inputPeak{0},deltaPeak{0},peakHeadroom{0},referenceAttenuation{0},liveReduction{0};
std::atomic<uint64_t> rendered{0};
std::atomic<uint64_t> head{0},tail{0};
std::array<float,CAP*2> ring;
struct Biquad{
 double b0=1,b1=0,b2=0,a1=0,a2=0,z1[2]{},z2[2]{};
 void configure(double f,double g,double q,double sr){
  f=std::clamp(f,20.0,std::min(20000.0,sr*0.45)); q=std::clamp(q,0.2,8.0); g=std::clamp(g,-12.0,6.0);
  if(std::abs(g)<1e-12){*this=Biquad{};return;}
  double a=pow(10,g/40),w=2*M_PI*f/sr,alpha=sin(w)/(2*q),a0=1+alpha/a;
  b0=(1+alpha*a)/a0;b1=-2*cos(w)/a0;b2=(1-alpha*a)/a0;a1=b1;a2=(1-alpha/a)/a0;
 }
 double process(double x,int ch){if(b0==1&&b1==0&&b2==0&&a1==0&&a2==0)return x;double y=b0*x+z1[ch];z1[ch]=b1*x-a1*y+z2[ch];z2[ch]=b2*x-a2*y;return y;}
};
Biquad filters[N],priorFilters[N],dryWeight[2],wetWeight[2];
double paramMix=1;bool flatRoute=true,priorFlat=true;
double priorGain=1,limiterGain=1;
bool haveSamples=false;
// BS.1770 K-weighting stage parameters; an online weighted-energy estimate,
// not an integrated LUFS meter or a true-peak meter.
void setupWeight(Biquad *w,double sr){
 w[0]=Biquad{};w[1]=Biquad{};
 double k=tan(M_PI*1681.974450955533/sr),q=.7071752369554196,vh=pow(10,3.999843853973347/20),vb=pow(vh,.4996667741545416),a=1+k/q+k*k;
 w[0].b0=(vh+vb*k/q+k*k)/a;w[0].b1=2*(k*k-vh)/a;w[0].b2=(vh-vb*k/q+k*k)/a;w[0].a1=2*(k*k-1)/a;w[0].a2=(1-k/q+k*k)/a;
 k=tan(M_PI*38.13547087602444/sr);q=.5003270373238773;a=1+k/q+k*k;
 w[1].b0=1;w[1].b1=-2;w[1].b2=1;w[1].a1=2*(k*k-1)/a;w[1].a2=(1-k/q+k*k)/a;
}
double energy(Biquad* w,double x,int ch){double v=w[1].process(w[0].process(x,ch),ch);return v*v;}
// A linked stereo sample-peak guard: preserve balance and release smoothly.
// No always-on normalization or hard-clipping of the processed signal.
double linkedGuard(double l,double r,double &state,double release){
 double p=std::max(std::abs(l),std::abs(r));
 double target=p>1.0?1.0/p:1.0;
 state=target<state?target:std::min(target,state+(1-state)*release);
 return state;
}

Biquad probeIn[3],probeOut[3];
double probeInEnergy[3]{},probeOutEnergy[3]{};
uint64_t probeFrames=0;
bool lastProbeDry=false,lastProbeMatch=true;
std::atomic<bool> toneValid{false};
std::atomic<double> bassDelta{0},trebleDelta{0};
void setupBandProbe(Biquad &b,double f,double sr){
 double w=2*M_PI*f/sr,alpha=sin(w)/(2*.82),a0=1+alpha;
 b=Biquad{};b.b0=alpha/a0;b.b1=0;b.b2=-alpha/a0;b.a1=-2*cos(w)/a0;b.a2=(1-alpha)/a0;
}
void resetToneMetrics(){
 probeFrames=0;for(int i=0;i<3;i++){probeInEnergy[i]=0;probeOutEnergy[i]=0;}
 toneValid=false;bassDelta=0;trebleDelta=0;
}
double relativeDelta(double inBand,double outBand,double inMid,double outMid){
 return 10*log10((outBand*inMid)/(inBand*outMid));
}

uint64_t applied=0;double gain=1,smoothedGain=1,fade=0,sampleRate=48000,wetEnergy=0,dryEnergy=0,dryMatch=1,wetMatch=1,compareMix=0;
AudioObjectID tap=0,aggregate=0,device=0;
AudioDeviceIOProcID proc=nullptr;
AudioUnit output=nullptr;
bool captureStarted=false,outputStarted=false,running=false;
char lastError[256]="",outputName[256]="";
AudioObjectPropertyAddress addr(AudioObjectPropertySelector s,AudioObjectPropertyScope scope=kAudioObjectPropertyScopeGlobal){return {s,scope,kAudioObjectPropertyElementMain};}
template<class T> OSStatus get(AudioObjectID object,AudioObjectPropertySelector selector,T &val,AudioObjectPropertyScope scope=kAudioObjectPropertyScopeGlobal){
 auto a=addr(selector,scope);UInt32 size=sizeof(T);return AudioObjectGetPropertyData(object,&a,0,nullptr,&size,&val);
}
AudioObjectID defaultDevice(){AudioObjectID x=0;get(kAudioObjectSystemObject,kAudioHardwarePropertyDefaultOutputDevice,x);return x;}
bool ok(OSStatus s,const char* what){if(s==noErr)return true;snprintf(lastError,sizeof(lastError),"%s (Core Audio %d)",what,(int)s);return false;}
bool validFloat(const AudioStreamBasicDescription &s){return s.mFormatID==kAudioFormatLinearPCM && (s.mFormatFlags&kAudioFormatFlagIsFloat) && s.mBitsPerChannel==32 && s.mChannelsPerFrame==2 && s.mSampleRate>=32000 && s.mSampleRate<=192000;}
double responseDb(const Biquad& b,double w){
 double c=cos(w),si=sin(w),c2=2*c*c-1,s2=2*si*c;
 double nr=b.b0+b.b1*c+b.b2*c2,ni=b.b1*si+b.b2*s2;
 double dr=1+b.a1*c+b.a2*c2,di=b.a1*si+b.a2*s2;
 return 10*log10(std::max(1e-20,(nr*nr+ni*ni)/std::max(1e-20,dr*dr+di*di)));
}
double combinedPeak(const std::array<Biquad,N>& f,double sr){
 double maximum=0;
 for(int i=0;i<=2048;i++){
   double hz=10*exp(log((sr*.499)/10)*i/2048.),w=2*M_PI*hz/sr,sum=0;
   for(const auto&b:f)sum+=responseDb(b,w);
   maximum=std::max(maximum,sum);
 }
 return maximum;
}
double protectionFor(const double *v,double sr){
 std::array<Biquad,N> f;for(int i=0;i<N;i++)f[i].configure(v[3*i],v[3*i+1],v[3*i+2],sr);
 double p=combinedPeak(f,sr);
 return p>0.01?p+0.35:0.0;
}
void refresh(){
 uint64_t r=revision.load(std::memory_order_acquire);
 if(r==applied||(r&1)||(applied!=0&&paramMix<1))return;
 std::array<double,N*3> v{};
 for(int i=0;i<N;i++){v[3*i]=bands[i].f.load();v[3*i+1]=bands[i].g.load();v[3*i+2]=bands[i].q.load();}
 double pa=preamp.load();
 if(revision.load(std::memory_order_acquire)!=r)return;
 priorFlat=flatRoute;priorGain=gain;for(int i=0;i<N;i++)priorFilters[i]=filters[i];
 flatRoute=std::abs(pa)<1e-12;
 for(int i=0;i<N;i++){
  filters[i]=Biquad{};filters[i].configure(v[3*i],v[3*i+1],v[3*i+2],sampleRate);flatRoute=flatRoute&&std::abs(v[3*i+1])<1e-12;
 }
 gain=pow(10,std::min(0.0,pa)/20.0);
 paramMix=applied!=0?0:1;
 if(applied==0){priorFlat=flatRoute;priorGain=gain;smoothedGain=gain;}

 resetToneMetrics();
 applied=r;
}
OSStatus capture(AudioObjectID,const AudioTimeStamp*,const AudioBufferList* in,const AudioTimeStamp*,AudioBufferList*,const AudioTimeStamp*,void*){
 if(!in||in->mNumberBuffers==0)return noErr;
 uint32_t n=0;const float *a=nullptr,*b=nullptr;bool interleaved=false;
 if(in->mNumberBuffers==1&&in->mBuffers[0].mNumberChannels==2&&in->mBuffers[0].mData){
  n=in->mBuffers[0].mDataByteSize/(2*sizeof(float));a=(const float*)in->mBuffers[0].mData;interleaved=true;
 }else if(in->mNumberBuffers==2&&in->mBuffers[0].mNumberChannels==1&&in->mBuffers[1].mNumberChannels==1&&in->mBuffers[0].mData&&in->mBuffers[1].mData){
  n=std::min(in->mBuffers[0].mDataByteSize,in->mBuffers[1].mDataByteSize)/sizeof(float);a=(const float*)in->mBuffers[0].mData;b=(const float*)in->mBuffers[1].mData;
 }else return noErr;
 uint64_t h=head.load(std::memory_order_relaxed),t=tail.load(std::memory_order_acquire);
 uint32_t count=(uint32_t)std::min<uint64_t>(n,CAP-(h-t));
 for(uint32_t i=0;i<count;i++){
  auto p=((h+i)%CAP)*2;
  ring[p]=interleaved?a[i*2]:a[i];ring[p+1]=interleaved?a[i*2+1]:b[i];
 }
 if(count<n)underruns.fetch_add(1,std::memory_order_relaxed);
 head.store(h+count,std::memory_order_release);frames.fetch_add(count,std::memory_order_relaxed);
 return noErr;
}
OSStatus render(void*,AudioUnitRenderActionFlags*,const AudioTimeStamp*,UInt32,UInt32 n,AudioBufferList* out){
 if(!out)return noErr;
 for(UInt32 i=0;i<out->mNumberBuffers;i++)if(out->mBuffers[i].mData)memset(out->mBuffers[i].mData,0,out->mBuffers[i].mDataByteSize);
 if(out->mNumberBuffers!=1||out->mBuffers[0].mNumberChannels!=2||!out->mBuffers[0].mData)return noErr;
 n=std::min(n,out->mBuffers[0].mDataByteSize/(UInt32)(2*sizeof(float)));
 float *o=(float*)out->mBuffers[0].mData;refresh();
 uint64_t t=tail.load(std::memory_order_relaxed),h=head.load(std::memory_order_acquire);
 // Bound latency after a stall. Capture only writes free slots; discard oldest on the consumer.
 if(h-t>4096){t=h-1024;underruns.fetch_add(1,std::memory_order_relaxed);fade=0;}
 auto available=std::min<uint64_t>(n,h-t);bool dry=bypass.load(std::memory_order_relaxed);double p=0,ip=0,dp=0;
 bool matching=matchLevel.load(std::memory_order_relaxed);
 if(dry!=lastProbeDry||matching!=lastProbeMatch){resetToneMetrics();lastProbeDry=dry;lastProbeMatch=matching;}
 double analysisAlpha=1.0/(sampleRate*0.65*2.0);

 double energyAlpha=1.0/(sampleRate*.65),smooth=1.0/(sampleRate*.30),compareStep=1.0/(sampleRate*.02),morphStep=1.0/(sampleRate*.03),release=1.0/(sampleRate*.12);
 double maxReduction=0;
 for(UInt32 i=0;i<n;i++){
   bool present=i<available;
   if(present && !haveSamples){fade=0;haveSamples=true;}
   if(!present){haveSamples=false;fade=0;continue;}
   paramMix=std::min(1.0,paramMix+morphStep);
   compareMix+=((dry?1.0:0.0)-compareMix)*compareStep;
   if(std::abs(compareMix-(dry?1.0:0.0))<1e-8)compareMix=dry?1:0;
   fade=std::min(1.0,fade+1.0/(sampleRate*.025));if(fade>1-1e-9)fade=1;
   double x[2],wet[2],inE=0,outE=0;
   for(int ch=0;ch<2;ch++){
    x[ch]=ring[((t+i)%CAP)*2+ch];if(!std::isfinite(x[ch]))x[ch]=0;ip=std::max(ip,std::abs(x[ch]));
    wet[ch]=x[ch]*gain;if(!flatRoute)for(auto&f:filters)wet[ch]=f.process(wet[ch],ch);
    if(paramMix<1){double prior=x[ch]*priorGain;if(!priorFlat)for(auto&f:priorFilters)prior=f.process(prior,ch);wet[ch]=(1-paramMix)*prior+paramMix*wet[ch];}
    if(!std::isfinite(wet[ch]))wet[ch]=0;
   }
   const bool unity=flatRoute&&paramMix>=1;
   const double limit=linkedGuard(wet[0],wet[1],limiterGain,release);
   // Flat: exact finite-sample pass-through after startup; no processing or attenuation.
   if(unity){wet[0]=x[0];wet[1]=x[1];limiterGain=1;}
   else{wet[0]*=limit;wet[1]*=limit;maxReduction=std::max(maxReduction,-20*log10(std::max(1e-9,limit)));}
   for(int ch=0;ch<2;ch++){inE+=energy(dryWeight,x[ch],ch);outE+=energy(wetWeight,wet[ch],ch);}
   dryEnergy+=(inE*.5-dryEnergy)*energyAlpha;wetEnergy+=(outE*.5-wetEnergy)*energyAlpha;
   double dTarget=1,wTarget=1;
   if(!unity&&matching&&dryEnergy>1e-8&&wetEnergy>1e-8){
      double ratio=std::sqrt(wetEnergy/dryEnergy);dTarget=std::clamp(ratio,.03,1.0);wTarget=std::clamp(1.0/ratio,.03,1.0);
   }
   if(unity || !matching){dryMatch=wetMatch=1;}else{dryMatch+=(dTarget-dryMatch)*smooth;wetMatch+=(wTarget-wetMatch)*smooth;}
   for(int ch=0;ch<2;ch++){
    double y=unity?x[ch]:((1-compareMix)*wet[ch]*wetMatch+compareMix*x[ch]*dryMatch);
    y*=fade;o[i*2+ch]=(float)y;p=std::max(p,std::abs(y));dp=std::max(dp,std::abs(y-x[ch]));
    for(int a=0;a<3;a++){
       double vin=probeIn[a].process(x[ch],ch),vout=probeOut[a].process(y,ch);
       probeInEnergy[a]+=(vin*vin-probeInEnergy[a])*analysisAlpha;
       probeOutEnergy[a]+=(vout*vout-probeOutEnergy[a])*analysisAlpha;
    }
   }
 }
 liveReduction.store(maxReduction,std::memory_order_relaxed);
 probeFrames+=available;
 bool valid=probeFrames>(uint64_t)(sampleRate*0.8);
 for(int a=0;a<3;a++)if(probeInEnergy[a]<1e-8||probeOutEnergy[a]<1e-8)valid=false;
 if(valid){
   double lo=relativeDelta(probeInEnergy[0],probeOutEnergy[0],probeInEnergy[1],probeOutEnergy[1]);
   double hi=relativeDelta(probeInEnergy[2],probeOutEnergy[2],probeInEnergy[1],probeOutEnergy[1]);
   if(std::isfinite(lo)&&std::isfinite(hi)){bassDelta.store(lo);trebleDelta.store(hi);}else valid=false;
 }
 toneValid.store(valid);
 if(available<n)underruns.fetch_add(1,std::memory_order_relaxed);
 tail.store(t+available,std::memory_order_release);peak.store(p,std::memory_order_relaxed);inputPeak.store(ip,std::memory_order_relaxed);deltaPeak.store(dp,std::memory_order_relaxed);rendered.fetch_add(available,std::memory_order_relaxed);referenceAttenuation.store(-20*log10(std::max(.03,dryMatch)),std::memory_order_relaxed);
 return noErr;
}
void shutdown(){
 running=false;
 if(captureStarted&&aggregate&&proc)AudioDeviceStop(aggregate,proc);captureStarted=false;
 if(proc&&aggregate)AudioDeviceDestroyIOProcID(aggregate,proc);proc=nullptr;
 if(aggregate)AudioHardwareDestroyAggregateDevice(aggregate);aggregate=0;
 if(tap)AudioHardwareDestroyProcessTap(tap);tap=0;
 if(output){if(outputStarted)AudioOutputUnitStop(output);AudioUnitUninitialize(output);AudioComponentInstanceDispose(output);output=nullptr;}outputStarted=false;
 device=0;peak=0;head=0;tail=0;liveReduction=0;resetToneMetrics();
}
bool connect(){
 shutdown();lastError[0]=0;
 @autoreleasepool {
 device=defaultDevice();if(!device){snprintf(lastError,sizeof(lastError),"No default stereo output");return false;}
 CFStringRef uid=nullptr; if(!ok(get(device,kAudioDevicePropertyDeviceUID,uid),"Read output UID")||!uid)return false;
 NSString *devUID=CFBridgingRelease(uid);
 double physicalRate=0;
 if(!ok(get(device,kAudioDevicePropertyNominalSampleRate,physicalRate),"Read output sample rate"))return false;
 AudioObjectID own=0;pid_t pid=getpid();auto p=addr(kAudioHardwarePropertyTranslatePIDToProcessObject);UInt32 size=sizeof(own);
 if(!ok(AudioObjectGetPropertyData(kAudioObjectSystemObject,&p,sizeof(pid),&pid,&size,&own),"Identify Tonal audio process")||own==0)return false;
 // Default output only: exclude ourselves to prevent feedback. Private tap does not read microphone.
 CATapDescription *desc=[[CATapDescription alloc] initExcludingProcesses:@[@(own)] andDeviceUID:devUID withStream:0];
 desc.name=@"Tonal";desc.privateTap=YES;desc.muteBehavior=CATapMutedWhenTapped;desc.UUID=[NSUUID UUID];
 if(!ok(AudioHardwareCreateProcessTap(desc,&tap),"Create system audio tap"))return false;
 AudioStreamBasicDescription fmt={};
 if(!ok(get(tap,kAudioTapPropertyFormat,fmt),"Read tap format"))return false;
 if(!validFloat(fmt)||std::abs(fmt.mSampleRate-physicalRate)>1){snprintf(lastError,sizeof(lastError),"Unsupported output format; stereo 32-bit float at a matched sample rate required");return false;}
 sampleRate=fmt.mSampleRate;
 // Broad-band probes center on bass, midrange, and treble, and inspect the actual render samples.
 double centers[3]={160,1000,6500};
 for(int i=0;i<3;i++){setupBandProbe(probeIn[i],centers[i],sampleRate);setupBandProbe(probeOut[i],centers[i],sampleRate);}
 resetToneMetrics();setupWeight(dryWeight,sampleRate);setupWeight(wetWeight,sampleRate);

 double v[N*3];for(int i=0;i<N;i++){v[3*i]=bands[i].f.load();v[3*i+1]=bands[i].g.load();v[3*i+2]=bands[i].q.load();}
 peakHeadroom=protectionFor(v,sampleRate);
 NSDictionary *d=@{@kAudioAggregateDeviceNameKey:@"Tonal private input",@kAudioAggregateDeviceUIDKey:[[NSUUID UUID] UUIDString],@kAudioAggregateDeviceIsPrivateKey:@YES,@kAudioAggregateDeviceTapListKey:@[@{@kAudioSubTapUIDKey:desc.UUID.UUIDString,@kAudioSubTapDriftCompensationKey:@YES}]};
 if(!ok(AudioHardwareCreateAggregateDevice((__bridge CFDictionaryRef)d,&aggregate),"Create private tap device"))return false;
 AudioComponentDescription cd={kAudioUnitType_Output,kAudioUnitSubType_HALOutput,kAudioUnitManufacturer_Apple,0,0};AudioComponent c=AudioComponentFindNext(nullptr,&cd);
 if(!c||!ok(AudioComponentInstanceNew(c,&output),"Create output unit"))return false;
 UInt32 yes=1,no=0;
 if(!ok(AudioUnitSetProperty(output,kAudioOutputUnitProperty_EnableIO,kAudioUnitScope_Output,0,&yes,sizeof(yes)),"Enable headphone output")||
 !ok(AudioUnitSetProperty(output,kAudioOutputUnitProperty_EnableIO,kAudioUnitScope_Input,1,&no,sizeof(no)),"Disable microphone input")||
 !ok(AudioUnitSetProperty(output,kAudioOutputUnitProperty_CurrentDevice,kAudioUnitScope_Global,0,&device,sizeof(device)),"Select headphone output"))return false;
 AudioStreamBasicDescription out={sampleRate,kAudioFormatLinearPCM,kAudioFormatFlagIsFloat|kAudioFormatFlagIsPacked,8,1,8,2,32,0};
 if(!ok(AudioUnitSetProperty(output,kAudioUnitProperty_StreamFormat,kAudioUnitScope_Input,0,&out,sizeof(out)),"Set stereo output format"))return false;
 AURenderCallbackStruct cb={render,nullptr};
 if(!ok(AudioUnitSetProperty(output,kAudioUnitProperty_SetRenderCallback,kAudioUnitScope_Input,0,&cb,sizeof(cb)),"Set render callback")||
 !ok(AudioUnitInitialize(output),"Initialize output"))return false;
 frames=0;rendered=0;underruns=0;peak=0;inputPeak=0;deltaPeak=0;head=0;tail=0;applied=0;fade=0;smoothedGain=pow(10,preamp.load()/20.0);gain=smoothedGain;paramMix=1;flatRoute=true;priorFlat=true;priorGain=1;limiterGain=1;liveReduction=0;haveSamples=false;wetEnergy=0;dryEnergy=0;wetMatch=1;dryMatch=1;compareMix=bypass.load()?1:0;referenceAttenuation=0;for(auto &f:filters)f=Biquad{};
 if(!ok(AudioDeviceCreateIOProcID(aggregate,capture,nullptr,&proc),"Configure tap callback"))return false;
 if(!ok(AudioOutputUnitStart(output),"Start headphone output"))return false;outputStarted=true;
 if(!ok(AudioDeviceStart(aggregate,proc),"Start system tap (check audio permission)"))return false;captureStarted=true;
 running=true;return true;
 }
}
}
extern "C" {
const char* tonal_output(){@autoreleasepool{AudioObjectID d=defaultDevice();CFStringRef n=nullptr;if(d&&get(d,kAudioObjectPropertyName,n)==noErr&&n){NSString *s=CFBridgingRelease(n);snprintf(outputName,sizeof(outputName),"%s",s.UTF8String);}else snprintf(outputName,sizeof(outputName),"No audio output");}return outputName;}
// Change the same default media-output property used by macOS Sound settings.
// Never set volume/mute, the sound-effects output, input device or DAC controls.
bool tonal_select_output(uint32_t selected,const char* expectedUID){
 @autoreleasepool{
  lastError[0]=0;AudioObjectID candidate=selected;
  if(!candidate||!expectedUID||!*expectedUID){snprintf(lastError,sizeof(lastError),"Invalid output selection");return false;}
  UInt32 alive=0;if(get(candidate,kAudioDevicePropertyDeviceIsAlive,alive)!=noErr||!alive){snprintf(lastError,sizeof(lastError),"Output disconnected");return false;}
  CFStringRef uid=nullptr;if(get(candidate,kAudioDevicePropertyDeviceUID,uid)!=noErr||!uid){snprintf(lastError,sizeof(lastError),"Output identity unavailable");return false;}
  NSString *liveUID=CFBridgingRelease(uid);
  if(![liveUID isEqualToString:[NSString stringWithUTF8String:expectedUID]]){snprintf(lastError,sizeof(lastError),"Output changed; refresh devices");return false;}
  auto stream=addr(kAudioDevicePropertyStreams,kAudioObjectPropertyScopeOutput);UInt32 n=0;
  if(AudioObjectGetPropertyDataSize(candidate,&stream,0,nullptr,&n)!=noErr||n==0){snprintf(lastError,sizeof(lastError),"Selected device has no output streams");return false;}
  if(candidate==defaultDevice())return true; // no property write for the current route
  if(running){snprintf(lastError,sizeof(lastError),"Stop EQ before changing output");return false;}
  auto property=addr(kAudioHardwarePropertyDefaultOutputDevice);Boolean settable=false;
  if(!ok(AudioObjectIsPropertySettable(kAudioObjectSystemObject,&property,&settable),"Check default output")||!settable){snprintf(lastError,sizeof(lastError),"macOS output selection is unavailable");return false;}
  if(!ok(AudioObjectSetPropertyData(kAudioObjectSystemObject,&property,0,nullptr,sizeof(candidate),&candidate),"Switch system output"))return false;
  for(int i=0;i<15;i++){if(defaultDevice()==candidate)return true;usleep(20000);}
  snprintf(lastError,sizeof(lastError),"macOS has not confirmed the output change; refresh devices");return false;
 }
}
const char* tonal_error(){return lastError;}
bool tonal_start(){if(connect())return true;shutdown();return false;}
void tonal_stop(){shutdown();}
bool tonal_route_valid(){double r=0;return running&&device==defaultDevice()&&get(device,kAudioDevicePropertyNominalSampleRate,r)==noErr&&std::abs(r-sampleRate)<1;}
double tonal_rate(){return sampleRate;}
uint64_t tonal_frames(){return frames.load();}
uint64_t tonal_underruns(){return underruns.load();}
void tonal_set_band(int i,double f,double g,double q){if(i<0||i>=N||!std::isfinite(f)||!std::isfinite(g)||!std::isfinite(q))return;revision.fetch_add(1,std::memory_order_acq_rel);bands[i].f=std::clamp(f,20.0,20000.0);bands[i].g=std::clamp(g,-12.0,6.0);bands[i].q=std::clamp(q,.2,8.0);double vals[N*3];for(int a=0;a<N;a++){vals[3*a]=bands[a].f;vals[3*a+1]=bands[a].g;vals[3*a+2]=bands[a].q;}peakHeadroom=protectionFor(vals,sampleRate);revision.fetch_add(1,std::memory_order_release);}
void tonal_set_bypass(bool b){bypass=b;}
void tonal_set_preamp(double d){if(std::isfinite(d)){revision.fetch_add(1,std::memory_order_acq_rel);preamp=std::clamp(d,-24.0,0.0);revision.fetch_add(1,std::memory_order_release);}}
double tonal_peak(){return peak.load();}
double tonal_input_peak(){return inputPeak.load();}
double tonal_delta_peak(){return deltaPeak.load();}
uint64_t tonal_rendered_frames(){return rendered.load();}
void tonal_set_profile(const double *v,double pa){
 if(!v||!std::isfinite(pa))return;
 for(int i=0;i<N*3;i++)if(!std::isfinite(v[i]))return;
 double protection=protectionFor(v,sampleRate);
 revision.fetch_add(1,std::memory_order_acq_rel);
 for(int i=0;i<N;i++){bands[i].f=std::clamp(v[3*i],20.,20000.);bands[i].g=std::clamp(v[3*i+1],-12.,6.);bands[i].q=std::clamp(v[3*i+2],.2,8.);}
 preamp=std::clamp(pa,-24.,0.);peakHeadroom=protection;
 revision.fetch_add(1,std::memory_order_release);
}
void tonal_set_match(bool b){matchLevel=b;}
double tonal_headroom(){return running?liveReduction.load():peakHeadroom.load();}
bool tonal_tone_valid(){return toneValid.load();}
double tonal_bass_delta(){return bassDelta.load();}
double tonal_treble_delta(){return trebleDelta.load();}
double tonal_reference_attenuation(){return referenceAttenuation.load();}
const char* tonal_outputs(){
 static std::string result="[]";
 @autoreleasepool {
  NSMutableArray *a=[NSMutableArray array];auto p=addr(kAudioHardwarePropertyDevices);UInt32 sz=0;
  if(AudioObjectGetPropertyDataSize(kAudioObjectSystemObject,&p,0,nullptr,&sz)==noErr&&sz>0){
   std::vector<AudioObjectID> ids(sz/sizeof(AudioObjectID));
   if(AudioObjectGetPropertyData(kAudioObjectSystemObject,&p,0,nullptr,&sz,ids.data())==noErr)for(auto id:ids){
    auto stream=addr(kAudioDevicePropertyStreams,kAudioObjectPropertyScopeOutput);UInt32 n=0;
    if(AudioObjectGetPropertyDataSize(id,&stream,0,nullptr,&n)!=noErr||!n)continue;
    CFStringRef name=nullptr;UInt32 type=0;double sr=0;
    if(get(id,kAudioObjectPropertyName,name)!=noErr||!name)continue;
    NSString *nsname=CFBridgingRelease(name);get(id,kAudioDevicePropertyTransportType,type);get(id,kAudioDevicePropertyNominalSampleRate,sr);
    CFStringRef uid=nullptr;NSString* stable=@"";if(get(id,kAudioDevicePropertyDeviceUID,uid)==noErr&&uid)stable=CFBridgingRelease(uid);
    NSString *transport=type==kAudioDeviceTransportTypeUSB?@"USB":type==kAudioDeviceTransportTypeBuiltIn?@"Built-in":(type==kAudioDeviceTransportTypeBluetooth||type==kAudioDeviceTransportTypeBluetoothLE)?@"Bluetooth":@"Audio";
    [a addObject:@{@"id":@(id),@"uid":stable,@"name":nsname,@"transport":transport,@"rate":@(sr),@"isDefault":@(id==defaultDevice())}];
   }
  }
  NSData *data=[NSJSONSerialization dataWithJSONObject:a options:0 error:nil];if(data)result=std::string((const char*)data.bytes,data.length);
 }
 return result.c_str();
}
bool tonal_selftest(){
 for(double sr:{44100.,48000.,96000.})for(double f:{20.,100.,1000.,10000.,20000.})for(double g:{-12.,0.,6.})for(double q:{.2,1.,8.}){
  Biquad x;x.configure(f,g,q,sr);for(int i=0;i<1000;i++){double v=x.process(i==0?0.1:0,0);if(!std::isfinite(v)||std::abs(v)>1)return false;}
 }
 std::array<Biquad,N> test;
 test[0].configure(100,6,2,48000);test[1].configure(8000,6,2,48000);
 double separated=combinedPeak(test,48000);if(separated<5.9||separated>6.3)return false;
 test[1].configure(100,6,2,48000);double stacked=combinedPeak(test,48000);if(stacked<11.9||stacked>12.01)return false;
 test[1].configure(100,-6,2,48000);if(combinedPeak(test,48000)>.01)return false;
 // Matching never increases either reference or processed signal.
 for(double ratio:{.1,.5,1.,2.,8.}){double a=std::clamp(ratio,.03,1.0),b=std::clamp(1/ratio,.03,1.0);if(a>1||b>1||std::abs(a-ratio*b)>1e-9)return false;}
 if(std::abs(relativeDelta(.1,.025,.2,.05))>1e-9)return false;
 if(std::abs(relativeDelta(.1,.05,.2,.05)-3.01029995664)>1e-6)return false;
 // Exact Float32 identity across channels, including transients near full scale.
 Biquad b;b.configure(1000,0,1,48000);
 for(float v:{-1.0f,-.97f,-.001f,0.f,.37f,.99f,1.f})if(b.process(v,0)!=v||b.process(v,1)!=v)return false;
 Biquad w[2];setupWeight(w,48000);if(std::abs(w[0].b0-1.53512485958697)>1e-7||std::abs(w[1].a1-(-1.99004745483398))>1e-7)return false;
 double state=1;if(linkedGuard(.5,-.25,state,.001)!=1)return false;
 double r=linkedGuard(2.,-1.,state,.001);if(std::abs(r-.5)>1e-12||std::abs(2*r-1)>1e-12||std::abs(-r+.5)>1e-12)return false;
 for(int i=0;i<1000;i++){double previous=state;r=linkedGuard(.1,.2,state,.01);if(r>1||r<previous)return false;}
 // Render callback in memory only: no tap, audio unit, output, or recording.
 sampleRate=48000;revision=2;applied=0;preamp=0;matchLevel=true;bypass=false;head=32;tail=0;fade=1;haveSamples=true;paramMix=1;gain=1;limiterGain=1;compareMix=0;
 for(auto&v:bands){v.f=1000;v.g=0;v.q=1;}
 setupWeight(dryWeight,sampleRate);setupWeight(wetWeight,sampleRate);
 float expected[64],actual[64]={};
 for(int i=0;i<64;i++){expected[i]=float((i*17%63)-31)/31;ring[i]=expected[i];}
 AudioBufferList list={1,{{2,sizeof(actual),actual}}};if(render(nullptr,nullptr,nullptr,0,32,&list)!=noErr)return false;
 for(int i=0;i<64;i++)if(actual[i]!=expected[i])return false;
 // At ordinary level a +3dB filter must not automatically attenuate everything.
 double params[N*3];for(int i=0;i<N;i++){params[3*i]=1000;params[3*i+1]=0;params[3*i+2]=1;}params[1]=3;
 if(protectionFor(params,48000)<3)return false;
 // Exercise the same callback with a low-level numeric input and a deliberately
 // high peak. These values are never routed to an audio device.
 auto renderCheck=[&](double amplitude,bool limiting)->bool{
  const int count=3072;std::vector<float> pcm(count*2);double inSq=0,outSq=0,maxAbs=0,maxStereoErr=0;
  head=count;tail=0;fade=1;haveSamples=true;applied=0;paramMix=1;gain=1;limiterGain=1;compareMix=0;matchLevel=false;
  for(int i=0;i<N;i++){bands[i].f=1000;bands[i].g=i==0?3:0;bands[i].q=1;}
  revision.fetch_add(2);setupWeight(dryWeight,sampleRate);setupWeight(wetWeight,sampleRate);
  for(int i=0;i<count;i++){float x=float(amplitude*sin(2*M_PI*1000*i/48000));ring[i*2]=x;ring[i*2+1]=x*.5f;}
  AudioBufferList list={1,{{2,UInt32(pcm.size()*sizeof(float)),pcm.data()}}};
  if(render(nullptr,nullptr,nullptr,0,count,&list)!=noErr)return false;
  for(int i=1536;i<count;i++){double x=ring[i*2],y=pcm[i*2];inSq+=x*x;outSq+=y*y;maxAbs=std::max(maxAbs,std::abs(y));maxStereoErr=std::max(maxStereoErr,std::abs(y*.5-pcm[i*2+1]));}
  double observed=10*log10(outSq/inSq);
  if(maxStereoErr>1e-6||maxAbs>1.000001)return false;
  if(limiting)return liveReduction.load()>1;
  return std::abs(observed-3)<.03 && liveReduction.load()<.00001;
 };
 if(!renderCheck(.2,false)||!renderCheck(.95,true))return false;
 printf("Processed render: +3 dB at ordinary level; linked peak protection at high level; stereo ratio preserved\n");
 printf("Transparent render: 64/64 near-full-scale samples bit-identical; stereo peak guard and K-weight checks passed\n");
 return true;
}
}
