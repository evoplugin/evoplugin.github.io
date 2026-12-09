#include "../Support/NewOSPolicy.h"
#include <assert.h>
#include <stdio.h>
int main(void){
 assert(NOSDuration(.5,.8,1,0)>.399&&NOSDuration(.5,.8,1,0)<.401);
 assert(NOSDuration(.5,.8,0,0)==.5&&NOSDuration(.5,.8,1,1)==.5);
 assert(NOSDuration(0,.8,1,0)==0&&NOSDuration(10,.8,1,0)==10);
 assert(NOSDuration(.5,NAN,1,0)==.5&&isnan(NOSDuration(NAN,.8,1,0)));
 assert(NOSDuration(.5,-100,1,0)==.325&&NOSDuration(.5,100,1,0)==.625);
 assert(NOSSoundSlot(1100)==0&&NOSSoundSlot(1101)==1);
 assert(NOSSoundSlot(1108)==-1&&NOSSoundSlot(1003)==-1&&NOSSoundSlot(0)==-1);
 puts("NewOS: animation limits, Reduce Motion, unchanged long/invalid durations and camera/notification sound exclusions passed.");return 0;
}
