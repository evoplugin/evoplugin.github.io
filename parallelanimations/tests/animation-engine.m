#import "../AnimationEngine.h"
#import "../Scope.h"
#include <assert.h>
#include <stdio.h>
@interface PATestDelegate:NSObject<CAAnimationDelegate> @end
@implementation PATestDelegate @end
static CABasicAnimation *basic(NSString *key,id from,id to){CABasicAnimation *a=[CABasicAnimation animationWithKeyPath:key];a.fromValue=from;a.toValue=to;a.duration=.4;return a;}
int main(void){@autoreleasepool{
    CALayer *model=[CALayer layer],*rendered=[CALayer layer];model.opacity=1;rendered.opacity=.37;
    CABasicAnimation *old=basic(@"opacity",@0,@1),*next=basic(@"opacity",@1,@0);
    next.beginTime=10;PATestDelegate *delegate=[PATestDelegate new];next.delegate=delegate;
    CABasicAnimation *result=(CABasicAnimation*)PAAdaptNode(next,old,rendered,YES,NO,.98,0);
    assert(result!=next&&fabs([result.fromValue doubleValue]-.37)<1e-5);
    assert([next.fromValue isEqual:@1]&&[result.toValue isEqual:@0]);
    assert(result.duration==next.duration&&result.beginTime==10&&result.delegate==delegate&&result.speed==next.speed);
    assert(model.opacity==1&&fabs(rendered.opacity-.37)<1e-5);
    assert(PAAdaptNode(next,nil,rendered,YES,NO,.98,0)==next);
    assert(PAAdaptNode(next,old,rendered,NO,NO,.98,0)==next);
    assert(PAAdaptNode(next,basic(@"cornerRadius",@0,@20),rendered,YES,NO,.98,0)==next);
    CABasicAnimation *relative=basic(@"opacity",@0,nil);relative.byValue=@1;
    assert(PAAdaptNode(relative,old,rendered,YES,YES,.98,0)==relative);
    CABasicAnimation *additive=[next copy];additive.additive=YES;
    assert(PAAdaptNode(additive,old,rendered,YES,YES,.98,0)==additive);
    CABasicAnimation *paused=[next copy];paused.speed=0;
    assert(PAAdaptNode(paused,old,rendered,YES,YES,.98,0)==paused);
    CABasicAnimation *repeating=[next copy];repeating.repeatCount=HUGE_VALF;
    assert(PAAdaptNode(repeating,old,rendered,YES,YES,.98,0)==repeating);
    CABasicAnimation *longAnimation=[next copy];longAnimation.duration=30;
    assert(PAAdaptNode(longAnimation,old,rendered,YES,YES,.98,0)==longAnimation);
    CABasicAnimation *reversing=[next copy];reversing.autoreverses=YES;
    assert(PAAdaptNode(reversing,old,rendered,YES,YES,.98,0)==reversing);
    CAKeyframeAnimation *keyframes=[CAKeyframeAnimation animationWithKeyPath:@"position"];keyframes.duration=.4;
    assert(PAAdaptNode(keyframes,old,rendered,YES,YES,.98,0)==keyframes);
    CABasicAnimation *color=basic(@"backgroundColor",nil,nil);
    assert(PAAdaptNode(color,old,rendered,YES,YES,.98,0)==color);
    CASpringAnimation *spring=[CASpringAnimation animationWithKeyPath:@"transform.scale"];spring.duration=.5;spring.mass=1;spring.stiffness=200;spring.damping=12;spring.initialVelocity=.7;
    CASpringAnimation *soft=(CASpringAnimation*)PAAdaptNode(spring,nil,nil,NO,YES,.98,0);
    assert(soft!=spring&&soft.damping>spring.damping&&spring.damping==12&&soft.initialVelocity==.7&&soft.duration==spring.duration);
    rendered.position=CGPointMake(30,40);
    CABasicAnimation *position=basic(@"position",[NSValue valueWithPoint:NSMakePoint(0,0)],[NSValue valueWithPoint:NSMakePoint(100,100)]);
    CAAnimationGroup *group=[CAAnimationGroup animation];group.duration=.5;group.animations=@[old,position];
    CAAnimationGroup *newGroup=[group copy];newGroup.animations=@[basic(@"opacity",@1,@0),position];
    CAAnimationGroup *blended=(CAAnimationGroup*)PAAdaptNode(newGroup,group,rendered,YES,NO,.98,0);
    assert(blended!=newGroup&&blended.animations.count==2&&blended.duration==newGroup.duration);
    assert(fabs([((CABasicAnimation*)blended.animations[0]).fromValue doubleValue]-.37)<1e-5);
    CGPoint point;[((CABasicAnimation*)blended.animations[1]).fromValue getValue:&point];assert(point.x==30&&point.y==40);
    CABasicAnimation *delayed=[old copy];delayed.beginTime=.1;newGroup.animations=@[delayed];
    assert(PAAdaptNode(newGroup,group,rendered,YES,YES,.98,0)==newGroup);
    CAAnimationGroup *ambiguous=[group copy];ambiguous.animations=@[old,old];assert(!PAMatchingBasic(ambiguous,@"opacity",0));
    assert(!PAValueValid(@"position",@3)&&!PAValueValid(@"opacity",@(NAN))&&!PAPropertyAllowed(@"contents"));
    assert(PAGate(YES,NO,YES,NO)&&!PAGate(YES,NO,YES,YES)&&!PAGate(NO,NO,YES,NO)&&!PAGate(YES,YES,YES,NO)&&!PAGate(YES,NO,NO,NO));
    assert(PAClassRole(@"SBIconView")==1&&PAClassRole(@"SBSceneView")==2&&PAClassRole(@"UIView")==0);
    assert(PABlockedClassName(@"CCUIContentModuleContainerView")&&PABlockedClassName(@"CSCoverSheetView")&&PABlockedClassName(@"UIKeyboardImpl")&&!PABlockedClassName(@"SBIconView"));
    puts("ParallelAnimations: continuity, concurrent group channels, unchanged model/timing/delegate, input/repeat/relative/keyframe exclusions, spring bounds and scope passed.");
}return 0;}

