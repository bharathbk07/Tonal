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

void tonal_set_profile(const double *values,double preampdB);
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
