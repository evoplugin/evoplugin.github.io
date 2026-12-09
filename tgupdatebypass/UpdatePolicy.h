#ifndef TGUPDATEBYPASS_UPDATE_POLICY_H
#define TGUPDATEBYPASS_UPDATE_POLICY_H
#include <stdint.h>
#include <stddef.h>
static inline uint32_t TGRead32(const uint8_t *p){return(uint32_t)p[0]|((uint32_t)p[1]<<8)|((uint32_t)p[2]<<16)|((uint32_t)p[3]<<24);}
// Accept only a complete, bounded TL help.getAppUpdate request. Never scan
// inside another request or interpret message, account or login methods.
static inline int TGIsUpdateRequest(const void *bytes,size_t length){
 if(!bytes||length<8||length>65536||(length&3))return 0;const uint8_t *p=(const uint8_t *)bytes;uint32_t method=TGRead32(p);unsigned strings=method==0x522d5a7dU?1:(method==0xc812ac7eU?4:0);if(!strings)return 0;size_t cursor=4;
 for(unsigned i=0;i<strings;i++){
  if(cursor>=length)return 0;size_t header=1,count=p[cursor];if(count==255)return 0;if(count==254){if(length-cursor<4)return 0;header=4;count=(size_t)p[cursor+1]|((size_t)p[cursor+2]<<8)|((size_t)p[cursor+3]<<16);if(count<254)return 0;}
  if(count>length-cursor-header)return 0;size_t total=header+count,padding=(4-(total&3))&3;if(padding>length-cursor-total)return 0;for(size_t j=0;j<padding;j++)if(p[cursor+total+j]!=0)return 0;cursor+=total+padding;
 }
 return cursor==length;
}
static const uint8_t TGNoAppUpdateBytes[4]={0x36,0x65,0x5a,0xc4};
// Known top-level help.AppUpdate constructors, across legacy and modern layers.
// Never scan inside a message or another response.
static inline int TGIsUpdateResponse(const void *bytes,size_t length){
 if(!bytes||length<4)return 0;uint32_t constructor=TGRead32((const uint8_t *)bytes);
 return constructor==0x8987f311U||constructor==0x1da7158fU||constructor==0xccbbce30U;
}
#endif
