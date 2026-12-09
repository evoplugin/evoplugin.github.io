#import "../ActionRouter.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
@interface ActionFixture:NSObject
@property NSInteger calls,source;
@property BOOL animated;
- (BOOL)clickedMenuButton;
- (void)toggleMainSwitcherNoninteractivelyWithSource:(NSInteger)source animated:(BOOL)animated;
- (NSInteger)wrongReturn;
- (void)presentAnimated:(BOOL)animated completion:(void (^)(void))completion;
@end
@implementation ActionFixture
- (BOOL)clickedMenuButton{self.calls++;return YES;}
- (void)toggleMainSwitcherNoninteractivelyWithSource:(NSInteger)source animated:(BOOL)animated{self.calls++;self.source=source;self.animated=animated;}
- (NSInteger)wrongReturn{self.calls++;return 0;}
- (void)presentAnimated:(BOOL)animated completion:(void (^)(void))completion{assert(completion==nil);self.calls++;self.animated=animated;}
@end
@interface WrongActionFixture:NSObject
- (void)toggleSwitcherNoninteractivelyWithSource:(id)source;
@end
@implementation WrongActionFixture
- (void)toggleSwitcherNoninteractivelyWithSource:(id)source{abort();}
@end
int main(void){@autoreleasepool{
 ActionFixture *f=[ActionFixture new];assert(!GPNoArguments(f,@"missing"));assert(f.calls==0);
 assert(!GPNoArguments(f,@"wrongReturn"));assert(f.calls==0);
 assert(GPNoArguments(f,@"clickedMenuButton"));assert(f.calls==1);
 assert(GPSwitcherCommand(f));assert(f.calls==2&&f.source==1&&f.animated);
 assert(GPControlCenterCommand(f));assert(f.calls==3&&f.animated);
 assert(!GPSwitcherCommand([WrongActionFixture new]));assert(!GPShared(@"MissingSystemClass"));
 assert(!class_getInstanceMethod(ActionFixture.class,NSSelectorFromString(@"missing")));
 puts("Action router: missing commands, mismatched ABI and native source/animation arguments passed.");
}return 0;}
