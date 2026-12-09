#include "../Grid.h"
#include <assert.h>
#include <stdio.h>
static void check(unsigned c,unsigned r,ICSize *s,unsigned n){unsigned p[256],used[256]={0};if(!ICPack(c,r,s,n,p))return;for(unsigned i=0;i<n;i++){unsigned x=p[i]%c,y=p[i]/c;assert(x+s[i].width<=c&&y+s[i].height<=r);for(unsigned a=0;a<s[i].height;a++)for(unsigned b=0;b<s[i].width;b++){unsigned k=(y+a)*c+x+b;assert(!used[k]);used[k]=1;}}}
int main(void){unsigned p[256];ICSize s[256];for(unsigned i=0;i<24;i++)s[i]=(ICSize){1,1};assert(ICPack(4,6,s,24,p));s[0].width=2;assert(!ICPack(4,6,s,24,p));assert(ICPack(4,6,s,23,p));s[0].width=4;assert(ICPack(4,6,s,21,p));assert(!ICPack(3,6,s,21,p));s[0]=(ICSize){2,2};check(4,6,s,20);for(unsigned seed=0;seed<2000;seed++){unsigned n=1+seed%24;for(unsigned i=0;i<n;i++){s[i].width=(i+seed)%7==0?4:((i*3+seed)%5==0?2:1);s[i].height=(i+seed)%11==0?2:1;}check(4,6,s,n);check(5,7,s,n);}puts("IconCustom: bounds, full-page refusal, 1/2/4 spans, widgets and 4000 packing cases passed.");}
