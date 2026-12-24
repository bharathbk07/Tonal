#include <stdbool.h>
#ifdef __cplusplus
extern "C" {
#endif
const char *dac_inventory(void);
const char *dac_error(void);
const char *dac_snapshot(void);
bool dac_read(void);
bool dac_test(void);
bool dac_apply(const double *values);
bool dac_recover(void);
bool dac_restore_original(void);
bool dac_selftest(void);
#ifdef __cplusplus
}
#endif
