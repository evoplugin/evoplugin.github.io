#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#include <atomic>
#import "../shared/RuntimeGuard.h"
#import "ParserPolicy.h"
static std::atomic_bool TGEnabled(false),TGHideUpdates(true),TGLowPower(false);
static void TGLoad(void){CFStringRef domain=CFSTR("io.evolution.tgupdatebypass");CFPreferencesAppSynchronize(domain);Boolean exists=false;BOOL enabled=CFPreferencesGetAppBooleanValue(CFSTR("Enabled"),domain,&exists);TGEnabled.store(exists&&enabled);exists=false;BOOL hide=CFPreferencesGetAppBooleanValue(CFSTR("HideUpdateReminders"),domain,&exists);TGHideUpdates.store(exists?hide:YES);exists=false;BOOL low=CFPreferencesGetAppBooleanValue(CFSTR("LowPowerHints"),domain,&exists);TGLowPower.store(exists&&low);}
%group TGParser
%hook MTRequest
- (void)setPayload:(NSData *)payload metadata:(id)metadata shortMetadata:(id)shortMetadata responseParser:(TGResponseParser)parser{
 if(!parser||![payload isKindOfClass:NSData.class]||!TGIsUpdateRequest(payload.bytes,payload.length)){%orig;return;}
 TGResponseParser original=[parser copy];TGResponseParser wrapped=^id(NSData *data){return TGParseUpdateAnswer(original,data,TGEnabled.load()&&TGHideUpdates.load());};%orig(payload,metadata,shortMetadata,wrapped);
}
%end
%end
%group TGEnergy
%hook NSProcessInfo
- (BOOL)isLowPowerModeEnabled{return(TGEnabled.load()&&TGLowPower.load())?YES:%orig;}
%end
%end
static void TGInstall(void){static BOOL parser=NO,energy=NO;Class request=NSClassFromString(@"MTRequest");EVType arguments[]={EVObject,EVObject,EVObject,EVBlock};if(!parser&&EVMethodMatches(request,NSSelectorFromString(@"setPayload:metadata:shortMetadata:responseParser:"),NO,EVVoid,arguments,4)){parser=YES;%init(TGParser);}if(!energy&&EVMethodMatches(NSProcessInfo.class,@selector(isLowPowerModeEnabled),NO,EVBool,NULL,0)){energy=YES;%init(TGEnergy);}}
static void TGChanged(CFNotificationCenterRef center,void *observer,CFStringRef name,const void *object,CFDictionaryRef info){TGLoad();dispatch_async(dispatch_get_main_queue(),^{TGInstall();[NSNotificationCenter.defaultCenter postNotificationName:NSProcessInfoPowerStateDidChangeNotification object:NSProcessInfo.processInfo];});}
%ctor{TGLoad();TGInstall();[NSNotificationCenter.defaultCenter addObserverForName:NSBundleDidLoadNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){TGInstall();}];CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,TGChanged,CFSTR("io.evolution.tgupdatebypass/changed"),NULL,CFNotificationSuspensionBehaviorCoalesce);}
