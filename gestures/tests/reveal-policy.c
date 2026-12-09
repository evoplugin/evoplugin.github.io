#include "../RevealPolicy.h"
#include <assert.h>
#include <stdio.h>
int main(void){GPReveal s={0};assert(!GPBarVisible(s,1));GPRevealBegin(&s,1,1);assert(s.revealOnly&&GPBarVisible(s,1.1));GPRevealTouch(&s,2);GPRevealBegin(&s,3,1);assert(!s.revealOnly);assert(!GPBarVisible(s,6.1));GPRevealBegin(&s,7,1);assert(s.revealOnly);GPRevealBegin(&s,8,0);assert(!s.revealOnly);assert(GPEdgeStart(187,665,375,667,0,-10));assert(GPEdgeStart(333,370,667,375,0,-10));assert(!GPEdgeStart(10,665,375,667,0,-10));assert(!GPEdgeStart(187,400,375,667,0,-10));assert(!GPEdgeStart(187,665,375,667,20,-10));assert(!GPEdgeStart(187,665,375,667,0,10));assert(!GPEdgeStart(NAN,665,375,667,0,-10));puts("Gestures: first swipe reveal, second swipe action, auto-hide and portrait/landscape edge filtering passed.");return 0;}
