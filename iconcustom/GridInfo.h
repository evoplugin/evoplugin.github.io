#ifndef EVOLUTION_GRID_INFO_H
#define EVOLUTION_GRID_INFO_H
#import "../shared/RuntimeGuard.h"
#include "Grid.h"
typedef struct {unsigned short columns,rows;} ICGrid;
static inline void ICSetIndex(id object,SEL selector,NSUInteger first,NSUInteger second,BOOL pair){
 NSInvocation *call=[NSInvocation invocationWithMethodSignature:[object methodSignatureForSelector:selector]];call.target=object;call.selector=selector;[call setArgument:&first atIndex:2];if(pair)[call setArgument:&second atIndex:3];[call invoke];
}
// Never mutate a grid object returned by SpringBoard. It may be shared with
// drag, persistence, widgets, rotation and other icon-layout clients.
static inline id ICCopyGridInfo(id original,ICGrid grid,const ICSize *sizes,unsigned count,const unsigned *positions){
 if(!original||!grid.columns||!grid.rows||grid.columns>16||grid.rows>16||count>256||![original conformsToProtocol:@protocol(NSCopying)])return nil;
 for(unsigned i=0;i<count;i++)if(!sizes[i].width||!sizes[i].height||positions[i]>=grid.columns*grid.rows||positions[i]%grid.columns+sizes[i].width>grid.columns||positions[i]/grid.columns+sizes[i].height>grid.rows)return nil;
 @try{
  id copy=[(id<NSCopying>)original copyWithZone:NULL];if(!copy||copy==original)return nil;
  EVType pair[]={EVUnsigned,EVUnsigned},single[]={EVUnsigned};
  SEL clear=NSSelectorFromString(@"clearAllIconAndGridCellIndexes"),forward=NSSelectorFromString(@"setIconIndex:forGridCellIndex:"),reverse=NSSelectorFromString(@"setGridCellIndex:forIconIndex:"),rows=NSSelectorFromString(@"setNumberOfUsedRows:"),columns=NSSelectorFromString(@"setNumberOfUsedColumns:");
  if(!EVMethodMatches([copy class],clear,NO,EVVoid,NULL,0)||!EVMethodMatches([copy class],forward,NO,EVVoid,pair,2)||!EVMethodMatches([copy class],reverse,NO,EVVoid,pair,2)||!EVMethodMatches([copy class],rows,NO,EVVoid,single,1)||!EVMethodMatches([copy class],columns,NO,EVVoid,single,1))return nil;
  NSInvocation *reset=[NSInvocation invocationWithMethodSignature:[copy methodSignatureForSelector:clear]];reset.target=copy;reset.selector=clear;[reset invoke];NSUInteger usedRows=0,usedColumns=0;
  for(unsigned i=0;i<count;i++){
   usedRows=MAX(usedRows,positions[i]/grid.columns+sizes[i].height);usedColumns=MAX(usedColumns,positions[i]%grid.columns+sizes[i].width);
   for(unsigned y=0;y<sizes[i].height;y++)for(unsigned x=0;x<sizes[i].width;x++)ICSetIndex(copy,forward,i,positions[i]+y*grid.columns+x,YES);
   ICSetIndex(copy,reverse,positions[i],i,YES);
  }
  ICSetIndex(copy,rows,usedRows,0,NO);ICSetIndex(copy,columns,usedColumns,0,NO);return copy;
 }@catch(NSException *exception){return nil;}
}
#endif
