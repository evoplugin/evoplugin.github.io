#import <UIKit/UIKit.h>
#import "../State.h"
%hook UIViewController
- (BOOL)prefersHomeIndicatorAutoHidden{return GPEnabled&&GPBar?NO:%orig;}
%end
%ctor{GPLoad();CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,GPChanged,CFSTR("io.evolution.gesturesplus/changed"),NULL,CFNotificationSuspensionBehaviorCoalesce);}
