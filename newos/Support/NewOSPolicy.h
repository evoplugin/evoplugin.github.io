#pragma once
#include <math.h>
static inline double NOSDuration(double original,double scale,int enabled,int reduceMotion){
 if(!enabled||reduceMotion||!isfinite(original)||original<.1||original>2.0)return original;
 if(!isfinite(scale))scale=1.0;scale=fmax(.65,fmin(1.25,scale));
 return fmax(.12,fmin(2.0,original*scale));
}
static inline int NOSSoundSlot(unsigned sound){return sound==1100?0:sound==1101?1:-1;}
