#include "../ModePolicy.h"
#include <assert.h>
#include <stdio.h>
int main(void) {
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
