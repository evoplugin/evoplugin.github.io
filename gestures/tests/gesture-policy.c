#include "../GesturePolicy.h"
#include <assert.h>
#include <stdio.h>
int main(void){GPTrack s;
 GPBegin(&s,100,650,1);assert(GPAdvance(&s,100,580,1.1,1,0)==GPHome);assert(GPAdvance(&s,100,580,1.2,1,0)==GPNone);
 GPBegin(&s,100,650,1);assert(GPAdvance(&s,100,580,1.1,0,0)==GPNone);assert(GPAdvance(&s,101,581,1.35,0,0)==GPSwitcher);assert(GPAdvance(&s,100,580,1.4,1,0)==GPNone);
 GPBegin(&s,100,650,1);assert(GPAdvance(&s,100,580,1.1,0,1)==GPNone);assert(GPAdvance(&s,100,580,2,1,0)==GPNone);
 GPBegin(&s,100,650,1);assert(GPAdvance(&s,220,640,1.1,1,0)==GPNone);
 GPBegin(&s,100,650,1);assert(GPAdvance(&s,100,630,2,1,0)==GPNone);
 GPBegin(&s,100,650,1);assert(GPAdvance(&s,100,700,2,1,0)==GPNone);
 GPBegin(&s,100,650,1);assert(GPAdvance(&s,NAN,580,2,1,0)==GPNone);
 GPBegin(&s,100,650,1);assert(GPAdvance(&s,100,580,.5,1,0)==GPNone);
 GPBegin(&s,100,650,1);assert(GPAdvance(&s,100,580,1.1,0,0)==GPNone);assert(GPAdvance(&s,100,560,1.2,0,0)==GPNone);assert(GPAdvance(&s,100,540,1.3,1,0)==GPHome);
 for(unsigned i=0;i<4000;i++){GPBegin(&s,100,650,1);unsigned actions=0;for(unsigned step=1;step<=20;step++){double x=100+(int)((i*31+step*7)%101)-50;double y=650-(double)((i*11+step*13)%150);actions+=GPAdvance(&s,x,y,1+step*.05,step==20,0)!=GPNone;}assert(actions<=1);}
 puts("Gestures: Home, hold for switcher, cancellation, invalid input and single-dispatch cases passed.");return 0;
}
