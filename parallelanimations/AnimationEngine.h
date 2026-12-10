#pragma once
#import <Foundation/Foundation.h>
#import <QuartzCore/QuartzCore.h>
#include <math.h>
#include <string.h>

static inline BOOL PAGate(BOOL enabled,BOOL conflict,BOOL onMain,BOOL reduceMotion){return enabled&&!conflict&&onMain&&!reduceMotion;}

// Preserve the system's timeline, callbacks, animation keys and model values.
static inline BOOL PATimingEligible(CAAnimation *animation) {
    return animation && isfinite(animation.duration) && animation.duration >= .08 && animation.duration <= 1.6 &&
        animation.speed == 1 && animation.timeOffset == 0 && !animation.autoreverses &&
        animation.repeatCount == 0 && animation.repeatDuration == 0 && isfinite(animation.beginTime);
}
static inline BOOL PAPropertyAllowed(NSString *path) {
    static NSSet *paths; static dispatch_once_t once;
    dispatch_once(&once, ^{paths=[NSSet setWithArray:@[@"position",@"position.x",@"position.y",@"bounds",@"bounds.size",@"bounds.size.width",@"bounds.size.height",@"transform",@"transform.scale",@"transform.scale.x",@"transform.scale.y",@"transform.translation.x",@"transform.translation.y",@"opacity",@"cornerRadius"]];});
    return path && [paths containsObject:path];
}
static inline BOOL PAValueValid(NSString *path,id value) {
    if ([value isKindOfClass:NSNumber.class]) return PAPropertyAllowed(path)&&![path isEqualToString:@"position"]&&![path isEqualToString:@"bounds"]&&![path isEqualToString:@"bounds.size"]&&![path isEqualToString:@"transform"]&&isfinite([value doubleValue]);
    if (![value isKindOfClass:NSValue.class]) return NO;
    const char *type=[value objCType];
    if ([path isEqualToString:@"position"]) {
        if(strcmp(type,@encode(CGPoint)))return NO;CGPoint p;[value getValue:&p];return isfinite(p.x)&&isfinite(p.y);
    }
    if ([path isEqualToString:@"bounds.size"]) {
        if(strcmp(type,@encode(CGSize)))return NO;CGSize s;[value getValue:&s];return isfinite(s.width)&&isfinite(s.height);
    }
    if ([path isEqualToString:@"bounds"]) {
        if(strcmp(type,@encode(CGRect)))return NO;CGRect r;[value getValue:&r];return isfinite(r.origin.x)&&isfinite(r.origin.y)&&isfinite(r.size.width)&&isfinite(r.size.height);
    }
    if ([path isEqualToString:@"transform"]) {
        if(strcmp(type,@encode(CATransform3D)))return NO;CATransform3D t;[value getValue:&t];
        CGFloat fields[]={t.m11,t.m12,t.m13,t.m14,t.m21,t.m22,t.m23,t.m24,t.m31,t.m32,t.m33,t.m34,t.m41,t.m42,t.m43,t.m44};
        for(unsigned i=0;i<16;i++)if(!isfinite(fields[i]))return NO;return YES;
    }
    return NO;
}
static inline BOOL PABasicEligible(CABasicAnimation *animation) {
    return PATimingEligible(animation) && PAPropertyAllowed(animation.keyPath) &&
        !animation.additive && !animation.cumulative && !animation.byValue && !animation.valueFunction;
}
static inline CABasicAnimation *PAMatchingBasic(CAAnimation *old,NSString *path,unsigned depth) {
    if(depth>2 || !PATimingEligible(old))return nil;
    if([old isKindOfClass:CABasicAnimation.class]) {
        CABasicAnimation *basic=(CABasicAnimation*)old;
        return PABasicEligible(basic)&&[basic.keyPath isEqualToString:path]?basic:nil;
    }
    if(![old isKindOfClass:CAAnimationGroup.class])return nil;
    NSArray *children=((CAAnimationGroup*)old).animations;if(children.count>16)return nil;
    CABasicAnimation *match=nil;
    for(CAAnimation *child in children){
        if(child.beginTime!=0)continue;
        CABasicAnimation *found=PAMatchingBasic(child,path,depth+1);
        if(found){if(match)return nil;match=found;}
    }
    return match;
}
static inline CAAnimation *PAAdaptNode(CAAnimation *input,CAAnimation *old,CALayer *presentation,
                                      BOOL continuity,BOOL soft,double damping,unsigned depth) {
    if(depth>2 || !PATimingEligible(input))return input;
    if([input isKindOfClass:CAAnimationGroup.class]) {
        NSArray *children=((CAAnimationGroup*)input).animations;if(!children.count||children.count>16)return input;
        BOOL changed=NO;NSMutableArray *adjusted=[NSMutableArray arrayWithCapacity:children.count];
        for(CAAnimation *child in children){
            CAAnimation *result=child.beginTime==0?PAAdaptNode(child,old,presentation,continuity,soft,damping,depth+1):child;
            changed|=result!=child;[adjusted addObject:result];
        }
        if(!changed)return input;CAAnimationGroup *copy=[input copy];copy.animations=adjusted;return copy;
    }
    if(![input isKindOfClass:CABasicAnimation.class]||!PABasicEligible((CABasicAnimation*)input))return input;
    CABasicAnimation *basic=(CABasicAnimation*)input,*copy=nil;
    if(continuity && presentation && PAMatchingBasic(old,basic.keyPath,0)) {
        @try {
            id value=[presentation valueForKeyPath:basic.keyPath];
            if(PAValueValid(basic.keyPath,value)) {
                copy=[basic copy];copy.fromValue=value;
            }
        } @catch(NSException *exception) { (void)exception; }
    }
    if(soft) {
        if([basic isKindOfClass:CASpringAnimation.class]) {
            CASpringAnimation *spring=(CASpringAnimation*)basic;
            if(isfinite(spring.mass)&&spring.mass>0&&isfinite(spring.stiffness)&&spring.stiffness>0&&isfinite(spring.damping)&&isfinite(spring.initialVelocity)){
                double ratio=isfinite(damping)?fmax(.88,fmin(1.08,damping)):.98;
                double value=2*sqrt(spring.mass*spring.stiffness)*ratio;
                if(isfinite(value)&&value>0){if(!copy)copy=[basic copy];((CASpringAnimation*)copy).damping=value;}
            }
        } else {
            if(!copy)copy=[basic copy];copy.timingFunction=[CAMediaTimingFunction functionWithControlPoints:.22 :.75 :.20 :1];
        }
    }
    return copy?:input;
}

