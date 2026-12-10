#import "../TransitionPolicy.h"
#include <assert.h>
#include <stdio.h>
@interface Request:NSObject
@property BOOL main,crossing;
@property(strong) id transientOverlayContext;
-(BOOL)isMainWorkspaceTransitionRequest;-(BOOL)isCrossingDisplays;
@end
@implementation Request
-(BOOL)isMainWorkspaceTransitionRequest{return self.main;}-(BOOL)isCrossingDisplays{return self.crossing;}
@end
@interface Context:NSObject
@property BOOL background,sceneless,liveResize,prefersCrossfadeTransition;
@property(strong) Request *request;
@property(strong) NSSet *previousApplicationSceneEntities,*applicationSceneEntities;
-(BOOL)isBackground;-(BOOL)isSceneless;-(BOOL)isInLiveResize;
@end
@implementation Context
-(BOOL)isBackground{return self.background;}-(BOOL)isSceneless{return self.sceneless;}-(BOOL)isInLiveResize{return self.liveResize;}
@end
int main(void){@autoreleasepool{
 Context *c=[Context new];c.request=[Request new];c.request.main=YES;c.previousApplicationSceneEntities=[NSSet set];c.applicationSceneEntities=[NSSet setWithObject:@"app"];
 assert(PAContextCanOverlap(c,Context.class));c.previousApplicationSceneEntities=[NSSet setWithObject:@"other"];assert(PAContextCanOverlap(c,Context.class));
 c.applicationSceneEntities=[NSSet set];assert(PAContextCanOverlap(c,Context.class));c.previousApplicationSceneEntities=[NSSet set];assert(!PAContextCanOverlap(c,Context.class));
 c.applicationSceneEntities=[NSSet setWithObjects:@1,@2,nil];assert(!PAContextCanOverlap(c,Context.class));c.applicationSceneEntities=[NSSet setWithObject:@1];
 c.request.transientOverlayContext=[NSObject new];assert(!PAContextCanOverlap(c,Context.class));c.request.transientOverlayContext=nil;
 c.request.crossing=YES;assert(!PAContextCanOverlap(c,Context.class));c.request.crossing=NO;
 c.background=YES;assert(!PAContextCanOverlap(c,Context.class));c.background=NO;c.sceneless=YES;assert(!PAContextCanOverlap(c,Context.class));c.sceneless=NO;
 c.liveResize=YES;assert(!PAContextCanOverlap(c,Context.class));c.liveResize=NO;c.prefersCrossfadeTransition=YES;assert(!PAContextCanOverlap(c,Context.class));c.prefersCrossfadeTransition=NO;
 assert(!PAContextCanOverlap([NSObject new],NSObject.class)&&!PAContextCanOverlap(c,Nil));
 assert(PAContextCanOverlap(c,Context.class));puts("ParallelAnimations: app/Home transition gate, overlays, multiwindow, background, cross-display and unknown-ABI exclusions passed.");
}return 0;}

