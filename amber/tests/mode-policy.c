#include "../ModePolicy.h"
#include "../RefreshPolicy.h"
#include <assert.h>
#include <stdio.h>
int main(void) {
    assert(EvoAmberRefreshLevel(0.f)==0.f);
    assert(EvoAmberRefreshLevel(-.1f)==0.f);
    assert(EvoAmberRefreshLevel(NAN)==0.f);
    assert(EvoAmberRefreshLevel(INFINITY)==0.f);
    assert(EvoAmberRefreshLevel(1.1f)==0.f);
    for(int i=1;i<=65535;i++) {
        float level=(float)i/65535.f, refresh=EvoAmberRefreshLevel(level);
        assert(refresh>0.f && refresh<=1.f && refresh!=level);
        assert(fabsf(refresh-level)<=1.f/255.f+1.e-7f);
    }
    assert(EvoAmberNextMode(1,7,0)==1);
    assert(EvoAmberNextMode(1,7,1)==2);
    assert(EvoAmberNextMode(1,7,2)==0);
    assert(EvoAmberNextMode(1,5,0)==2);
    assert(EvoAmberNextMode(1,5,2)==0);
    assert(EvoAmberNextMode(1,2,1)==1);
    assert(EvoAmberNextMode(1,0,2)==0);
    for(unsigned mask=0; mask<8; mask++) for(int current=-5; current<8; current++) {
        assert(EvoAmberMode(0,mask,current)==0);
        assert(EvoAmberNextMode(0,mask,current)==0);
        int selected=EvoAmberMode(1,mask,current);
        int next=EvoAmberNextMode(1,mask,current);
        assert(selected>=0 && selected<3 && (EvoAmberMask(mask)&(1u<<selected)));
        assert(next>=0 && next<3 && (EvoAmberMask(mask)&(1u<<next)));
    }
    puts("Amber mode policy: all cases passed.");
    return 0;
}
