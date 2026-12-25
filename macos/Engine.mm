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
#include <sys/sysctl.h>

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
// Transport instrumentation: all mutable data shared with realtime threads is atomic.
// Only the owning capture/render callback writes its timestamp tracker.
enum class TransportFault : uint32_t { none=0, captureFormat=1, renderFormat=2, overflow=3, starvation=4, backlog=5, nonfinite=6 };
std::atomic<uint32_t> faultCode{0};
std::atomic<uint64_t> captureCalls{0},renderCalls{0},startupSilence{0},missingFrames{0},rejectedFrames{0},overflowEvents{0},starvationEvents{0},backlogEvents{0},formatEvents{0},captureClockJumps{0},renderClockJumps{0},maxQueue{0},minQueue{UINT64_MAX},lastCaptureHostTime{0},lastRenderHostTime{0};
std::atomic<bool> primed{false},referenceOnly{false},singleClock{false};
uint64_t prefillFrames=256,backlogLimit=2048;
struct ClockTracker {bool valid=false;double next=0;};
ClockTracker captureClock,renderClock;
static_assert(std::atomic<uint64_t>::is_always_lock_free, "realtime counters must be lock-free");
static_assert(std::atomic<uint32_t>::is_always_lock_free, "realtime faults must be lock-free");
void latchFault(TransportFault f){
 uint32_t expected=0;
 faultCode.compare_exchange_strong(expected,static_cast<uint32_t>(f),std::memory_order_relaxed);
}
void observeMax(std::atomic<uint64_t>& v,uint64_t n){auto old=v.load(std::memory_order_relaxed); while(n>old&&!v.compare_exchange_weak(old,n,std::memory_order_relaxed)){} }
void observeMin(std::atomic<uint64_t>& v,uint64_t n){auto old=v.load(std::memory_order_relaxed); while(n<old&&!v.compare_exchange_weak(old,n,std::memory_order_relaxed)){} }
void observeClock(ClockTracker &clock,const AudioTimeStamp *stamp,uint32_t n,std::atomic<uint64_t>& jumps,std::atomic<uint64_t>& host){
 if(!stamp)return;
 if(stamp->mFlags&kAudioTimeStampHostTimeValid)host.store(stamp->mHostTime,std::memory_order_relaxed);
 if(!(stamp->mFlags&kAudioTimeStampSampleTimeValid)||!std::isfinite(stamp->mSampleTime)){clock.valid=false;return;}
 if(clock.valid&&std::abs(stamp->mSampleTime-clock.next)>1.0)jumps.fetch_add(1,std::memory_order_relaxed);
 clock.next=stamp->mSampleTime+n;clock.valid=true;
}
// Reset only when callbacks are stopped (or in an in-memory test).
void resetTransport(uint32_t captureBlock,uint32_t renderBlock,bool reference){
 uint64_t block=std::max<uint64_t>(64,std::max(captureBlock,renderBlock));
 prefillFrames=std::max<uint64_t>(256,std::min<uint64_t>(CAP/4,2*block));
 backlogLimit=std::min<uint64_t>(CAP-1,std::max<uint64_t>(2048,prefillFrames+6*block));
 head=0;tail=0;faultCode=0;primed=false;referenceOnly=reference;singleClock=false;
 captureCalls=0;renderCalls=0;startupSilence=0;missingFrames=0;rejectedFrames=0;overflowEvents=0;starvationEvents=0;backlogEvents=0;formatEvents=0;captureClockJumps=0;renderClockJumps=0;maxQueue=0;minQueue=UINT64_MAX;lastCaptureHostTime=0;lastRenderHostTime=0;captureClock={};renderClock={};
}
const char* faultText(uint32_t code){
 switch(static_cast<TransportFault>(code)){
 case TransportFault::captureFormat:return "Unexpected capture buffer layout";
 case TransportFault::renderFormat:return "Unexpected render buffer layout";
 case TransportFault::overflow:return "Transport overflow";
 case TransportFault::starvation:return "Transport starvation after startup";
 case TransportFault::backlog:return "Transport latency backlog";
 case TransportFault::nonfinite:return "Non-finite sample";
 default:return "No transport fault";
 }
}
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
bool nativeComparing=false;
uint64_t lastObservedClockJumps=0;unsigned clockJumpStreak=0;
AudioObjectID nativeDevice=0;double nativeRate=0;
std::atomic<double> speakerFixedCut{0};
bool speakerEligibleDevice(AudioObjectID d);
char lastError[256]="",outputName[256]="";
AudioObjectPropertyAddress addr(AudioObjectPropertySelector s,AudioObjectPropertyScope scope=kAudioObjectPropertyScopeGlobal){return {s,scope,kAudioObjectPropertyElementMain};}
template<class T> OSStatus get(AudioObjectID object,AudioObjectPropertySelector selector,T &val,AudioObjectPropertyScope scope=kAudioObjectPropertyScopeGlobal){
 auto a=addr(selector,scope);UInt32 size=sizeof(T);return AudioObjectGetPropertyData(object,&a,0,nullptr,&size,&val);
}
AudioObjectID defaultDevice(){AudioObjectID x=0;get(kAudioObjectSystemObject,kAudioHardwarePropertyDefaultOutputDevice,x);return x;}
bool speakerEligibleDevice(AudioObjectID d){
 @autoreleasepool {
 char model[64]={};size_t len=sizeof(model);UInt32 type=0;CFStringRef name=nullptr;
 if(!d||sysctlbyname("hw.model",model,&len,nullptr,0)||strcmp(model,"Mac14,2")||get(d,kAudioDevicePropertyTransportType,type)!=noErr||type!=kAudioDeviceTransportTypeBuiltIn||get(d,kAudioObjectPropertyName,name)!=noErr||!name)return false;
 NSString *label=CFBridgingRelease(name);
 return [label localizedCaseInsensitiveContainsString:@"speaker"];
 }
}

bool ok(OSStatus s,const char* what){if(s==noErr)return true;snprintf(lastError,sizeof(lastError),"%s (Core Audio %d)",what,(int)s);return false;}
bool validFloat(const AudioStreamBasicDescription &s){return s.mFormatID==kAudioFormatLinearPCM && (s.mFormatFlags&kAudioFormatFlagIsFloat) && s.mBitsPerChannel==32 && s.mChannelsPerFrame==2 && s.mSampleRate>=32000 && s.mSampleRate<=192000;}
double responseDb(const Biquad& b,double c,double si,double c2,double s2){
 double nr=b.b0+b.b1*c+b.b2*c2,ni=b.b1*si+b.b2*s2;
 double dr=1+b.a1*c+b.a2*c2,di=b.a1*si+b.a2*s2;
 return 10*log10(std::max(1e-20,(nr*nr+ni*ni)/std::max(1e-20,dr*dr+di*di)));
}
double combinedPeak(const std::array<Biquad,N>& f,double sr){
 std::array<const Biquad*,N> active{};int count=0;
 for(const auto&b:f)if(b.b0!=1||b.b1!=0||b.b2!=0||b.a1!=0||b.a2!=0)active[count++]=&b;
 if(!count)return 0;
 double maximum=0,step=std::exp(std::log((sr*.499)/10)/2048.),hz=10;
 for(int i=0;i<=2048;i++,hz*=step){
  double w=2*M_PI*hz/sr,c=cos(w),si=sin(w),c2=2*c*c-1,s2=2*si*c,sum=0;
  for(int j=0;j<count;j++)sum+=responseDb(*active[j],c,si,c2,s2);
  maximum=std::max(maximum,sum);
 }
 return maximum;
}
void boundSpeakerProfile(double *v){
 double positive=0;
 for(int i=0;i<N;i++){
  double &f=v[3*i],&g=v[3*i+1],&q=v[3*i+2];
  f=std::clamp(f,20.,20000.);g=std::clamp(g,-8.,1.5);q=std::clamp(q,.3,3.);
  if(f<120&&g>0)g=0;
  positive+=std::max(0.,g);
 }
 if(positive>2.)for(int i=0;i<N;i++)if(v[3*i+1]>0)v[3*i+1]*=2./positive;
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
 double fixedCut=0;
 if(singleClock.load(std::memory_order_relaxed)&&!referenceOnly.load(std::memory_order_relaxed)){
  boundSpeakerProfile(v.data());
  // M2 speaker: no unconditional fixed cut. Peak guard handles actual overload.
 }
 speakerFixedCut.store(fixedCut,std::memory_order_relaxed);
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
OSStatus capture(AudioObjectID,const AudioTimeStamp*,const AudioBufferList* in,const AudioTimeStamp* inputTime,AudioBufferList*,const AudioTimeStamp*,void*){
 captureCalls.fetch_add(1,std::memory_order_relaxed);
 if(faultCode.load(std::memory_order_relaxed))return noErr;
 if(!in||in->mNumberBuffers==0){formatEvents.fetch_add(1,std::memory_order_relaxed);latchFault(TransportFault::captureFormat);return noErr;}
 uint32_t n=0;const float *a=nullptr,*b=nullptr;bool interleaved=false;
 if(in->mNumberBuffers==1&&in->mBuffers[0].mNumberChannels==2&&in->mBuffers[0].mData&&in->mBuffers[0].mDataByteSize%8==0){
  n=in->mBuffers[0].mDataByteSize/(2*sizeof(float));a=(const float*)in->mBuffers[0].mData;interleaved=true;
 }else if(in->mNumberBuffers==2&&in->mBuffers[0].mNumberChannels==1&&in->mBuffers[1].mNumberChannels==1&&in->mBuffers[0].mData&&in->mBuffers[1].mData&&in->mBuffers[0].mDataByteSize==in->mBuffers[1].mDataByteSize&&in->mBuffers[0].mDataByteSize%4==0){
  n=in->mBuffers[0].mDataByteSize/sizeof(float);a=(const float*)in->mBuffers[0].mData;b=(const float*)in->mBuffers[1].mData;
 }else{formatEvents.fetch_add(1,std::memory_order_relaxed);latchFault(TransportFault::captureFormat);return noErr;}
 if(!n)return noErr;
 observeClock(captureClock,inputTime,n,captureClockJumps,lastCaptureHostTime);
 uint64_t h=head.load(std::memory_order_relaxed),t=tail.load(std::memory_order_acquire);
 if(h-t>CAP||n>CAP-(h-t)){
  overflowEvents.fetch_add(1,std::memory_order_relaxed);rejectedFrames.fetch_add(n,std::memory_order_relaxed);latchFault(TransportFault::overflow);return noErr;
 }
 for(uint32_t i=0;i<n;i++){
  auto p=((h+i)%CAP)*2;float l=interleaved?a[i*2]:a[i],r=interleaved?a[i*2+1]:b[i];
  if(!std::isfinite(l)||!std::isfinite(r)){rejectedFrames.fetch_add(n,std::memory_order_relaxed);latchFault(TransportFault::nonfinite);return noErr;}
  ring[p]=l; ring[p+1]=r;
 }
 head.store(h+n,std::memory_order_release);frames.fetch_add(n,std::memory_order_relaxed);
 observeMax(maxQueue,h+n-t);
 return noErr;
}
OSStatus render(void*,AudioUnitRenderActionFlags*,const AudioTimeStamp* outputTime,UInt32,UInt32 n,AudioBufferList* out){
 renderCalls.fetch_add(1,std::memory_order_relaxed);
 if(!out){formatEvents.fetch_add(1,std::memory_order_relaxed);latchFault(TransportFault::renderFormat);return noErr;}
 for(UInt32 i=0;i<out->mNumberBuffers;i++)if(out->mBuffers[i].mData)memset(out->mBuffers[i].mData,0,out->mBuffers[i].mDataByteSize);
 if(out->mNumberBuffers!=1||out->mBuffers[0].mNumberChannels!=2||!out->mBuffers[0].mData||uint64_t(n)*8>out->mBuffers[0].mDataByteSize){
  formatEvents.fetch_add(1,std::memory_order_relaxed);latchFault(TransportFault::renderFormat);return noErr;
 }
 if(!n||faultCode.load(std::memory_order_relaxed))return noErr;
 observeClock(renderClock,outputTime,n,renderClockJumps,lastRenderHostTime);
 float *o=(float*)out->mBuffers[0].mData;
 uint64_t t=tail.load(std::memory_order_relaxed),h=head.load(std::memory_order_acquire),queued=h-t;
 observeMax(maxQueue,queued);
 if(!primed.load(std::memory_order_relaxed)){
  if(queued<std::max<uint64_t>(n,prefillFrames)){startupSilence.fetch_add(n,std::memory_order_relaxed);return noErr;}
  primed.store(true,std::memory_order_relaxed);
 }
 if(queued>backlogLimit){backlogEvents.fetch_add(1,std::memory_order_relaxed);latchFault(TransportFault::backlog);return noErr;}
 if(queued<n){starvationEvents.fetch_add(1,std::memory_order_relaxed);missingFrames.fetch_add(n-queued,std::memory_order_relaxed);underruns.fetch_add(1,std::memory_order_relaxed);latchFault(TransportFault::starvation);return noErr;}
 observeMin(minQueue,queued-n);
 // Exact finite-sample reference: no EQ, fades, gain matching or limiter. Startup
 // is separated from steady state. All samples are copied in FIFO order.
 if(referenceOnly.load(std::memory_order_relaxed)){
  double maxP=0;
  for(uint32_t i=0;i<n;i++){auto j=((t+i)%CAP)*2;float l=ring[j],r=ring[j+1];o[2*i]=l;o[2*i+1]=r;maxP=std::max(maxP,std::max(std::abs(double(l)),std::abs(double(r))));}
  tail.store(t+n,std::memory_order_release);rendered.fetch_add(n,std::memory_order_relaxed);peak.store(maxP,std::memory_order_relaxed);inputPeak.store(maxP,std::memory_order_relaxed);deltaPeak.store(0,std::memory_order_relaxed);return noErr;
 }
 refresh();
 auto available=uint64_t(n);bool dry=bypass.load(std::memory_order_relaxed);double p=0,ip=0,dp=0;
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
OSStatus captureLegacy(AudioObjectID,const AudioTimeStamp*,const AudioBufferList* in,const AudioTimeStamp*,AudioBufferList*,const AudioTimeStamp*,void*){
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
OSStatus renderLegacy(void*,AudioUnitRenderActionFlags*,const AudioTimeStamp*,UInt32,UInt32 n,AudioBufferList* out){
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

// Direct duplex reference: same callback receives tap PCM and writes the
// physical output of the private aggregate. No user-space replay queue.
struct StereoView {float *a=nullptr,*b=nullptr;uint32_t n=0;bool interleaved=false;};
bool stereoView(const AudioBufferList* list,StereoView &v){
 if(!list)return false;
 if(list->mNumberBuffers==1&&list->mBuffers[0].mNumberChannels==2&&list->mBuffers[0].mData&&list->mBuffers[0].mDataByteSize%8==0){
  v.a=(float*)list->mBuffers[0].mData;v.n=list->mBuffers[0].mDataByteSize/8;v.interleaved=true;return true;
 }
 if(list->mNumberBuffers==2&&list->mBuffers[0].mNumberChannels==1&&list->mBuffers[1].mNumberChannels==1&&list->mBuffers[0].mData&&list->mBuffers[1].mData&&list->mBuffers[0].mDataByteSize==list->mBuffers[1].mDataByteSize&&list->mBuffers[0].mDataByteSize%4==0){
  v.a=(float*)list->mBuffers[0].mData;v.b=(float*)list->mBuffers[1].mData;v.n=list->mBuffers[0].mDataByteSize/4;return true;
 }
 return false;
}
void clearOutput(AudioBufferList* out){if(out)for(UInt32 i=0;i<out->mNumberBuffers;i++)if(out->mBuffers[i].mData)memset(out->mBuffers[i].mData,0,out->mBuffers[i].mDataByteSize);}
OSStatus duplexReference(AudioObjectID,const AudioTimeStamp*,const AudioBufferList* in,const AudioTimeStamp* it,AudioBufferList* out,const AudioTimeStamp* ot,void*){
 captureCalls.fetch_add(1,std::memory_order_relaxed);renderCalls.fetch_add(1,std::memory_order_relaxed);
 if(faultCode.load(std::memory_order_relaxed)){clearOutput(out);return noErr;}
 StereoView iv,ov;
 if(!stereoView(in,iv)){formatEvents.fetch_add(1,std::memory_order_relaxed);latchFault(TransportFault::captureFormat);clearOutput(out);return noErr;}
 if(!stereoView(out,ov)||iv.n!=ov.n){formatEvents.fetch_add(1,std::memory_order_relaxed);latchFault(TransportFault::renderFormat);clearOutput(out);return noErr;}
 if(!iv.n)return noErr;
 observeClock(captureClock,it,iv.n,captureClockJumps,lastCaptureHostTime);
 observeClock(renderClock,ot,ov.n,renderClockJumps,lastRenderHostTime);
 const bool ref=referenceOnly.load(std::memory_order_relaxed);
 if(!ref)refresh();
 double maxIn=0,maxOut=0,maxDelta=0,maxReduction=0;
 const double morphStep=1.0/(sampleRate*.030),release=1.0/(sampleRate*.12),analysisAlpha=1.0/(sampleRate*.65*2.);
 for(uint32_t i=0;i<iv.n;i++){
  float l=iv.interleaved?iv.a[2*i]:iv.a[i],r=iv.interleaved?iv.a[2*i+1]:iv.b[i];
  if(!std::isfinite(l)||!std::isfinite(r)){latchFault(TransportFault::nonfinite);rejectedFrames.fetch_add(iv.n,std::memory_order_relaxed);clearOutput(out);return noErr;}
  double x[2]={l,r},y[2]={l,r};
  if(!ref){
   paramMix=std::min(1.0,paramMix+morphStep);
   const bool unity=flatRoute&&paramMix>=1.0;
   if(!unity){
    for(int ch=0;ch<2;ch++){
     double wet=x[ch]*gain;if(!flatRoute)for(auto&f:filters)wet=f.process(wet,ch);
     if(paramMix<1){double dry=x[ch]*priorGain;if(!priorFlat)for(auto&f:priorFilters)dry=f.process(dry,ch);wet=(1-paramMix)*dry+paramMix*wet;}
     y[ch]=wet;
    }
    if(!std::isfinite(y[0])||!std::isfinite(y[1])){latchFault(TransportFault::nonfinite);clearOutput(out);return noErr;}
    double limit=linkedGuard(y[0],y[1],limiterGain,release);
    y[0]*=limit;y[1]*=limit;maxReduction=std::max(maxReduction,-20*log10(std::max(1e-9,limit)));
   }else limiterGain=1;
   for(int ch=0;ch<2;ch++)for(int a=0;a<3;a++){
    double vin=probeIn[a].process(x[ch],ch),vout=probeOut[a].process(y[ch],ch);
    probeInEnergy[a]+=(vin*vin-probeInEnergy[a])*analysisAlpha;
    probeOutEnergy[a]+=(vout*vout-probeOutEnergy[a])*analysisAlpha;
   }
  }
  if(ov.interleaved){ov.a[2*i]=float(y[0]);ov.a[2*i+1]=float(y[1]);}else{ov.a[i]=float(y[0]);ov.b[i]=float(y[1]);}
  for(int ch=0;ch<2;ch++){
   maxIn=std::max(maxIn,std::abs(x[ch]));maxOut=std::max(maxOut,std::abs(y[ch]));maxDelta=std::max(maxDelta,std::abs(y[ch]-x[ch]));
  }
 }
 if(!ref){
  probeFrames+=iv.n;bool valid=probeFrames>uint64_t(sampleRate*.8);
  for(int a=0;a<3;a++)if(probeInEnergy[a]<1e-8||probeOutEnergy[a]<1e-8)valid=false;
  if(valid){double lo=relativeDelta(probeInEnergy[0],probeOutEnergy[0],probeInEnergy[1],probeOutEnergy[1]),hi=relativeDelta(probeInEnergy[2],probeOutEnergy[2],probeInEnergy[1],probeOutEnergy[1]);
   if(std::isfinite(lo)&&std::isfinite(hi)){bassDelta.store(lo);trebleDelta.store(hi);}else valid=false;}
  toneValid.store(valid);
 }
 primed.store(true,std::memory_order_relaxed);frames.fetch_add(iv.n,std::memory_order_relaxed);rendered.fetch_add(ov.n,std::memory_order_relaxed);
 peak.store(maxOut,std::memory_order_relaxed);inputPeak.store(maxIn,std::memory_order_relaxed);deltaPeak.store(maxDelta,std::memory_order_relaxed);
 liveReduction.store(ref?0:maxReduction+speakerFixedCut.load(std::memory_order_relaxed),std::memory_order_relaxed);
 referenceAttenuation.store(0,std::memory_order_relaxed);
 return noErr;
}
// Control-thread cleanup only. Never report native restored if a resource
// release returned an error. Leave failed handles for another cleanup attempt.
bool shutdown(){
 running=false;bool clean=true;
 auto cleanup=[&](OSStatus st,const char* label){if(st==noErr)return true;clean=false;snprintf(lastError,sizeof(lastError),"%s (Core Audio %d)",label,(int)st);return false;};
 if(output&&outputStarted&&cleanup(AudioOutputUnitStop(output),"Stop output"))outputStarted=false;
 if(captureStarted&&aggregate&&proc&&cleanup(AudioDeviceStop(aggregate,proc),"Stop aggregate I/O"))captureStarted=false;
 if(proc&&aggregate&&!captureStarted&&cleanup(AudioDeviceDestroyIOProcID(aggregate,proc),"Destroy I/O callback"))proc=nullptr;
 if(aggregate&&!captureStarted&&!proc&&cleanup(AudioHardwareDestroyAggregateDevice(aggregate),"Destroy aggregate"))aggregate=0;
 // Attempt release of the source-muting tap even if aggregate cleanup failed.
 if(tap&&cleanup(AudioHardwareDestroyProcessTap(tap),"Release audio tap"))tap=0;
 if(output&&!outputStarted){
  cleanup(AudioUnitUninitialize(output),"Uninitialize output");
  if(cleanup(AudioComponentInstanceDispose(output),"Dispose output"))output=nullptr;
 }
 if(!captureStarted&&!outputStarted&&!proc&&!output){device=0;peak=0;head=0;tail=0;liveReduction=0;resetToneMetrics();}
 return clean&&!tap&&!aggregate&&!proc&&!output&&!captureStarted&&!outputStarted;
}
bool connect(bool reference=false){
 if(!shutdown())return false;lastError[0]=0;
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
 AURenderCallbackStruct cb={reference?render:renderLegacy,nullptr};
 if(!ok(AudioUnitSetProperty(output,kAudioUnitProperty_SetRenderCallback,kAudioUnitScope_Input,0,&cb,sizeof(cb)),"Set render callback")||
 !ok(AudioUnitInitialize(output),"Initialize output"))return false;
 frames=0;rendered=0;underruns=0;peak=0;inputPeak=0;deltaPeak=0;head=0;tail=0;applied=0;fade=0;smoothedGain=pow(10,preamp.load()/20.0);gain=smoothedGain;paramMix=1;flatRoute=true;priorFlat=true;priorGain=1;limiterGain=1;liveReduction=0;haveSamples=false;wetEnergy=0;dryEnergy=0;wetMatch=1;dryMatch=1;compareMix=bypass.load()?1:0;referenceAttenuation=0;for(auto &f:filters)f=Biquad{};
 UInt32 capturedBlock=128,outputBlock=128;
 get(aggregate,kAudioDevicePropertyBufferFrameSize,capturedBlock);get(device,kAudioDevicePropertyBufferFrameSize,outputBlock);
 if(capturedBlock==0||outputBlock==0||capturedBlock>CAP/8||outputBlock>CAP/8){snprintf(lastError,sizeof(lastError),"Unsupported transport buffer size");return false;}
 resetTransport(capturedBlock,outputBlock,reference);
 if(!ok(AudioDeviceCreateIOProcID(aggregate,reference?capture:captureLegacy,nullptr,&proc),"Configure tap callback"))return false;
 if(!ok(AudioOutputUnitStart(output),"Start headphone output"))return false;outputStarted=true;
 if(!ok(AudioDeviceStart(aggregate,proc),"Start system tap (check audio permission)"))return false;captureStarted=true;
 running=true;return true;
 }
}
// Read-only stream checks: refuse physical capture-capable devices and any
// unrecognized layouts. These checks occur before the source can be muted.
bool streamIDs(AudioObjectID dev,AudioObjectPropertyScope scope,std::vector<AudioObjectID>& ids){
 auto p=addr(kAudioDevicePropertyStreams,scope);UInt32 size=0;
 if(!AudioObjectHasProperty(dev,&p)){ids.clear();return true;}
 if(AudioObjectGetPropertyDataSize(dev,&p,0,nullptr,&size)!=noErr||size%sizeof(AudioObjectID))return false;
 ids.resize(size/sizeof(AudioObjectID));if(!size)return true;
 return AudioObjectGetPropertyData(dev,&p,0,nullptr,&size,ids.data())==noErr;
}
bool stereoFloatStreams(AudioObjectID dev,AudioObjectPropertyScope scope,double rate){
 std::vector<AudioObjectID> ids;if(!streamIDs(dev,scope,ids)||ids.empty()||ids.size()>2)return false;
 UInt32 channels=0;
 for(auto id:ids){AudioStreamBasicDescription fmt={};
  if(get(id,kAudioStreamPropertyVirtualFormat,fmt)!=noErr||fmt.mFormatID!=kAudioFormatLinearPCM||!(fmt.mFormatFlags&kAudioFormatFlagIsFloat)||!(fmt.mFormatFlags&kAudioFormatFlagIsPacked)||fmt.mBitsPerChannel!=32||fmt.mChannelsPerFrame<1||fmt.mChannelsPerFrame>2||std::abs(fmt.mSampleRate-rate)>1)return false;
  channels+=fmt.mChannelsPerFrame;
 }
 return channels==2;
}
bool connectDuplexReference(bool reference=true){
 if(!shutdown())return false;lastError[0]=0;
 @autoreleasepool{
  char model[64]={};size_t length=sizeof(model);
  // Prototype is restricted to the 13-inch M2's audio output-only device.
  if(sysctlbyname("hw.model",model,&length,nullptr,0)||strcmp(model,"Mac14,2")){snprintf(lastError,sizeof(lastError),"Duplex experiment only supports Mac14,2");return false;}
  device=defaultDevice();if(!device){snprintf(lastError,sizeof(lastError),"No default speaker output");return false;}
  UInt32 type=0;CFStringRef name=nullptr;
  if(get(device,kAudioDevicePropertyTransportType,type)!=noErr||type!=kAudioDeviceTransportTypeBuiltIn||get(device,kAudioObjectPropertyName,name)!=noErr||!name){snprintf(lastError,sizeof(lastError),"Default output is not the built-in speaker");return false;}
  NSString *label=CFBridgingRelease(name);
  std::vector<AudioObjectID> inputIDs;
  if(![label localizedCaseInsensitiveContainsString:@"speaker"]||!streamIDs(device,kAudioObjectPropertyScopeInput,inputIDs)||!inputIDs.empty()){snprintf(lastError,sizeof(lastError),"Refusing a device with input/microphone streams or an unknown speaker route");return false;}
  double rate=0;CFStringRef uid=nullptr;
  if(!ok(get(device,kAudioDevicePropertyNominalSampleRate,rate),"Read speaker rate")||rate<32000||rate>192000||!ok(get(device,kAudioDevicePropertyDeviceUID,uid),"Read speaker UID")||!uid)return false;
  NSString *devUID=CFBridgingRelease(uid);
  AudioObjectID own=0;pid_t pid=getpid();auto p=addr(kAudioHardwarePropertyTranslatePIDToProcessObject);UInt32 size=sizeof(own);
  if(!ok(AudioObjectGetPropertyData(kAudioObjectSystemObject,&p,sizeof(pid),&pid,&size,&own),"Identify process")||!own)return false;
  CATapDescription *desc=[[CATapDescription alloc] initExcludingProcesses:@[@(own)] andDeviceUID:devUID withStream:0];
  desc.name=@"Tonal duplex reference";desc.privateTap=YES;desc.muteBehavior=CATapMutedWhenTapped;desc.UUID=[NSUUID UUID];
  if(!ok(AudioHardwareCreateProcessTap(desc,&tap),"Create reference tap"))return false;
  AudioStreamBasicDescription fmt={};
  if(!ok(get(tap,kAudioTapPropertyFormat,fmt),"Read reference format")||!validFloat(fmt)||std::abs(rate-fmt.mSampleRate)>1){snprintf(lastError,sizeof(lastError),"Unsupported tap format");return false;}
  NSDictionary *spec=@{@kAudioAggregateDeviceNameKey:@"Tonal private duplex reference",@kAudioAggregateDeviceUIDKey:[[NSUUID UUID] UUIDString],@kAudioAggregateDeviceIsPrivateKey:@YES,@kAudioAggregateDeviceMainSubDeviceKey:devUID,@kAudioAggregateDeviceSubDeviceListKey:@[@{@kAudioSubDeviceUIDKey:devUID}],@kAudioAggregateDeviceTapListKey:@[@{@kAudioSubTapUIDKey:desc.UUID.UUIDString,@kAudioSubTapDriftCompensationKey:@YES}]};
  if(!ok(AudioHardwareCreateAggregateDevice((__bridge CFDictionaryRef)spec,&aggregate),"Create speaker-clock aggregate"))return false;
  CFStringRef clockUID=nullptr;
  if(!ok(get(aggregate,kAudioAggregateDevicePropertyMainSubDevice,clockUID),"Read aggregate main subdevice")||!clockUID)return false;
  NSString *clock=CFBridgingRelease(clockUID);
  double aggregateRate=0;
  if(![clock isEqualToString:devUID]||get(aggregate,kAudioDevicePropertyNominalSampleRate,aggregateRate)!=noErr||std::abs(rate-aggregateRate)>1||!stereoFloatStreams(aggregate,kAudioObjectPropertyScopeInput,rate)||!stereoFloatStreams(aggregate,kAudioObjectPropertyScopeOutput,rate)){
   snprintf(lastError,sizeof(lastError),"Unverified aggregate clock or stereo stream layout");return false;
  }
  UInt32 b=0;if(get(aggregate,kAudioDevicePropertyBufferFrameSize,b)!=noErr||b==0||b>CAP/8){snprintf(lastError,sizeof(lastError),"Unsupported duplex quantum");return false;}
  sampleRate=rate;frames=0;rendered=0;underruns=0;peak=0;inputPeak=0;deltaPeak=0;resetTransport(b,b,reference);singleClock=true;lastObservedClockJumps=0;clockJumpStreak=0;
  applied=0;paramMix=1;flatRoute=true;priorFlat=true;gain=1;priorGain=1;limiterGain=1;compareMix=0;fade=1;haveSamples=true;speakerFixedCut=0;liveReduction=0;referenceAttenuation=0;
  for(auto &f:filters)f=Biquad{};for(auto &f:priorFilters)f=Biquad{};
  double centres[3]={160,1000,6500};for(int i=0;i<3;i++){setupBandProbe(probeIn[i],centres[i],rate);setupBandProbe(probeOut[i],centres[i],rate);}
  resetToneMetrics();
  if(!ok(AudioDeviceCreateIOProcID(aggregate,duplexReference,nullptr,&proc),"Configure duplex callback"))return false;
  if(!ok(AudioDeviceStart(aggregate,proc),"Start duplex reference"))return false;
  captureStarted=true;running=true;return true;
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
  if(running||nativeComparing||tap||aggregate||output||captureStarted||outputStarted){snprintf(lastError,sizeof(lastError),"Stop EQ and release audio resources before changing output");return false;}
  auto property=addr(kAudioHardwarePropertyDefaultOutputDevice);Boolean settable=false;
  if(!ok(AudioObjectIsPropertySettable(kAudioObjectSystemObject,&property,&settable),"Check default output")||!settable){snprintf(lastError,sizeof(lastError),"macOS output selection is unavailable");return false;}
  if(!ok(AudioObjectSetPropertyData(kAudioObjectSystemObject,&property,0,nullptr,sizeof(candidate),&candidate),"Switch system output"))return false;
  for(int i=0;i<15;i++){if(defaultDevice()==candidate)return true;usleep(20000);}
  snprintf(lastError,sizeof(lastError),"macOS has not confirmed the output change; refresh devices");return false;
 }
}
const char* tonal_error(){return lastError;}
bool tonal_start(){
 nativeComparing=false;nativeDevice=0;bypass=false;
 bool speaker=speakerEligibleDevice(defaultDevice());
 if(speaker?connectDuplexReference(false):connect(false))return true;
 shutdown();return false;
}
void tonal_stop(){nativeComparing=false;nativeDevice=0;bypass=false;shutdown();}
bool tonal_apple_speaker_eligible(){return speakerEligibleDevice(defaultDevice());}
bool tonal_is_single_clock(){return running&&singleClock.load();}
bool tonal_is_native_comparison(){return nativeComparing;}
void tonal_bound_speaker_profile(double *v){if(v){for(int i=0;i<N*3;i++)if(!std::isfinite(v[i]))return;boundSpeakerProfile(v);}}
bool tonal_route_valid(){double r=0;
 if(nativeComparing)return nativeDevice&&nativeDevice==defaultDevice()&&get(nativeDevice,kAudioDevicePropertyNominalSampleRate,r)==noErr&&std::abs(r-nativeRate)<1;
 auto fault=faultCode.load(std::memory_order_relaxed);
 if(fault){snprintf(lastError,sizeof(lastError),"%s; restore native audio",faultText(fault));return false;}
 if(running&&singleClock.load()){
  auto total=captureClockJumps.load()+renderClockJumps.load();
  auto newly=total>=lastObservedClockJumps?total-lastObservedClockJumps:0;
  lastObservedClockJumps=total;clockJumpStreak=newly?clockJumpStreak+1:0;
  if(newly>=4||clockJumpStreak>=3){snprintf(lastError,sizeof(lastError),"Repeated clock discontinuities; restore native audio");return false;}
 }
 return running&&device==defaultDevice()&&get(device,kAudioDevicePropertyNominalSampleRate,r)==noErr&&std::abs(r-sampleRate)<1;
}
bool tonal_start_reference(){nativeComparing=false;if(speakerEligibleDevice(defaultDevice())?connectDuplexReference(true):connect(true))return true;shutdown();return false;}
bool tonal_reference_preflight(){
 // Metadata-only: do not create a tap or aggregate, start I/O, or alter any property.
 @autoreleasepool{
  char model[64]={};size_t len=sizeof(model);
  bool modelOK=sysctlbyname("hw.model",model,&len,nullptr,0)==0&&!strcmp(model,"Mac14,2");
  auto d=defaultDevice();UInt32 type=0,buf=0;double rate=0;CFStringRef name=nullptr;
  std::vector<AudioObjectID> in;
  bool speaker=d&&get(d,kAudioDevicePropertyTransportType,type)==noErr&&type==kAudioDeviceTransportTypeBuiltIn&&get(d,kAudioObjectPropertyName,name)==noErr&&name;
  if(speaker){NSString *label=CFBridgingRelease(name);speaker=[label localizedCaseInsensitiveContainsString:@"speaker"];}
  bool outputOnly=d&&streamIDs(d,kAudioObjectPropertyScopeInput,in)&&in.empty();
  bool okRate=d&&get(d,kAudioDevicePropertyNominalSampleRate,rate)==noErr&&rate>=32000&&rate<=192000;
  bool okBuffer=d&&get(d,kAudioDevicePropertyBufferFrameSize,buf)==noErr&&buf&&buf<=CAP/8;
  bool physicalFloat=okRate&&stereoFloatStreams(d,kAudioObjectPropertyScopeOutput,rate);
  printf("Preflight: M2 13-inch=%s, default built-in speaker=%s, no physical input streams=%s, rate=%.0f Hz, hardware quantum=%u frames, physical Float32 stereo=%s\n",modelOK?"yes":"no",speaker?"yes":"no",outputOnly?"yes":"no",rate,buf,physicalFloat?"yes":"no");
  return modelOK&&speaker&&outputOnly&&okRate&&okBuffer;
 }
}
bool tonal_start_duplex_reference(){if(connectDuplexReference())return true;shutdown();return false;}
bool tonal_native_reference(){nativeComparing=false;nativeDevice=0;bypass=false;return shutdown();}
bool tonal_service_transport(){if(tonal_route_valid())return true;shutdown();return false;}
bool tonal_transport_faulted(){return faultCode.load(std::memory_order_relaxed)!=0;}
TonalTransportStats tonal_transport_stats(){
 TonalTransportStats s={};s.fault=faultCode.load();s.primed=primed.load();s.reference=referenceOnly.load();s.singleClock=singleClock.load();s.captured=frames.load();s.rendered=rendered.load();
 s.captureCalls=captureCalls.load();s.renderCalls=renderCalls.load();s.startupSilence=startupSilence.load();s.missingFrames=missingFrames.load();s.rejectedFrames=rejectedFrames.load();s.overflowEvents=overflowEvents.load();s.starvationEvents=starvationEvents.load();s.backlogEvents=backlogEvents.load();s.formatEvents=formatEvents.load();s.captureClockJumps=captureClockJumps.load();s.renderClockJumps=renderClockJumps.load();s.maxQueue=maxQueue.load();s.minQueue=minQueue.load()==UINT64_MAX?0:minQueue.load();s.prefill=prefillFrames;s.backlogLimit=backlogLimit;s.sampleRate=sampleRate;s.lastCaptureHostTime=lastCaptureHostTime.load();s.lastRenderHostTime=lastRenderHostTime.load();
 return s;
}
double tonal_rate(){return sampleRate;}
uint64_t tonal_frames(){return frames.load();}
uint64_t tonal_underruns(){return underruns.load();}
void tonal_set_band(int i,double f,double g,double q){if(i<0||i>=N||!std::isfinite(f)||!std::isfinite(g)||!std::isfinite(q))return;revision.fetch_add(1,std::memory_order_acq_rel);bands[i].f=std::clamp(f,20.0,20000.0);bands[i].g=std::clamp(g,-12.0,6.0);bands[i].q=std::clamp(q,.2,8.0);double vals[N*3];for(int a=0;a<N;a++){vals[3*a]=bands[a].f;vals[3*a+1]=bands[a].g;vals[3*a+2]=bands[a].q;}peakHeadroom=protectionFor(vals,sampleRate);revision.fetch_add(1,std::memory_order_release);}
void tonal_set_bypass(bool b){
 // Called from the existing UI/control thread only. M2 A/B stops interception
 // entirely for the native half; we never apply gain to Apple's own route.
 if(b&&running&&singleClock.load()){
  nativeDevice=device;nativeRate=sampleRate;
  bool cleaned=shutdown();
  nativeComparing=cleaned;bypass=b;
  return;
 }
 if(!b&&nativeComparing){
  auto intended=nativeDevice;auto intendedRate=nativeRate;nativeComparing=false;nativeDevice=0;bypass=false;
  double currentRate=0;
  if(intended!=defaultDevice()||get(intended,kAudioDevicePropertyNominalSampleRate,currentRate)!=noErr||std::abs(intendedRate-currentRate)>1){snprintf(lastError,sizeof(lastError),"Route changed during native comparison");return;}
  if(!connectDuplexReference(false))shutdown();
  return;
 }
 bypass=b;
}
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
void tonal_set_speaker_profile(const double *v,double pa){
 if(!v||!std::isfinite(pa))return;
 std::array<double,N*3> bounded{};
 for(int i=0;i<N*3;i++){if(!std::isfinite(v[i]))return;bounded[i]=v[i];}
 boundSpeakerProfile(bounded.data());
 double protection=0;for(int i=0;i<N;i++)protection+=std::max(0.,bounded[3*i+1]);
 // Potential boost, not automatic attenuation. Avoid response-grid scan per UI event.
 revision.fetch_add(1,std::memory_order_acq_rel);
 for(int i=0;i<N;i++){bands[i].f=bounded[i*3];bands[i].g=bounded[i*3+1];bands[i].q=bounded[i*3+2];}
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
    if(id==aggregate)continue;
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
 sampleRate=48000;resetTransport(16,16,false);primed=true;revision=2;applied=0;preamp=0;matchLevel=true;bypass=false;head=32;tail=0;fade=1;haveSamples=true;paramMix=1;gain=1;limiterGain=1;compareMix=0;
 for(auto&v:bands){v.f=1000;v.g=0;v.q=1;}
 setupWeight(dryWeight,sampleRate);setupWeight(wetWeight,sampleRate);
 float expected[64],actual[64]={};
 for(int i=0;i<64;i++){expected[i]=float((i*17%63)-31)/31;ring[i]=expected[i];}
 AudioBufferList list={1,{{2,sizeof(actual),actual}}};if(renderLegacy(nullptr,nullptr,nullptr,0,32,&list)!=noErr)return false;
 for(int i=0;i<64;i++)if(actual[i]!=expected[i])return false;
 // At ordinary level a +3dB filter must not automatically attenuate everything.
 double params[N*3];for(int i=0;i<N;i++){params[3*i]=1000;params[3*i+1]=0;params[3*i+2]=1;}params[1]=3;
 if(protectionFor(params,48000)<3)return false;
 // Exercise the same callback with a low-level numeric input and a deliberately
 // high peak. These values are never routed to an audio device.
 auto renderCheck=[&](double amplitude,bool limiting)->bool{
  const int count=3072;std::vector<float> pcm(count*2);double inSq=0,outSq=0,maxAbs=0,maxStereoErr=0;
  resetTransport(1536,1536,false);primed=true;head=count;tail=0;fade=1;haveSamples=true;applied=0;paramMix=1;gain=1;limiterGain=1;compareMix=0;matchLevel=false;
  for(int i=0;i<N;i++){bands[i].f=1000;bands[i].g=i==0?3:0;bands[i].q=1;}
  revision.fetch_add(2);setupWeight(dryWeight,sampleRate);setupWeight(wetWeight,sampleRate);
  for(int i=0;i<count;i++){float x=float(amplitude*sin(2*M_PI*1000*i/48000));ring[i*2]=x;ring[i*2+1]=x*.5f;}
  AudioBufferList list={1,{{2,UInt32(pcm.size()*sizeof(float)),pcm.data()}}};
  if(renderLegacy(nullptr,nullptr,nullptr,0,count,&list)!=noErr)return false;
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
bool tonal_transport_selftest(){
 // No audio device or tap is opened. Tests exercise the real callbacks with
 // precisely generated non-musical Float32 PCM and artificial timestamps.
 auto prepare=[&](double sr,uint32_t block){
  sampleRate=sr;frames=0;rendered=0;underruns=0;resetTransport(block,block,true);
 };
 auto sample=[](uint64_t i,int ch)->float{
  uint32_t value=uint32_t((i*2654435761ull+ch*2246822519ull)>>12)&0xFFFFu;
  return float(int32_t(value)-32768)/65536.0f;
 };
 constexpr uint32_t block=128;
 std::array<float,block*2> interleaved={},out={};std::array<float,block> left={},right={};
 struct StereoList{UInt32 count;AudioBuffer buffers[2];};
 auto fill=[&](uint64_t at,bool planar){
  for(uint32_t i=0;i<block;i++){left[i]=sample(at+i,0);right[i]=sample(at+i,1);interleaved[i*2]=left[i];interleaved[i*2+1]=right[i];}
  AudioTimeStamp ts={};ts.mFlags=kAudioTimeStampSampleTimeValid;ts.mSampleTime=double(at);
  if(planar){StereoList list={2,{{1,sizeof(left),left.data()},{1,sizeof(right),right.data()}}};capture(0,nullptr,reinterpret_cast<AudioBufferList*>(&list),&ts,nullptr,nullptr,nullptr);}
  else{AudioBufferList list={1,{{2,sizeof(interleaved),interleaved.data()}}};capture(0,nullptr,&list,&ts,nullptr,nullptr,nullptr);}
 };
 auto read=[&](uint64_t at,bool silence){
  AudioBufferList list={1,{{2,sizeof(out),out.data()}}};AudioTimeStamp ts={};ts.mFlags=kAudioTimeStampSampleTimeValid;ts.mSampleTime=double(at);
  render(nullptr,nullptr,(!primed.load()&&silence)?nullptr:&ts,0,block,&list);
  if(silence){for(float x:out)if(x!=0)return false;return true;}
  for(uint32_t i=0;i<block;i++)for(int ch=0;ch<2;ch++)if(out[i*2+ch]!=sample(at+i,ch))return false;
  return true;
 };
 for(double sr:{44100.,48000.,96000.}){
  prepare(sr,block);
  if(!read(0,true))return false;
  uint64_t sent=0,got=0;
  fill(sent,false);sent+=block;
  fill(sent,true);sent+=block;
  uint64_t count=uint64_t(sr*(sr==48000?1800:60))/block;
  for(uint64_t i=0;i<count;i++){
   if(!read(got,false)||faultCode.load())return false;got+=block;
   fill(sent,i%2!=0);sent+=block;
  }
  auto d=tonal_transport_stats();
  if(d.captured!=sent||d.rendered!=got||d.startupSilence!=block||!d.primed||d.missingFrames||d.rejectedFrames||d.starvationEvents||d.overflowEvents||d.backlogEvents||d.captureClockJumps||d.renderClockJumps||d.maxQueue!=256||d.minQueue!=128)return false;
  printf("PASS: %.0f Hz; %.1f simulated seconds; %llu stereo frames bit-identical; max queue %llu frames (%.2f ms); no steady drops\n",sr,double(got)/sr,(unsigned long long)got,(unsigned long long)d.maxQueue,1000.0*d.maxQueue/sr);
 }
 // Bounded phase jitter: alternating bursts of two captures and two renders.
 // Stable total clock; no assumptions about a real scheduling distribution.
 prepare(48000,block);
 uint64_t sent=0,got=0;
 for(int i=0;i<3;i++){fill(sent,i%2);sent+=block;}
 for(int pair=0;pair<12000;pair++){
  for(int j=0;j<2;j++){if(!read(got,false)||faultCode.load())return false;got+=block;}
  for(int j=0;j<2;j++){fill(sent,j%2);sent+=block;}
 }
 if(maxQueue.load()!=384||minQueue.load()!=128||starvationEvents.load()||overflowEvents.load()||faultCode.load())return false;
 printf("PASS: phase-jitter bursts, %llu stereo frames preserved, queue 128–384 frames\n",(unsigned long long)got);
 // Starvation must latch a fault with no partial replay or silent catch-up.
 prepare(48000,block);fill(0,false);fill(block,true);
 if(!read(0,false)||!read(block,false)||!read(2*block,true)||faultCode.load()!=uint32_t(TransportFault::starvation)||missingFrames.load()!=block||starvationEvents.load()!=1)return false;
 // Capture overflow must reject whole block, not overwrite unread data.
 prepare(48000,block);for(uint64_t at=0;at<CAP;at+=block)fill(at,false);fill(CAP,true);
 if(faultCode.load()!=uint32_t(TransportFault::overflow)||rejectedFrames.load()!=block||overflowEvents.load()!=1||head.load()!=CAP||tail.load()!=0)return false;
 // Excess latency causes a fault instead of throwing away old audio.
 prepare(48000,block);for(uint64_t at=0;at<=backlogLimit;at+=block)fill(at,false);
 if(!read(0,true)||faultCode.load()!=uint32_t(TransportFault::backlog)||backlogEvents.load()!=1||tail.load()!=0)return false;
 // Invalid channel/layout and non-finite data are rejected.
 prepare(48000,block);AudioBufferList bad={1,{{1,sizeof(out),out.data()}}};capture(0,nullptr,&bad,nullptr,nullptr,nullptr,nullptr);
 if(faultCode.load()!=uint32_t(TransportFault::captureFormat)||formatEvents.load()!=1)return false;
 prepare(48000,block);render(nullptr,nullptr,nullptr,0,block,&bad);
 if(faultCode.load()!=uint32_t(TransportFault::renderFormat))return false;
 prepare(48000,block);interleaved[0]=NAN;AudioBufferList invalid={1,{{2,sizeof(interleaved),interleaved.data()}}};capture(0,nullptr,&invalid,nullptr,nullptr,nullptr,nullptr);
 if(faultCode.load()!=uint32_t(TransportFault::nonfinite)||head.load()!=0)return false;
 prepare(48000,block);fill(0,false);fill(block*2,true);if(captureClockJumps.load()!=1)return false;
 if(!tonal_native_reference())return false;
 for(double sr:{44100.,48000.,96000.}){
  prepare(sr,block);singleClock=true;
  std::array<float,block> outL={},outR={};
  const uint64_t cycles=uint64_t(sr*60)/block;
  for(uint64_t step=0;step<cycles;step++){
   uint64_t at=step*block;
   for(uint32_t i=0;i<block;i++){left[i]=sample(at+i,0);right[i]=sample(at+i,1);interleaved[2*i]=left[i];interleaved[2*i+1]=right[i];}
   AudioBufferList ii={1,{{2,sizeof(interleaved),interleaved.data()}}},oo={1,{{2,sizeof(out),out.data()}}};
   StereoList ip={2,{{1,sizeof(left),left.data()},{1,sizeof(right),right.data()}}},op={2,{{1,sizeof(outL),outL.data()},{1,sizeof(outR),outR.data()}}};
   const bool planarIn=step&1,planarOut=step&2;
   AudioTimeStamp ts={};ts.mFlags=kAudioTimeStampSampleTimeValid;ts.mSampleTime=double(at);
   duplexReference(0,nullptr,planarIn?reinterpret_cast<AudioBufferList*>(&ip):&ii,&ts,planarOut?reinterpret_cast<AudioBufferList*>(&op):&oo,&ts,nullptr);
   if(faultCode.load())return false;
   for(uint32_t i=0;i<block;i++)if((planarOut?outL[i]:out[2*i])!=left[i]||(planarOut?outR[i]:out[2*i+1])!=right[i])return false;
  }
  auto d=tonal_transport_stats();
  if(!d.singleClock||!d.primed||d.maxQueue||d.captured!=cycles*block||d.captured!=d.rendered||d.captureClockJumps||d.renderClockJumps)return false;
  printf("PASS: %.0f Hz duplex; %llu stereo frames bit-identical, all four layout combinations, no app replay queue\n",sr,(unsigned long long)d.rendered);
 }
 prepare(48000,block);singleClock=true;AudioBufferList good={1,{{2,sizeof(interleaved),interleaved.data()}}},shortOut={1,{{2,sizeof(out)-8,out.data()}}};duplexReference(0,nullptr,&good,nullptr,&shortOut,nullptr,nullptr);
 if(faultCode.load()!=uint32_t(TransportFault::renderFormat)||!tonal_native_reference())return false;
 printf("PASS: duplex frame mismatch fails safely\n");
 printf("PASS: startup wait separated; starvation, overflow, backlog, format, non-finite faults latched; capture clock jump detected; native resources inactive\n");
 return true;
}

bool tonal_speaker_enhance_selftest(){
 constexpr uint32_t count=8192;
 auto prepare=[&](const double* params){
  sampleRate=48000;frames=0;rendered=0;resetTransport(512,512,false);singleClock=true;
  applied=0;paramMix=1;limiterGain=1;gain=1;priorGain=1;flatRoute=true;priorFlat=true;
  for(auto &f:filters)f=Biquad{};for(auto &f:priorFilters)f=Biquad{};
  for(int i=0;i<3;i++){setupBandProbe(probeIn[i],(i==0?160:i==1?1000:6500),sampleRate);setupBandProbe(probeOut[i],(i==0?160:i==1?1000:6500),sampleRate);}
  resetToneMetrics();tonal_set_profile(params,0);
 };
 double p[N*3]={};for(int i=0;i<N;i++){p[3*i]=1000.;p[3*i+2]=1.;}
 std::vector<float> in(count*2),out(count*2);
 for(uint32_t i=0;i<count;i++){in[2*i]=float(.2*sin(2*M_PI*1000*i/48000));in[2*i+1]=in[2*i]*.5f;}
 AudioBufferList ib={1,{{2,UInt32(in.size()*4),in.data()}}},ob={1,{{2,UInt32(out.size()*4),out.data()}}};
 prepare(p);duplexReference(0,nullptr,&ib,nullptr,&ob,nullptr,nullptr);if(in!=out||faultCode.load())return false;
 p[1]=-1.;prepare(p);duplexReference(0,nullptr,&ib,nullptr,&ob,nullptr,nullptr);
 double a=0,b=0,ratio=0;for(uint32_t i=4096;i<count;i++){a+=double(in[2*i])*in[2*i];b+=double(out[2*i])*out[2*i];ratio=std::max(ratio,std::abs(double(out[2*i+1])-.5*out[2*i]));}
 if(std::abs(10*log10(b/a)+1.)>.02||ratio>1e-6||speakerFixedCut.load()!=0||faultCode.load())return false;
 p[1]=-6.;prepare(p);duplexReference(0,nullptr,&ib,nullptr,&ob,nullptr,nullptr);
 a=0;b=0;for(uint32_t i=4096;i<count;i++){a+=double(in[2*i])*in[2*i];b+=double(out[2*i])*out[2*i];}
 if(std::abs(10*log10(b/a)+6.)>.03||deltaPeak.load()<.05||faultCode.load())return false;
 printf("PASS: audible-check -6 dB at 1 kHz in actual duplex callback\n");
 p[1]=1.5;prepare(p);duplexReference(0,nullptr,&ib,nullptr,&ob,nullptr,nullptr);
 a=0;b=0;for(uint32_t i=4096;i<count;i++){a+=double(in[2*i])*in[2*i];b+=double(out[2*i])*out[2*i];}
 if(std::abs(10*log10(b/a)-1.5)>.03||liveReduction.load()>1e-6||faultCode.load())return false;
 for(uint32_t i=0;i<count;i++){in[2*i]=float(.99*sin(2*M_PI*1000*i/48000));in[2*i+1]=in[2*i]*.5f;}
 prepare(p);duplexReference(0,nullptr,&ib,nullptr,&ob,nullptr,nullptr);
 for(float v:out)if(std::abs(v)>1.000001)return false;
 if(liveReduction.load()<=0||faultCode.load())return false;
 printf("PASS: +1.5 dB at ordinary level without global attenuation; peak protection only at near-full-scale\n");
 for(int i=0;i<N;i++){p[3*i]=500+i*200;p[3*i+1]=6.;p[3*i+2]=8.;}
 p[0]=60.;boundSpeakerProfile(p);double sum=0;for(int i=0;i<N;i++){sum+=std::max(0.,p[i*3+1]);if(p[i*3+1]>1.5||p[i*3+2]>3.)return false;}
 if(p[1]!=0||std::abs(sum-2.)>1e-8)return false;
 prepare(p);duplexReference(0,nullptr,&ib,nullptr,&ob,nullptr,nullptr);
 if(speakerFixedCut.load()!=0||faultCode.load())return false;
 auto stats=tonal_transport_stats();if(stats.captured!=count||stats.rendered!=count||stats.maxQueue)return false;
 if(!tonal_native_reference())return false;
 printf("PASS: M2 duplex enhancement unity identity, −1 dB controlled response, stereo balance, aggregate +2 dB positive budget, no fixed headroom cut\n");
 return true;
}

}
