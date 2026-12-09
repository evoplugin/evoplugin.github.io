#ifndef EVOLUTION_ICON_GRID_H
#define EVOLUTION_ICON_GRID_H
#include <stddef.h>
typedef struct { unsigned short width,height; } ICSize;
/* Plan first; callers only replace the native map after every icon fits. */
static inline int ICPack(unsigned cols,unsigned rows,const ICSize *sizes,unsigned count,unsigned *positions){
 if(!cols||!rows||cols>16||rows>16||count>256)return 0;
 unsigned char used[256]={0};
 for(unsigned i=0;i<count;i++){
  unsigned w=sizes[i].width,h=sizes[i].height;int found=0;
  if(!w||!h||w>cols||h>rows)return 0;
  for(unsigned y=0;y+h<=rows&&!found;y++)for(unsigned x=0;x+w<=cols&&!found;x++){
   int free=1;for(unsigned dy=0;dy<h&&free;dy++)for(unsigned dx=0;dx<w;dx++)if(used[(y+dy)*cols+x+dx]){free=0;break;}
   if(!free)continue;positions[i]=y*cols+x;
   for(unsigned dy=0;dy<h;dy++)for(unsigned dx=0;dx<w;dx++)used[(y+dy)*cols+x+dx]=1;
   found=1;
  }
  if(!found)return 0;
 }
 return 1;
}
#endif
