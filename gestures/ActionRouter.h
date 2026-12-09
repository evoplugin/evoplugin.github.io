#ifndef EVOLUTION_ACTION_ROUTER_H
#define EVOLUTION_ACTION_ROUTER_H
#import "../shared/RuntimeGuard.h"
static inline id GPObject(id target,NSString *name,id argument,BOOL hasArgument) {
    SEL selector=NSSelectorFromString(name);EVType type[]={EVObject};
    if(!target||!EVMethodMatches(object_isClass(target)?(Class)target:[target class],selector,object_isClass(target),EVObject,type,hasArgument?1:0))return nil;
    NSInvocation *call=[NSInvocation invocationWithMethodSignature:[target methodSignatureForSelector:selector]];
    call.target=target;call.selector=selector;if(hasArgument)[call setArgument:&argument atIndex:2];
    @try{[call invoke];__unsafe_unretained id value=nil;[call getReturnValue:&value];return value;}@catch(NSException *exception){return nil;}
}
static inline id GPShared(NSString *name) {
    return GPObject(NSClassFromString(name),@"sharedInstance",nil,NO);
}
static inline BOOL GPNoArguments(id target,NSString *name) {
    SEL selector=NSSelectorFromString(name);
    if(!target||(!EVMethodMatches([target class],selector,NO,EVVoid,NULL,0)&&!EVMethodMatches([target class],selector,NO,EVBool,NULL,0)))return NO;
    NSInvocation *call=[NSInvocation invocationWithMethodSignature:[target methodSignatureForSelector:selector]];
    call.target=target;call.selector=selector;@try{[call invoke];if(EVMethodMatches([target class],selector,NO,EVBool,NULL,0)){BOOL accepted=NO;[call getReturnValue:&accepted];return accepted;}return YES;}@catch(NSException *exception){return NO;}
}
static inline BOOL GPControlCenterCommand(id target){SEL selector=NSSelectorFromString(@"presentAnimated:completion:");EVType types[]={EVBool,EVBlock};if(!target||!EVMethodMatches([target class],selector,NO,EVVoid,types,2))return NO;NSInvocation *call=[NSInvocation invocationWithMethodSignature:[target methodSignatureForSelector:selector]];call.target=target;call.selector=selector;BOOL animated=YES;id completion=nil;[call setArgument:&animated atIndex:2];[call setArgument:&completion atIndex:3];@try{[call invoke];return YES;}@catch(NSException *exception){return NO;}}
static inline BOOL GPSwitcherCommand(id target) {
    if(GPNoArguments(target,@"toggleSwitcherNoninteractively"))return YES;
    SEL selector=NSSelectorFromString(@"toggleSwitcherNoninteractivelyWithSource:");
    EVType sourceType[]={EVInteger};
    if(target&&EVMethodMatches([target class],selector,NO,EVVoid,sourceType,1)) {
        NSInvocation *call=[NSInvocation invocationWithMethodSignature:[target methodSignatureForSelector:selector]];
        call.target=target;call.selector=selector;NSInteger source=1;[call setArgument:&source atIndex:2];[call invoke];return YES;
    }
    selector=NSSelectorFromString(@"toggleMainSwitcherNoninteractivelyWithSource:animated:");
    EVType animatedTypes[]={EVInteger,EVBool};
    if(target&&EVMethodMatches([target class],selector,NO,EVVoid,animatedTypes,2)) {
        NSInvocation *call=[NSInvocation invocationWithMethodSignature:[target methodSignatureForSelector:selector]];
        call.target=target;call.selector=selector;NSInteger source=1;BOOL animated=YES;
        [call setArgument:&source atIndex:2];[call setArgument:&animated atIndex:3];[call invoke];return YES;
    }
    return NO;
}
#endif
