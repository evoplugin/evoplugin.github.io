#ifndef EVOLUTION_SYSTEM_INPUT_H
#define EVOLUTION_SYSTEM_INPUT_H
#import "ActionRouter.h"
static inline BOOL GPInputCall(id manager,NSString *name,id recognizer,id identity) {
    if(!manager||!recognizer||!identity)return NO;
    SEL selector=NSSelectorFromString(name);EVType types[]={EVObject,EVObject};
    if(!EVMethodMatches([manager class],selector,NO,EVVoid,types,2))return NO;
    NSInvocation *call=[NSInvocation invocationWithMethodSignature:[manager methodSignatureForSelector:selector]];
    call.target=manager;call.selector=selector;[call setArgument:&recognizer atIndex:2];[call setArgument:&identity atIndex:3];
    @try{[call invoke];return YES;}@catch(NSException *exception){return NO;}
}
static inline BOOL GPInputReady(id manager) {
    EVType types[]={EVObject,EVObject};
    return manager&&EVMethodMatches([manager class],NSSelectorFromString(@"addGestureRecognizer:toDisplayWithIdentity:"),NO,EVVoid,types,2)
      &&EVMethodMatches([manager class],NSSelectorFromString(@"removeGestureRecognizer:fromDisplayWithIdentity:"),NO,EVVoid,types,2)
      &&EVMethodMatches([manager class],NSSelectorFromString(@"windowForSystemGesturesForDisplayWithIdentity:"),NO,EVObject,types,1);
}
#endif
