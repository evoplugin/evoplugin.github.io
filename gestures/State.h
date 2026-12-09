#import <Foundation/Foundation.h>
#import <CoreFoundation/CoreFoundation.h>
static BOOL GPEnabled=YES,GPBar=YES,GPLockButtons=YES,GPFlash=YES,GPCamera=YES,GPSwap=NO;
static BOOL GPBool(CFStringRef key,BOOL fallback){Boolean exists=false;BOOL value=CFPreferencesGetAppBooleanValue(key,CFSTR("io.evolution.gesturesplus"),&exists);return exists?value:fallback;}
static void GPLoad(void){CFPreferencesAppSynchronize(CFSTR("io.evolution.gesturesplus"));GPEnabled=GPBool(CFSTR("Enabled"),YES);GPBar=GPBool(CFSTR("HomeBar"),YES);GPLockButtons=GPBool(CFSTR("LockButtons"),YES);GPFlash=GPBool(CFSTR("Flashlight"),YES);GPCamera=GPBool(CFSTR("Camera"),YES);GPSwap=GPBool(CFSTR("SwapButtons"),NO);}
static void GPChanged(CFNotificationCenterRef center,void *observer,CFStringRef name,const void *object,CFDictionaryRef info){GPLoad();}
