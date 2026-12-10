#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <CoreImage/CoreImage.h>
#import <AudioToolbox/AudioToolbox.h>
#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <objc/runtime.h>
#import <mach-o/dyld.h>
#import <substrate.h>
#include <stdatomic.h>
#include <stdbool.h>
#import "../Shared/LGSharedSupport.h"
#import "../Shared/LGGlassKit.h"
#import "../Shared/LGLiveBackdropView.h"
#import "../Shared/NewOSRuntimeGuard.h"
#import "../Shared/NewOSImageAppearance.h"
#import "../Shared/NewOSPolicy.h"
@interface SBIconImageView:UIView
-(UIImage*)contentsImage;-(UIImage*)displayedImage;-(UIImage*)squareContentsImage;
@end
@interface CAMBottomBar:UIView @end
@interface CAMTopBar:UIView @end
@interface CAMModeDial:UIView @end
@interface PSGAboutController:PSListController @end

static BOOL NOSOn(NSString *key){return LG_globalEnabled()&&LG_prefBool(key,NO);}
static char NOSImageSourceKey;
static UIImage *NOSIcon(UIImage *input){
 if(![input isKindOfClass:UIImage.class])return input;UIImage *source=objc_getAssociatedObject(input,&NOSImageSourceKey)?:input;
 NSInteger mode=LG_prefInteger(@"NewOS.IconMode",0);if(!LG_globalEnabled()||mode<1||mode>3||!source.CGImage)return source;
 unsigned rgb=(unsigned)LG_prefInteger(@"NewOS.IconRGB",0x75ded0)&0xffffff;
 NSString *key=[NSString stringWithFormat:@"%ld-%u",(long)mode,rgb];
 static NSCache *cache;static dispatch_once_t once;dispatch_once(&once,^{cache=[NSCache new];cache.countLimit=128;cache.totalCostLimit=16*1024*1024;});
 NSDictionary *record=[cache objectForKey:source];if([record[@"key"]isEqualToString:key])return record[@"image"];
 CGImageRef image=NULL;
 if(mode==2){
  CIImage *ci=[CIImage imageWithCGImage:source.CGImage];CIFilter *color=[CIFilter filterWithName:@"CIColorControls"];
  [color setValue:ci forKey:kCIInputImageKey];[color setValue:@0 forKey:kCIInputSaturationKey];[color setValue:@.08 forKey:kCIInputBrightnessKey];
  CIFilter *alpha=[CIFilter filterWithName:@"CIColorMatrix"];[alpha setValue:color.outputImage forKey:kCIInputImageKey];[alpha setValue:[CIVector vectorWithX:0 Y:0 Z:0 W:.4]forKey:@"inputAVector"];
  static CIContext *context;static dispatch_once_t contextOnce;dispatch_once(&contextOnce,^{context=[CIContext contextWithOptions:nil];});
  if(alpha.outputImage)image=[context createCGImage:alpha.outputImage fromRect:ci.extent];
 }else image=ICCreateAppearance(source.CGImage,mode,rgb,NO);
 if(!image)return source;
 UIImage *result=[UIImage imageWithCGImage:image scale:source.scale orientation:source.imageOrientation];CGImageRelease(image);
 objc_setAssociatedObject(result,&NOSImageSourceKey,source,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 [cache setObject:@{@"key":key,@"image":result}forKey:source cost:CGImageGetWidth(source.CGImage)*CGImageGetHeight(source.CGImage)*8];return result;
}
%group NOSContents
%hook SBIconImageView
-(UIImage*)contentsImage{return NOSIcon(%orig);}
%end
%end
%group NOSDisplayed
%hook SBIconImageView
-(UIImage*)displayedImage{return NOSIcon(%orig);}
%end
%end
%group NOSSquare
%hook SBIconImageView
-(UIImage*)squareContentsImage{return NOSIcon(%orig);}
%end
%end

%group NOSMotion
%hook CALayer
-(void)addAnimation:(CAAnimation*)animation forKey:(NSString*)key{
 if([objc_getAssociatedObject(CALayer.class,(const void*)NSSelectorFromString(@"evolutionParallelAnimationsOwnsMotion"))boolValue]){%orig;return;}
 if(!NOSOn(@"NewOS.MotionEnabled")||UIAccessibilityIsReduceMotionEnabled()||![animation isKindOfClass:CAAnimation.class]||self.speed<=0||self.timeOffset!=0||animation.speed<=0||animation.timeOffset!=0||animation.repeatCount!=0||animation.repeatDuration!=0){%orig;return;}
 double scale=LG_prefFloat(@"NewOS.AnimationScale",.85),duration=NOSDuration(animation.duration,scale,YES,NO);
 if(duration==animation.duration){%orig;return;}
 CAAnimation *copy=[animation copy];copy.speed=animation.speed*(animation.duration/duration);
 if([copy isKindOfClass:CASpringAnimation.class]){CASpringAnimation *spring=(CASpringAnimation*)copy;spring.damping=fmin(1000,fmax(.01,spring.damping*1.04));}
 %orig(copy,key);
}
%end
%end

static char NOSCameraGlassKey,NOSCameraBackgroundKey,NOSCameraHiddenKey;
static void NOSCamera(UIView *bar){
 LGLiveBackdropView *glass=objc_getAssociatedObject(bar,&NOSCameraGlassKey);
 if(!NOSOn(@"NewOS.CameraEnabled")||!bar.window){
  [glass removeFromSuperview];objc_setAssociatedObject(bar,&NOSCameraGlassKey,nil,OBJC_ASSOCIATION_ASSIGN);
  UIColor *background=objc_getAssociatedObject(bar,&NOSCameraBackgroundKey);if(background){bar.backgroundColor=background;objc_setAssociatedObject(bar,&NOSCameraBackgroundKey,nil,OBJC_ASSOCIATION_ASSIGN);}
  for(UIView *child in bar.subviews){NSNumber *alpha=objc_getAssociatedObject(child,&NOSCameraHiddenKey);if(alpha){child.alpha=alpha.doubleValue;objc_setAssociatedObject(child,&NOSCameraHiddenKey,nil,OBJC_ASSOCIATION_ASSIGN);}}
  return;
 }
 if(!glass){
  objc_setAssociatedObject(bar,&NOSCameraBackgroundKey,bar.backgroundColor?:UIColor.clearColor,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
  glass=LGCreateRegisteredGlass(bar.bounds,nil,@"Camera");if(!glass)return;glass.userInteractionEnabled=NO;
  objc_setAssociatedObject(bar,&NOSCameraGlassKey,glass,OBJC_ASSOCIATION_RETAIN_NONATOMIC);[bar insertSubview:glass atIndex:0];
 }
 bar.backgroundColor=UIColor.clearColor;glass.frame=bar.bounds;glass.layer.cornerRadius=22;glass.layer.cornerCurve=kCACornerCurveContinuous;glass.clipsToBounds=YES;
 for(UIView *child in bar.subviews){if(child==glass)continue;NSString *name=NSStringFromClass(child.class);if([name containsString:@"Backdrop"]){if(!objc_getAssociatedObject(child,&NOSCameraHiddenKey))objc_setAssociatedObject(child,&NOSCameraHiddenKey,@(child.alpha),OBJC_ASSOCIATION_RETAIN_NONATOMIC);child.alpha=0;}}
}
%group NOSCameraBottom
%hook CAMBottomBar
-(void)layoutSubviews{%orig;NOSCamera((UIView*)self);}
%end
%end
%group NOSCameraTop
%hook CAMTopBar
-(void)layoutSubviews{%orig;NOSCamera((UIView*)self);}
%end
%end
%group NOSCameraDial
%hook CAMModeDial
-(void)layoutSubviews{%orig;NOSCamera((UIView*)self);}
%end
%end

static BOOL NOSIsVersionCell(NSString *identifier,NSString *title){
 static NSSet *ids,*titles;static dispatch_once_t once;dispatch_once(&once,^{ids=[NSSet setWithArray:@[@"VERSION",@"SOFTWARE_VERSION",@"OS_VERSION",@"ProductVersion",@"IOS_VERSION"]];titles=[NSSet setWithArray:@[@"iOS Version",@"Software Version",@"Версия iOS",@"Версия ПО",@"Версія iOS"]];});
 return[ids containsObject:identifier?:@""]||[titles containsObject:title?:@""];
}
%group NOSAbout
%hook PSGAboutController
-(UITableViewCell*)tableView:(UITableView*)table cellForRowAtIndexPath:(NSIndexPath*)path{
 UITableViewCell *cell=%orig;if(!NOSOn(@"NewOS.VersionDisplay"))return cell;
 NSString *identifier=nil;SEL selector=NSSelectorFromString(@"specifierAtIndexPath:");EVType args[]={EVObject};
 if(EVMethodMatches(self.class,selector,NO,EVObject,args,1)){PSSpecifier *specifier=((id(*)(id,SEL,id))[self methodForSelector:selector])(self,selector,path);identifier=[specifier propertyForKey:@"id"]?:specifier.identifier;}
 if(NOSIsVersionCell(identifier,cell.textLabel.text)){
  cell.detailTextLabel.text=@"26.7.3";
  NSString *actual=UIDevice.currentDevice.systemVersion;NSMutableArray<UIView*> *views=[cell.contentView.subviews mutableCopy];
  for(NSUInteger i=0;i<views.count&&i<128;i++){UIView *view=views[i];if([view isKindOfClass:UILabel.class]){UILabel *label=(UILabel*)view;if([label.text isEqualToString:actual]||[label.text hasPrefix:[actual stringByAppendingString:@" ("]])label.text=@"26.7.3";}[views addObjectsFromArray:view.subviews];}
 }
 return cell;
}
%end
%end

static void(*NOSOriginalSound)(SystemSoundID);static void(*NOSOriginalSoundCompletion)(SystemSoundID,void(^)(void));
static SystemSoundID NOSTones[2];
static SystemSoundID NOSRemap(SystemSoundID sound){
 int slot=NOSSoundSlot(sound);if(slot<0||!NOSOn(@"NewOS.SoundsEnabled"))return sound;
 static dispatch_once_t once;dispatch_once(&once,^{
  for(int i=0;i<2;i++){NSString *name=i?@"unlock.wav":@"lock.wav";for(NSString *base in @[@"/var/jb/Library/Application Support/NewOS/Sounds",@"/Library/Application Support/NewOS/Sounds"]){NSString *path=[base stringByAppendingPathComponent:name];if([NSFileManager.defaultManager fileExistsAtPath:path]&&AudioServicesCreateSystemSoundID((__bridge CFURLRef)[NSURL fileURLWithPath:path],&NOSTones[i])==noErr){UInt32 yes=1;AudioServicesSetProperty(kAudioServicesPropertyIsUISound,sizeof(NOSTones[i]),&NOSTones[i],sizeof(yes),&yes);break;}}}
 });
 return NOSTones[slot]?:sound;
}
static void NOSPlay(SystemSoundID sound){if(NOSOriginalSound)NOSOriginalSound(NOSRemap(sound));}
static void NOSPlayCompletion(SystemSoundID sound,void(^completion)(void)){if(NOSOriginalSoundCompletion)NOSOriginalSoundCompletion(NOSRemap(sound),completion);else if(completion)completion();}
static void NOSInstall(void){
 if(NSProcessInfo.processInfo.operatingSystemVersion.majorVersion!=17)return;
 static BOOL contents=NO,displayed=NO,square=NO,motion=NO,bottom=NO,top=NO,dial=NO,about=NO,sounds=NO;
 BOOL spring=LGIsSpringBoardProcess(),camera=[LGMainBundleIdentifier()isEqualToString:@"com.apple.camera"];
 Class image=NSClassFromString(@"SBIconImageView");
 if(spring&&!contents&&EVMethodMatches(image,@selector(contentsImage),NO,EVObject,NULL,0)){contents=YES;%init(NOSContents);}
 if(spring&&!displayed&&EVMethodMatches(image,@selector(displayedImage),NO,EVObject,NULL,0)){displayed=YES;%init(NOSDisplayed);}
 if(spring&&!square&&EVMethodMatches(image,@selector(squareContentsImage),NO,EVObject,NULL,0)){square=YES;%init(NOSSquare);}
 EVType pair[]={EVObject,EVObject};if(spring&&!motion&&EVMethodMatches(CALayer.class,@selector(addAnimation:forKey:),NO,EVVoid,pair,2)){motion=YES;%init(NOSMotion);}
 if(camera&&!bottom&&EVMethodMatches(NSClassFromString(@"CAMBottomBar"),@selector(layoutSubviews),NO,EVVoid,NULL,0)){bottom=YES;%init(NOSCameraBottom);}
 if(camera&&!top&&EVMethodMatches(NSClassFromString(@"CAMTopBar"),@selector(layoutSubviews),NO,EVVoid,NULL,0)){top=YES;%init(NOSCameraTop);}
 if(camera&&!dial&&EVMethodMatches(NSClassFromString(@"CAMModeDial"),@selector(layoutSubviews),NO,EVVoid,NULL,0)){dial=YES;%init(NOSCameraDial);}
 if(LGIsPreferencesProcess()&&!about&&EVMethodMatches(NSClassFromString(@"PSGAboutController"),@selector(tableView:cellForRowAtIndexPath:),NO,EVObject,pair,2)){about=YES;%init(NOSAbout);}
 if(spring&&!sounds){sounds=YES;MSHookFunction((void*)&AudioServicesPlaySystemSound,(void*)&NOSPlay,(void**)&NOSOriginalSound);MSHookFunction((void*)&AudioServicesPlaySystemSoundWithCompletion,(void*)&NOSPlayCompletion,(void**)&NOSOriginalSoundCompletion);}
}
static atomic_bool NOSInstallQueued=ATOMIC_VAR_INIT(false);
static void NOSImageAdded(const struct mach_header *header,intptr_t slide){if(atomic_exchange(&NOSInstallQueued,true))return;dispatch_async(dispatch_get_main_queue(),^{atomic_store(&NOSInstallQueued,false);NOSInstall();});}
%ctor{NOSInstall();_dyld_register_func_for_add_image(NOSImageAdded);}

