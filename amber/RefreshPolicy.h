#ifndef EVOLUTION_AMBER_REFRESH_POLICY_H
#define EVOLUTION_AMBER_REFRESH_POLICY_H
#include <math.h>
/* Change one LED intensity step, then restore the exact incoming float.
 * Zero/invalid input means no request, so changing a mode never turns it on. */
static inline float EvoAmberRefreshLevel(float level) {
    if (!isfinite(level) || level <= 0.f || level > 1.f) return 0.f;
    const float step = 1.f / 255.f;
    return level > step ? level-step : level+step;
}
#endif
