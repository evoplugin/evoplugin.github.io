#import <UIKit/UIKit.h>
#import <CoreImage/CoreImage.h>
#import <objc/runtime.h>
#import <CoreFoundation/CoreFoundation.h>
#import "Grid.h"
#include <stdlib.h>

typedef struct {unsigned short columns,rows;} ICGrid;
@interface SBIcon:NSObject
- (NSString *)applicationBundleID;
- (NSString *)uniqueIdentifier;
- (NSUInteger)gridSizeClass;
@end
@interface SBIconListModel:NSObject
- (NSArray *)icons;
- (ICGrid)gridSize;
- (ICGrid)gridSizeForGridSizeClass:(NSUInteger)kind;
@end
@interface SBIconListGridCellInfo:NSObject
- (ICGrid)gridSize;
- (void)clearAllIconAndGridCellIndexes;
- (void)setIconIndex:(NSUInteger)icon forGridCellIndex:(NSUInteger)cell;
- (void)setGridCellIndex:(NSUInteger)cell forIconIndex:(NSUInteger)icon;
@end
@interface SBIconListView:UIView
- (SBIconListModel *)model;
- (NSString *)iconLocation;
- (CGRect)iconLayoutRect;
- (void)setIconsNeedLayout:(BOOL)value;
- (void)layoutIconsIfNeeded;
@end
@interface SBIconView:UIView
- (SBIcon *)icon;
@end

static CFStringRef const ICDomain=CFSTR("io.evolution.iconcustom");
static NSMutableDictionary *ICWidths,*ICStyles;
static BOOL ICEnabled=YES,ICEditing=NO,ICGlass=YES;
static NSInteger ICMode=2;
static NSString *ICColor=@"#D8D8D8";
static NSHashTable *ICLists;
static char ICRootKey,ICMapKey,ICBaseWidthKey,ICBackgroundKey,ICHandleKey,ICOverlayKey,ICSignatureKey;
static id ICValue(id object,NSString *key){@try{return[object valueForKey:key];}@catch(NSException *exception){return nil;}}
static NSString *ICIdentifier(id icon){if([icon respondsToSelector:@selector(applicationBundleID)]){id value=[icon applicationBundleID];if([value isKindOfClass:NSString.class]&&[value length])return value;}return nil;}
static SBIconListView *ICList(UIView *view){Class cls=objc_getClass("SBIconListView");for(UIView *p=view.superview;p;p=p.superview)if(cls&&[p isKindOfClass:cls]&&[[ICValue(p,@"iconLocation") description] isEqual:@"SBIconLocationRoot"]){SBIconListView *list=(SBIconListView *)p;if([list.model respondsToSelector:@selector(gridSize)]&&[list respondsToSelector:@selector(iconLayoutRect)])return list;}return nil;}
static UIViewController *ICTop(void){UIViewController *v=UIApplication.sharedApplication.keyWindow.rootViewController;while(v.presentedViewController)v=v.presentedViewController;return v;}
static void ICMessage(NSString *text){UIAlertController *a=[UIAlertController alertControllerWithTitle:@"IconCustom" message:text preferredStyle:UIAlertControllerStyleAlert];[a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:nil]];[ICTop() presentViewController:a animated:YES completion:nil];}
static id ICPreference(CFStringRef key){return CFBridgingRelease(CFPreferencesCopyAppValue(key,ICDomain));}
static void ICRefresh(void){for(SBIconListView *list in ICLists){if([list respondsToSelector:@selector(setIconsNeedLayout:)])[list setIconsNeedLayout:YES];[list setNeedsLayout];if([list respondsToSelector:@selector(layoutIconsIfNeeded)])[list layoutIconsIfNeeded];}}
static void ICLoad(void){CFPreferencesAppSynchronize(ICDomain);id enabled=ICPreference(CFSTR("Enabled"));ICEnabled=enabled?[enabled boolValue]:YES;id widths=ICPreference(CFSTR("Widths")),styles=ICPreference(CFSTR("StyleOverrides"));ICWidths=[widths isKindOfClass:NSDictionary.class]?[widths mutableCopy]:[NSMutableDictionary new];ICStyles=[styles isKindOfClass:NSDictionary.class]?[styles mutableCopy]:[NSMutableDictionary new];id mode=ICPreference(CFSTR("Mode"));ICMode=mode?[mode integerValue]:2;id color=ICPreference(CFSTR("Color"));ICColor=[color isKindOfClass:NSString.class]?color:@"#D8D8D8";id glass=ICPreference(CFSTR("Glass"));ICGlass=glass?[glass boolValue]:YES;}
static void ICStore(CFStringRef key,id value){CFPreferencesSetAppValue(key,(__bridge CFPropertyListRef)value,ICDomain);CFPreferencesAppSynchronize(ICDomain);ICLoad();ICRefresh();}
static NSDictionary *ICStyle(NSString *identifier){NSDictionary *entry=[ICStyles[identifier] isKindOfClass:NSDictionary.class]?ICStyles[identifier]:@{};return@{@"mode":entry[@"mode"]?:@(ICMode),@"color":entry[@"color"]?:ICColor,@"glass":entry[@"glass"]?:@(ICGlass)};}
static unsigned ICSpan(id icon){id value=ICWidths[ICIdentifier(icon)?:@""];unsigned w=[value isKindOfClass:NSNumber.class]?[value unsignedIntValue]:1;return w==2||w==4?w:1;}
static BOOL ICPlan(SBIconListModel *model,ICGrid grid,ICSize *sizes,unsigned *positions){NSArray *icons=[model icons];if(icons.count>256)return NO;for(unsigned i=0;i<icons.count;i++){SBIcon *icon=icons[i];ICGrid native={1,1};if([model respondsToSelector:@selector(gridSizeForGridSizeClass:)]&&[icon respondsToSelector:@selector(gridSizeClass)])native=[model gridSizeForGridSizeClass:icon.gridSizeClass];sizes[i]=(ICSize){native.columns,native.rows};if(native.columns==1&&native.rows==1&&ICIdentifier(icon))sizes[i].width=ICSpan(icon);}return ICPack(grid.columns,grid.rows,sizes,(unsigned)icons.count,positions);}
static void ICSetStyle(NSString *identifier,NSString *key,id value){if(identifier){NSMutableDictionary *style=[ICStyles[identifier] isKindOfClass:NSDictionary.class]?[ICStyles[identifier] mutableCopy]:[NSMutableDictionary new];style[key]=value;ICStyles[identifier]=style;ICStore(CFSTR("StyleOverrides"),ICStyles);}else{for(NSString *item in [ICStyles.allKeys copy]){NSMutableDictionary *style=[ICStyles[item] isKindOfClass:NSDictionary.class]?[ICStyles[item] mutableCopy]:[NSMutableDictionary new];[style removeObjectForKey:key];if(style.count)ICStyles[item]=style;else[ICStyles removeObjectForKey:item];}CFPreferencesSetAppValue(CFSTR("StyleOverrides"),(__bridge CFPropertyListRef)ICStyles,ICDomain);NSString *pref=[key isEqual:@"mode"]?@"Mode":([key isEqual:@"color"]?@"Color":@"Glass");ICStore((__bridge CFStringRef)pref,value);}}
static void ICStyleMenu(NSString *identifier){
 UIAlertController *a=[UIAlertController alertControllerWithTitle:identifier?:@"Все иконки" message:@"Оформление IconCustom" preferredStyle:UIAlertControllerStyleActionSheet];
 NSArray *names=@[@"Светлый",@"Тёмный",@"Автоматически",@"Свой цвет"];
 for(NSInteger i=0;i<4;i++)[a addAction:[UIAlertAction actionWithTitle:names[i] style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){if(i!=3){ICSetStyle(identifier,@"mode",@(i));return;}UIAlertController *color=[UIAlertController alertControllerWithTitle:@"Цвет иконок" message:@"HEX: #RRGGBB" preferredStyle:UIAlertControllerStyleAlert];[color addTextFieldWithConfigurationHandler:^(UITextField *field){field.text=ICStyle(identifier?:@"")[@"color"];field.autocorrectionType=UITextAutocorrectionTypeNo;}];[color addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];[color addAction:[UIAlertAction actionWithTitle:@"Применить" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){NSString *text=color.textFields.firstObject.text.uppercaseString;NSCharacterSet *invalid=[[NSCharacterSet characterSetWithCharactersInString:@"0123456789ABCDEF"] invertedSet];if(text.length!=7||![text hasPrefix:@"#"]||[[text substringFromIndex:1] rangeOfCharacterFromSet:invalid].location!=NSNotFound){ICMessage(@"Введи цвет в формате #RRGGBB.");return;}ICSetStyle(identifier,@"color",text);ICSetStyle(identifier,@"mode",@3);}]];[ICTop() presentViewController:color animated:YES completion:nil];}]];
 BOOL glass=[ICStyle(identifier?:@"")[@"glass"] boolValue];[a addAction:[UIAlertAction actionWithTitle:glass?@"Выключить стекло":@"Включить стекло" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){ICSetStyle(identifier,@"glass",@(!glass));}]];
 if(identifier)[a addAction:[UIAlertAction actionWithTitle:@"Применить ко всем" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){ICStyleMenu(nil);}]];
 [a addAction:[UIAlertAction actionWithTitle:@"Готово" style:UIAlertActionStyleCancel handler:nil]];a.popoverPresentationController.sourceView=ICTop().view;a.popoverPresentationController.sourceRect=CGRectMake(20,80,1,1);[ICTop() presentViewController:a animated:YES completion:nil];
}

@interface ICHandle:UIButton
@property(nonatomic,weak) SBIconView *owner;
@property(nonatomic) CGFloat startingWidth;
- (void)resize:(UIPanGestureRecognizer *)gesture;
@end
@implementation ICHandle
- (instancetype)initWithFrame:(CGRect)frame{self=[super initWithFrame:frame];if(self){self.backgroundColor=[UIColor colorWithWhite:.2 alpha:.9];self.layer.cornerRadius=8;[self setTitle:@"↔" forState:UIControlStateNormal];self.titleLabel.font=[UIFont systemFontOfSize:16];[self addTarget:self action:@selector(customize) forControlEvents:UIControlEventTouchUpInside];UIPanGestureRecognizer *pan=[[UIPanGestureRecognizer alloc]initWithTarget:self action:@selector(resize:)];pan.cancelsTouchesInView=YES;[self addGestureRecognizer:pan];}return self;}
- (void)customize{ICStyleMenu(ICIdentifier(self.owner.icon));}
- (void)resize:(UIPanGestureRecognizer *)gesture{SBIconListView *list=ICList(self.owner);if(!list)return;ICGrid grid=[list.model gridSize];if(!grid.columns||grid.columns>16||!grid.rows||grid.rows>16)return;CGFloat step=[list iconLayoutRect].size.width/grid.columns;if(step<10)return;if(gesture.state==UIGestureRecognizerStateBegan)self.startingWidth=ICSpan(self.owner.icon);CGFloat width=self.startingWidth+[gesture translationInView:list].x/step;unsigned span=width<1.5?1:(width<3?2:4);self.accessibilityValue=[NSString stringWithFormat:@"1 × %u",span];if(gesture.state!=UIGestureRecognizerStateEnded)return;NSString *identifier=ICIdentifier(self.owner.icon);if(!identifier)return;id previous=ICWidths[identifier];ICWidths[identifier]=@(span);ICSize sizes[256];unsigned positions[256];if(!ICPlan(list.model,grid,sizes,positions)){if(previous)ICWidths[identifier]=previous;else[ICWidths removeObjectForKey:identifier];ICMessage(@"На странице не хватает свободных ячеек. Перенеси часть значков на другую страницу и попробуй снова.");return;}ICStore(CFSTR("Widths"),ICWidths);}
@end

static void ICDecorate(SBIconView *view){
 SBIconListView *list=ICList(view);NSString *identifier=ICIdentifier(view.icon);UIView *background=objc_getAssociatedObject(view,&ICBackgroundKey);ICHandle *handle=objc_getAssociatedObject(view,&ICHandleKey);UIImageView *overlay=objc_getAssociatedObject(view,&ICOverlayKey);
 if(!ICEnabled||!list||!identifier){background.hidden=YES;handle.hidden=YES;overlay.hidden=YES;return;}
 NSDictionary *map=objc_getAssociatedObject(list.model,&ICMapKey);unsigned span=[map[identifier] unsignedIntValue];if(!span)span=1;
 UIView *imageView=ICValue(view,@"iconImageView");if(![imageView isKindOfClass:UIView.class])imageView=ICValue(view,@"_iconImageView");if(![imageView isKindOfClass:UIView.class])return;
 CGRect imageFrame=imageView.frame;if(imageFrame.size.width<1||imageFrame.size.height<1)return;imageFrame.origin.x=(view.bounds.size.width-imageFrame.size.width)/2;imageView.frame=imageFrame;
 ICGrid grid=[list.model gridSize];CGFloat step=grid.columns?[list iconLayoutRect].size.width/grid.columns:0;CGFloat width=imageFrame.size.width+(span-1)*step;CGRect tile=CGRectMake((view.bounds.size.width-width)/2,imageFrame.origin.y,width,imageFrame.size.height);
 NSDictionary *style=ICStyle(identifier);NSInteger mode=[style[@"mode"] integerValue];BOOL dark=mode==1;if(@available(iOS 13.0,*))if(mode==2)dark=view.traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark;
 if(!background){UIVisualEffectView *glass=[[UIVisualEffectView alloc]initWithEffect:nil];glass.userInteractionEnabled=NO;[view insertSubview:glass atIndex:0];background=glass;objc_setAssociatedObject(view,&ICBackgroundKey,glass,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}
 background.hidden=NO;background.frame=tile;background.layer.cornerRadius=tile.size.height*.25;background.clipsToBounds=YES;((UIVisualEffectView *)background).effect=[style[@"glass"] boolValue]?[UIBlurEffect effectWithStyle:dark?UIBlurEffectStyleDark:UIBlurEffectStyleLight]:nil;background.backgroundColor=[UIColor colorWithWhite:dark?.08:.9 alpha:[style[@"glass"] boolValue]?.25:1];background.layer.borderWidth=[style[@"glass"] boolValue]?.6:0;background.layer.borderColor=[UIColor colorWithWhite:1 alpha:.3].CGColor;
 if(!handle){handle=[[ICHandle alloc]initWithFrame:CGRectZero];handle.owner=view;handle.accessibilityLabel=@"Размер и оформление IconCustom";[view addSubview:handle];objc_setAssociatedObject(view,&ICHandleKey,handle,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}
 handle.frame=CGRectMake(CGRectGetMaxX(tile)-18,CGRectGetMaxY(tile)-18,22,22);handle.hidden=!ICEditing;[view bringSubviewToFront:handle];
 if(mode==2){overlay.hidden=YES;return;}
 NSString *signature=[NSString stringWithFormat:@"%ld-%@-%p",(long)mode,style[@"color"],imageView.layer.contents];
 if(![signature isEqual:objc_getAssociatedObject(view,&ICSignatureKey)]){
  UIImage *base=nil;id candidate=ICValue(imageView,@"image");if([candidate isKindOfClass:UIImage.class])base=candidate;
  if(!base&&imageView.layer.contents&&CFGetTypeID((__bridge CFTypeRef)imageView.layer.contents)==CGImageGetTypeID())base=[UIImage imageWithCGImage:(__bridge CGImageRef)imageView.layer.contents];
  if(!base){UIGraphicsBeginImageContextWithOptions(imageView.bounds.size,NO,UIScreen.mainScreen.scale);[imageView.layer renderInContext:UIGraphicsGetCurrentContext()];base=UIGraphicsGetImageFromCurrentImageContext();UIGraphicsEndImageContext();}
  if(base.CGImage){CIImage *input=[CIImage imageWithCGImage:base.CGImage];CIFilter *filter=[CIFilter filterWithName:mode==3?@"CIFalseColor":@"CIColorControls"];[filter setValue:input forKey:kCIInputImageKey];if(mode==3){NSString *hex=[style[@"color"] isKindOfClass:NSString.class]?style[@"color"]:@"#D8D8D8";unsigned value=0xD8D8D8;if(hex.length==7)[[NSScanner scannerWithString:[hex substringFromIndex:1]]scanHexInt:&value];[filter setValue:[CIColor colorWithRed:.03 green:.03 blue:.03] forKey:@"inputColor0"];[filter setValue:[CIColor colorWithRed:((value>>16)&255)/255. green:((value>>8)&255)/255. blue:(value&255)/255.] forKey:@"inputColor1"];}else[filter setValue:@(dark?-.14:.08) forKey:kCIInputBrightnessKey];static CIContext *context;if(!context)context=[CIContext contextWithOptions:nil];CGImageRef output=[context createCGImage:filter.outputImage fromRect:input.extent];if(output){if(!overlay){overlay=[UIImageView new];overlay.userInteractionEnabled=NO;[view addSubview:overlay];objc_setAssociatedObject(view,&ICOverlayKey,overlay,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}overlay.image=[UIImage imageWithCGImage:output scale:base.scale orientation:base.imageOrientation];CGImageRelease(output);objc_setAssociatedObject(view,&ICSignatureKey,signature,OBJC_ASSOCIATION_COPY_NONATOMIC);}}
 }
 overlay.frame=imageFrame;overlay.layer.cornerRadius=imageFrame.size.height*.25;overlay.clipsToBounds=YES;overlay.hidden=NO;[view bringSubviewToFront:handle];
}

%hook SBIconListView
- (void)layoutIconsIfNeeded{BOOL root=[[self iconLocation] isEqual:@"SBIconLocationRoot"];objc_setAssociatedObject(self.model,&ICRootKey,@(root),OBJC_ASSOCIATION_RETAIN_NONATOMIC);if(root)[ICLists addObject:self];%orig;}
%end
%hook SBIconListModel
- (SBIconListGridCellInfo *)gridCellInfoForGridSize:(ICGrid)grid options:(NSUInteger)options{SBIconListGridCellInfo *info=%orig;objc_setAssociatedObject(self,&ICMapKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);if(!ICEnabled||!ICWidths.count||![objc_getAssociatedObject(self,&ICRootKey) boolValue]||!info)return info;ICSize sizes[256];unsigned positions[256];if(!ICPlan(self,grid,sizes,positions))return info;if(![info respondsToSelector:@selector(clearAllIconAndGridCellIndexes)]||![info respondsToSelector:@selector(setIconIndex:forGridCellIndex:)]||![info respondsToSelector:@selector(setGridCellIndex:forIconIndex:)])return info;[info clearAllIconAndGridCellIndexes];NSArray *icons=[self icons];NSMutableDictionary *map=[NSMutableDictionary new];for(unsigned i=0;i<icons.count;i++){for(unsigned y=0;y<sizes[i].height;y++)for(unsigned x=0;x<sizes[i].width;x++)[info setIconIndex:i forGridCellIndex:positions[i]+y*grid.columns+x];[info setGridCellIndex:positions[i] forIconIndex:i];NSString *identifier=ICIdentifier(icons[i]);if(identifier)map[identifier]=@(sizes[i].width);}objc_setAssociatedObject(self,&ICMapKey,map,OBJC_ASSOCIATION_RETAIN_NONATOMIC);return info;}
%end
%hook SBIconView
- (void)setFrame:(CGRect)frame{SBIconListView *list=ICList(self);if(list&&ICEnabled){ICGrid grid=[list.model gridSize];CGFloat step=grid.columns?[list iconLayoutRect].size.width/grid.columns:0;NSNumber *stored=objc_getAssociatedObject(self,&ICBaseWidthKey);if(step>10&&frame.size.width<step*1.3){stored=@(frame.size.width);objc_setAssociatedObject(self,&ICBaseWidthKey,stored,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}NSDictionary *map=objc_getAssociatedObject(list.model,&ICMapKey);unsigned span=[map[ICIdentifier(self.icon)?:@""] unsignedIntValue];if(stored&&step>10)frame.size.width=stored.doubleValue+(MAX(1,span)-1)*step;}%orig(frame);}
- (void)layoutSubviews{%orig;ICDecorate(self);}
%end
%hook SBHIconManager
- (BOOL)isEditing{BOOL editing=%orig;ICEditing=editing;return editing;}
%end
// Do not add an isEditing selector to SBIconController: it is absent on some
// releases, which would leave the generated original implementation unavailable.
%group ICMenu
%hook UIAction
+ (UIAction *)actionWithTitle:(NSString *)title image:(UIImage *)image identifier:(id)identifier handler:(void(^)(UIAction *))handler{BOOL customize=ICEnabled&&([title.lowercaseString isEqual:@"customize"]||[title.lowercaseString isEqual:@"настроить"]);if(!customize)return %orig;return %orig(title,image,identifier,^(UIAction *action){if(handler)handler(action);dispatch_after(dispatch_time(DISPATCH_TIME_NOW,(int64_t)(.35*NSEC_PER_SEC)),dispatch_get_main_queue(),^{ICStyleMenu(nil);});});}
%end
%end
static void ICChanged(CFNotificationCenterRef center,void *observer,CFStringRef name,const void *object,CFDictionaryRef info){dispatch_async(dispatch_get_main_queue(),^{ICLoad();ICRefresh();});}
static void ICOpen(CFNotificationCenterRef center,void *observer,CFStringRef name,const void *object,CFDictionaryRef info){dispatch_async(dispatch_get_main_queue(),^{ICStyleMenu(nil);});}
static void ICRespring(CFNotificationCenterRef center,void *observer,CFStringRef name,const void *object,CFDictionaryRef info){dispatch_async(dispatch_get_main_queue(),^{exit(0);});}
%ctor{ICLists=[NSHashTable weakObjectsHashTable];ICLoad();%init;if(@available(iOS 13.0,*)){%init(ICMenu);}CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,ICChanged,CFSTR("io.evolution.iconcustom/changed"),NULL,CFNotificationSuspensionBehaviorCoalesce);CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,ICOpen,CFSTR("io.evolution.iconcustom/open"),NULL,CFNotificationSuspensionBehaviorCoalesce);CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,ICRespring,CFSTR("io.evolution/respring"),NULL,CFNotificationSuspensionBehaviorCoalesce);}
