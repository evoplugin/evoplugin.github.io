#ifndef EVOLUTION_GESTURE_POLICY_H
#define EVOLUTION_GESTURE_POLICY_H
#include <math.h>
typedef enum {GPNone,GPHome,GPSwitcher,GPControlCenter} GPAction;
typedef struct {double x,y,start,lastMotion,lastUp;int active,fired,cancelled;} GPTrack;
static inline void GPBegin(GPTrack *state,double x,double y,double time) {
    *state=(GPTrack){.x=x,.y=y,.start=time,.lastMotion=time,.active=isfinite(x)&&isfinite(y)&&isfinite(time)};
}
static inline GPAction GPAdvance(GPTrack *state,double x,double y,double time,int ended,int cancelled) {
    if(!state->active||state->fired||state->cancelled)return GPNone;
    if(cancelled||!isfinite(x)||!isfinite(y)||!isfinite(time)||time<state->start){state->cancelled=1;state->active=0;return GPNone;}
    double up=state->y-y,side=fabs(state->x-x);
    if(side>80&&side>fmax(1,up)*1.2){state->cancelled=1;state->active=0;return GPNone;}
    if(fabs(up-state->lastUp)>5){state->lastMotion=time;state->lastUp=up;}
    GPAction action=GPNone;
    if(up>=45&&side<=fmax(45,up*.75)){
        if(time-state->lastMotion>=.24)action=GPSwitcher;
        else if(ended)action=GPHome;
    }
    if(action!=GPNone){state->fired=1;state->active=0;}
    else if(ended)state->active=0;
    return action;
}
#endif
