#ifndef EVOLUTION_REVEAL_POLICY_H
#define EVOLUTION_REVEAL_POLICY_H
#include <math.h>
typedef struct {double until;int revealOnly;} GPReveal;
static inline int GPInputOrigin(double x,double y,double width,double height){if(!isfinite(x)||!isfinite(y)||!isfinite(width)||!isfinite(height)||width<=0||height<=0)return 0;if(y>=0&&y<=28&&x>=width-fmin(90,width*.25)&&x<=width)return 2;if(fabs(x-width*.5)<=fmin(78,width*.3)&&y>=height-28&&y<=height+1)return 1;return 0;}
static inline int GPBarVisible(GPReveal state,double now){return isfinite(now)&&now<state.until;}
static inline void GPRevealBegin(GPReveal *state,double now,int barEnabled){state->revealOnly=barEnabled&&!GPBarVisible(*state,now);if(barEnabled)state->until=now+3;}
static inline void GPRevealTouch(GPReveal *state,double now){if(isfinite(now))state->until=now+3;}
static inline int GPEdgeStart(double x,double y,double width,double height,double dx,double dy){
 return isfinite(x)&&isfinite(y)&&isfinite(width)&&isfinite(height)&&isfinite(dx)&&isfinite(dy)&&width>0&&height>0
  &&fabs(x-width*.5)<=fmin(78,width*.3)&&y>=height-28&&y<=height+1&&dy< -6&&-dy>fabs(dx)*1.2;
}
#endif
