#include "DAC.h"
#include <stdbool.h>
#include <stdint.h>
#ifdef __cplusplus
extern "C" {
#endif
const char *tonal_output(void);
bool tonal_select_output(uint32_t id,const char *uid);
const char *tonal_error(void);
bool tonal_start(void);
void tonal_stop(void);
bool tonal_route_valid(void);
double tonal_rate(void);
uint64_t tonal_frames(void);
uint64_t tonal_underruns(void);
void tonal_set_band(int i,double f,double g,double q);
void tonal_set_bypass(bool bypass);
void tonal_set_preamp(double dB);
double tonal_peak(void);
double tonal_input_peak(void);
double tonal_delta_peak(void);
uint64_t tonal_rendered_frames(void);
bool tonal_selftest(void);
bool tonal_transport_selftest(void);
bool tonal_speaker_enhance_selftest(void);
bool tonal_apple_speaker_eligible(void);
bool tonal_is_single_clock(void);
bool tonal_is_native_comparison(void);
void tonal_bound_speaker_profile(double *v);
bool tonal_start_reference(void);
bool tonal_start_duplex_reference(void);
bool tonal_service_transport(void);
bool tonal_reference_preflight(void);
bool tonal_native_reference(void);
bool tonal_transport_faulted(void);
typedef struct TonalTransportStats {
 uint32_t fault;
 bool primed,reference,singleClock;
 uint64_t captured,rendered,captureCalls,renderCalls,startupSilence,missingFrames,rejectedFrames,overflowEvents,starvationEvents,backlogEvents,formatEvents,captureClockJumps,renderClockJumps,maxQueue,minQueue,prefill,backlogLimit,lastCaptureHostTime,lastRenderHostTime;
 double sampleRate;
} TonalTransportStats;
TonalTransportStats tonal_transport_stats(void);

void tonal_set_profile(const double *values,double preampdB);
void tonal_set_speaker_profile(const double *values,double preampdB);
void tonal_set_match(bool enabled);
double tonal_headroom(void);
double tonal_reference_attenuation(void);
const char *tonal_outputs(void);
bool tonal_tone_valid(void);
double tonal_bass_delta(void);
double tonal_treble_delta(void);

#ifdef __cplusplus
}
#endif
