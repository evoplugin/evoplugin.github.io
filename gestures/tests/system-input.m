#import "../SystemInput.h"
#include <assert.h>
#include <stdio.h>
#include <stdlib.h>
@interface InputFixture:NSObject
@property(nonatomic,strong) id recognizer,identity;
@property NSUInteger added,removed;
- (void)addGestureRecognizer:(id)recognizer toDisplayWithIdentity:(id)identity;
- (void)removeGestureRecognizer:(id)recognizer fromDisplayWithIdentity:(id)identity;
- (id)windowForSystemGesturesForDisplayWithIdentity:(id)identity;
@end
@implementation InputFixture
- (void)addGestureRecognizer:(id)recognizer toDisplayWithIdentity:(id)identity{self.recognizer=recognizer;self.identity=identity;self.added++;}
- (void)removeGestureRecognizer:(id)recognizer fromDisplayWithIdentity:(id)identity{assert(self.recognizer==recognizer&&self.identity==identity);self.removed++;}
- (id)windowForSystemGesturesForDisplayWithIdentity:(id)identity{return identity;}
@end
@interface WrongInput:NSObject
- (void)addGestureRecognizer:(id)recognizer toDisplayWithIdentity:(NSInteger)identity;
@end
@implementation WrongInput
- (void)addGestureRecognizer:(id)recognizer toDisplayWithIdentity:(NSInteger)identity{abort();}
@end
int main(void){@autoreleasepool{InputFixture *f=[InputFixture new];id recognizer=[NSObject new],identity=[NSObject new];assert(GPInputReady(f));assert(GPInputCall(f,@"addGestureRecognizer:toDisplayWithIdentity:",recognizer,identity));assert(f.added==1&&f.recognizer==recognizer&&f.identity==identity);assert(GPObject(f,@"windowForSystemGesturesForDisplayWithIdentity:",identity,YES)==identity);assert(GPInputCall(f,@"removeGestureRecognizer:fromDisplayWithIdentity:",recognizer,identity));assert(f.removed==1);assert(!GPInputReady([WrongInput new]));assert(!GPInputCall([WrongInput new],@"addGestureRecognizer:toDisplayWithIdentity:",recognizer,identity));assert(!GPInputCall(f,@"missing",recognizer,identity));assert(!GPInputCall(f,@"addGestureRecognizer:toDisplayWithIdentity:",recognizer,nil));puts("System gesture registration: correct display, removal, missing APIs and ABI mismatch passed.");}return 0;}
