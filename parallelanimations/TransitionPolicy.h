#pragma once
#import "../shared/RuntimeGuard.h"
static inline BOOL PAGetObject(id target,SEL selector,id *value){
 if(!target||!EVMethodMatches(object_getClass(target),selector,NO,EVObject,NULL,0))return NO;
 *value=((id(*)(id,SEL))[target methodForSelector:selector])(target,selector);return YES;
}
static inline BOOL PAGetBool(id target,SEL selector,BOOL *value){
 if(!target||!EVMethodMatches(object_getClass(target),selector,NO,EVBool,NULL,0))return NO;
 *value=((BOOL(*)(id,SEL))[target methodForSelector:selector])(target,selector);return YES;
}
// Only ordinary, single-app/Home transitions. Unknown state fails closed.
static inline BOOL PAContextCanOverlap(id context,Class contextClass){
 if(!contextClass||![context isKindOfClass:contextClass])return NO;
 for(NSString *name in @[@"isBackground",@"isSceneless",@"isInLiveResize",@"prefersCrossfadeTransition"]){BOOL value=YES;if(!PAGetBool(context,NSSelectorFromString(name),&value)||value)return NO;}
 id request=nil,from=nil,to=nil,overlay=nil;
 if(!PAGetObject(context,NSSelectorFromString(@"request"),&request)||!request)return NO;
 BOOL main=NO,crossing=YES;
 if(!PAGetBool(request,NSSelectorFromString(@"isMainWorkspaceTransitionRequest"),&main)||!main||!PAGetBool(request,NSSelectorFromString(@"isCrossingDisplays"),&crossing)||crossing)return NO;
 if(!PAGetObject(request,NSSelectorFromString(@"transientOverlayContext"),&overlay)||overlay)return NO;
 if(!PAGetObject(context,NSSelectorFromString(@"previousApplicationSceneEntities"),&from)||!PAGetObject(context,NSSelectorFromString(@"applicationSceneEntities"),&to))return NO;
 return[from isKindOfClass:NSSet.class]&&[to isKindOfClass:NSSet.class]&&[from count]<=1&&[to count]<=1&&([from count]+[to count]>0);
}

