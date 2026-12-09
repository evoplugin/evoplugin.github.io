#ifndef EVOLUTION_ACTION_ROUTER_H
#define EVOLUTION_ACTION_ROUTER_H
#import "../shared/RuntimeGuard.h"
static inline id GPShared(NSString *name) {
    Class cls=NSClassFromString(name);SEL selector=NSSelectorFromString(@"sharedInstance");
    if(!EVMethodMatches(cls,selector,YES,EVObject,NULL,0))return nil;
    NSInvocation *call=[NSInvocation invocationWithMethodSignature:[cls methodSignatureForSelector:selector]];
    call.target=cls;call.selector=selector;[call invoke];
    __unsafe_unretained id value=nil;[call getReturnValue:&value];return value;
}
static inline BOOL GPNoArguments(id target,NSString *name) {
    SEL selector=NSSelectorFromString(name);
    if(!target||(!EVMethodMatches([target class],selector,NO,EVVoid,NULL,0)&&!EVMethodMatches([target class],selector,NO,EVBool,NULL,0)))return NO;
    NSInvocation *call=[NSInvocation invocationWithMethodSignature:[target methodSignatureForSelector:selector]];
    call.target=target;call.selector=selector;[call invoke];return YES;
}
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
