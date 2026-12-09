#import <UIKit/UIKit.h>
#import <CoreImage/CoreImage.h>
#import <objc/runtime.h>
#import <CoreFoundation/CoreFoundation.h>
#import "GridInfo.h"
#import "../shared/RuntimeGuard.h"
#import "../shared/StartupGuard.h"
#include <stdlib.h>
#include <math.h>

@class SBIconListGridCellInfo;
@interface SBIcon:NSObject
- (NSString *)applicationBundleID;
- (NSString *)uniqueIdentifier;
- (NSUInteger)gridSizeClass;
@end
@interface SBIconListModel:NSObject
- (NSArray *)icons;
- (ICGrid)gridSize;
- (ICGrid)gridSizeForGridSizeClass:(NSUInteger)kind;
- (SBIconListGridCellInfo *)gridCellInfoForGridSize:(ICGrid)grid options:(NSUInteger)options;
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
- (void)setIconsNeedLayout;
- (id)gridCellInfo;
- (ICGrid)iconGridSizeForClass:(NSUInteger)kind;
- (void)layoutIconsIfNeeded;
@end
@interface SBIconView:UIView
- (SBIcon *)icon;
- (BOOL)isEditing;
- (void)setEditing:(BOOL)editing animated:(BOOL)animated;
@end

static CFStringRef const ICDomain=CFSTR("io.evolution.iconcustom");
static NSMutableDictionary *ICWidths,*ICStyles;
static BOOL ICEnabled=NO,ICEditing=NO,ICGlass=NO;
static __weak UIWindow *ICHomeWindow;
static BOOL ICRefreshQueued=NO;
static NSInteger ICMode=2;
static NSString *ICColor=@"#D8D8D8";
static NSHashTable *ICLists;
static char ICRootKey,ICMapKey,ICBaseWidthKey,ICBackgroundKey,ICHandleKey,ICOverlayKey,ICSignatureKey,ICGlassSignatureKey,ICDecoratingKey,ICCustomizeKey;
static void ICInstall(void);
static id ICValue(id object,NSString *key){@try{return[object valueForKey:key];}@catch(NSException *exception){return nil;}}
static NSString *ICIdentifier(id icon){id value=ICValue(icon,@"applicationBundleID");return[value isKindOfClass:NSString.class]&&[value length]?value:nil;}
static BOOL ICReadGrid(id object,ICGrid *grid){id value=ICValue(object,@"gridSize");if(![value isKindOfClass:NSValue.class]||!EVTypeMatches([value objCType],EVGrid))return NO;[value getValue:grid size:sizeof(*grid)];return grid->columns>0&&grid->columns<=16&&grid->rows>0&&grid->rows<=16;}
static BOOL ICReadRect(id object,CGRect *rect){id value=ICValue(object,@"iconLayoutRect");if(![value isKindOfClass:NSValue.class]||!EVTypeMatches([value objCType],EVRect))return NO;[value getValue:rect size:sizeof(*rect)];return isfinite(rect->size.width)&&rect->size.width>0;}
static SBIconListView *ICList(UIView *view){Class cls=objc_getClass("SBIconListView");for(UIView *p=view.superview;p;p=p.superview)if(cls&&[p isKindOfClass:cls]&&[ICValue(p,@"iconLocation") isEqual:@"SBIconLocationRoot"]){SBIconListView *list=(SBIconListView *)p;ICGrid grid;CGRect rect;if(ICReadGrid(ICValue(list,@"model"),&grid)&&ICReadRect(list,&rect))return list;}return nil;}
static UIWindow *ICMenuWindow;
static __weak UIWindow *ICPreviousWindow;
static NSUInteger ICMenuEpoch;
static void ICCloseMenu(void){NSUInteger epoch=ICMenuEpoch;dispatch_after(dispatch_time(DISPATCH_TIME_NOW,.35*NSEC_PER_SEC),dispatch_get_main_queue(),^{if(epoch!=ICMenuEpoch)return;ICMenuWindow.hidden=YES;ICMenuWindow=nil;if(ICPreviousWindow&&!ICPreviousWindow.hidden)[ICPreviousWindow makeKeyWindow];});}
static void ICPresent(UIAlertController *alert){
 ICMenuEpoch++;if(!ICMenuWindow){UIWindow *host=ICHomeWindow?:UIApplication.sharedApplication.keyWindow;ICPreviousWindow=host;
  if(@available(iOS 13.0,*)){if(host.windowScene)ICMenuWindow=[[UIWindow alloc]initWithWindowScene:host.windowScene];}
  if(!ICMenuWindow)ICMenuWindow=[[UIWindow alloc]initWithFrame:UIScreen.mainScreen.bounds];
  ICMenuWindow.frame=UIScreen.mainScreen.bounds;ICMenuWindow.windowLevel=UIWindowLevelAlert+1;ICMenuWindow.backgroundColor=UIColor.clearColor;ICMenuWindow.rootViewController=[UIViewController new];
  if(@available(iOS 13.0,*))ICMenuWindow.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;[ICMenuWindow makeKeyAndVisible];
 }
 UIViewController *root=ICMenuWindow.rootViewController;alert.popoverPresentationController.sourceView=root.view;alert.popoverPresentationController.sourceRect=CGRectMake(root.view.bounds.size.width/2,80,1,1);
 dispatch_async(dispatch_get_main_queue(),^{if(root.presentedViewController)[root dismissViewControllerAnimated:NO completion:^{[root presentViewController:alert animated:YES completion:nil];}];else[root presentViewController:alert animated:YES completion:nil];});
}
static void ICMessage(NSString *text){UIAlertController *a=[UIAlertController alertControllerWithTitle:@"IconCustom" message:text preferredStyle:UIAlertControllerStyleAlert];[a addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleCancel handler:^(UIAlertAction *action){ICCloseMenu();}]];ICPresent(a);}
static id ICPreference(CFStringRef key){return CFBridgingRelease(CFPreferencesCopyAppValue(key,ICDomain));}
static void ICRefresh(void){if(ICRefreshQueued)return;ICRefreshQueued=YES;dispatch_async(dispatch_get_main_queue(),^{ICRefreshQueued=NO;for(SBIconListView *list in ICLists.allObjects){if(EVMethodMatches(list.class,@selector(setIconsNeedLayout),NO,EVVoid,NULL,0))[list setIconsNeedLayout];[list setNeedsLayout];}});}
static void ICLoad(void){CFPreferencesAppSynchronize(ICDomain);id revision=ICPreference(CFSTR("SafetyRevision"));if(![revision isKindOfClass:NSNumber.class]||[revision integerValue]<4){CFPreferencesSetAppValue(CFSTR("Enabled"),kCFBooleanFalse,ICDomain);CFPreferencesSetAppValue(CFSTR("Widths"),NULL,ICDomain);CFPreferencesSetAppValue(CFSTR("StyleOverrides"),NULL,ICDomain);CFPreferencesSetAppValue(CFSTR("Glass"),kCFBooleanFalse,ICDomain);CFPreferencesSetAppValue(CFSTR("SafetyRevision"),(__bridge CFNumberRef)@4,ICDomain);CFPreferencesAppSynchronize(ICDomain);}id enabled=ICPreference(CFSTR("Enabled"));ICEnabled=[enabled isKindOfClass:NSNumber.class]&&[enabled boolValue];id widths=ICPreference(CFSTR("Widths")),styles=ICPreference(CFSTR("StyleOverrides"));ICWidths=[widths isKindOfClass:NSDictionary.class]?[widths mutableCopy]:[NSMutableDictionary new];ICStyles=[styles isKindOfClass:NSDictionary.class]?[styles mutableCopy]:[NSMutableDictionary new];id mode=ICPreference(CFSTR("Mode"));ICMode=[mode isKindOfClass:NSNumber.class]?[mode integerValue]:2;id color=ICPreference(CFSTR("Color"));ICColor=[color isKindOfClass:NSString.class]?color:@"#D8D8D8";id glass=ICPreference(CFSTR("Glass"));ICGlass=[glass isKindOfClass:NSNumber.class]&&[glass boolValue];}
static void ICStore(CFStringRef key,id value){CFPreferencesSetAppValue(key,(__bridge CFPropertyListRef)value,ICDomain);CFPreferencesAppSynchronize(ICDomain);ICLoad();ICRefresh();}
static NSDictionary *ICStyle(NSString *identifier){NSDictionary *entry=[ICStyles[identifier] isKindOfClass:NSDictionary.class]?ICStyles[identifier]:@{};return@{@"mode":[entry[@"mode"] isKindOfClass:NSNumber.class]?entry[@"mode"]:@(ICMode),@"color":[entry[@"color"] isKindOfClass:NSString.class]?entry[@"color"]:ICColor,@"glass":[entry[@"glass"] isKindOfClass:NSNumber.class]?entry[@"glass"]:@(ICGlass)};}
static unsigned ICSpan(id icon){id value=ICWidths[ICIdentifier(icon)?:@""];unsigned w=[value isKindOfClass:NSNumber.class]?[value unsignedIntValue]:1;return w==2||w==4?w:1;}
static BOOL ICNeedsPacking(id model){id icons=ICValue(model,@"icons");if(![icons isKindOfClass:NSArray.class])return NO;for(id icon in icons)if(ICSpan(icon)>1)return YES;return NO;}
static BOOL ICPlan(SBIconListView *list,ICGrid grid,ICSize *sizes,unsigned *positions){SBIconListModel *model=list.model;NSArray *icons=ICValue(model,@"icons");if(![icons isKindOfClass:NSArray.class]||icons.count>256)return NO;for(unsigned i=0;i<icons.count;i++){SBIcon *icon=icons[i];ICGrid native={1,1};if(EVMethodMatches(list.class,@selector(iconGridSizeForClass:),NO,EVGrid,(EVType[]){EVUnsigned},1)&&EVMethodMatches(icon.class,@selector(gridSizeClass),NO,EVUnsigned,NULL,0))native=[list iconGridSizeForClass:icon.gridSizeClass];else if(!ICIdentifier(icon))return NO;sizes[i]=(ICSize){native.columns,native.rows};if(native.columns==1&&native.rows==1&&ICIdentifier(icon))sizes[i].width=ICSpan(icon);}return ICPack(grid.columns,grid.rows,sizes,(unsigned)icons.count,positions);}
static void ICSetStyle(NSString *identifier,NSString *key,id value){if(identifier){NSMutableDictionary *style=[ICStyles[identifier] isKindOfClass:NSDictionary.class]?[ICStyles[identifier] mutableCopy]:[NSMutableDictionary new];style[key]=value;ICStyles[identifier]=style;ICStore(CFSTR("StyleOverrides"),ICStyles);}else{for(NSString *item in [ICStyles.allKeys copy]){NSMutableDictionary *style=[ICStyles[item] isKindOfClass:NSDictionary.class]?[ICStyles[item] mutableCopy]:[NSMutableDictionary new];[style removeObjectForKey:key];if(style.count)ICStyles[item]=style;else[ICStyles removeObjectForKey:item];}CFPreferencesSetAppValue(CFSTR("StyleOverrides"),(__bridge CFPropertyListRef)ICStyles,ICDomain);NSString *pref=[key isEqual:@"mode"]?@"Mode":([key isEqual:@"color"]?@"Color":@"Glass");ICStore((__bridge CFStringRef)pref,value);}}
static void ICStyleMenu(NSString *identifier){
 UIAlertController *a=[UIAlertController alertControllerWithTitle:identifier?:@"Все иконки" message:@"Оформление IconCustom" preferredStyle:UIAlertControllerStyleActionSheet];
 NSArray *names=@[@"Светлый",@"Тёмный",@"Автоматически",@"Свой цвет"];
 for(NSInteger i=0;i<4;i++)[a addAction:[UIAlertAction actionWithTitle:names[i] style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){if(i!=3){ICSetStyle(identifier,@"mode",@(i));ICCloseMenu();return;}UIAlertController *color=[UIAlertController alertControllerWithTitle:@"Цвет иконок" message:@"HEX: #RRGGBB" preferredStyle:UIAlertControllerStyleAlert];[color addTextFieldWithConfigurationHandler:^(UITextField *field){field.text=ICStyle(identifier?:@"")[@"color"];field.autocorrectionType=UITextAutocorrectionTypeNo;}];[color addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:^(UIAlertAction *action){ICCloseMenu();}]];[color addAction:[UIAlertAction actionWithTitle:@"Применить" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){NSString *text=color.textFields.firstObject.text.uppercaseString;NSCharacterSet *invalid=[[NSCharacterSet characterSetWithCharactersInString:@"0123456789ABCDEF"] invertedSet];if(text.length!=7||![text hasPrefix:@"#"]||[[text substringFromIndex:1] rangeOfCharacterFromSet:invalid].location!=NSNotFound){ICMessage(@"Введи цвет в формате #RRGGBB.");return;}ICSetStyle(identifier,@"color",text);ICSetStyle(identifier,@"mode",@3);ICCloseMenu();}]];ICPresent(color);}]];
 BOOL glass=[ICStyle(identifier?:@"")[@"glass"] boolValue];[a addAction:[UIAlertAction actionWithTitle:glass?@"Выключить стекло":@"Включить стекло" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){ICSetStyle(identifier,@"glass",@(!glass));ICCloseMenu();}]];
 if(identifier)[a addAction:[UIAlertAction actionWithTitle:@"Применить ко всем" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){ICStyleMenu(nil);}]];
 [a addAction:[UIAlertAction actionWithTitle:@"Готово" style:UIAlertActionStyleCancel handler:^(UIAlertAction *action){ICCloseMenu();}]];ICPresent(a);
}

@interface ICCustomizeButton:UIButton @end
@implementation ICCustomizeButton
- (instancetype)initWithFrame:(CGRect)frame{self=[super initWithFrame:frame];if(self){[self setTitle:@"Customize" forState:UIControlStateNormal];[self setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];self.titleLabel.font=[UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];self.backgroundColor=[UIColor colorWithWhite:.08 alpha:.85];self.layer.cornerRadius=15;self.layer.borderColor=[UIColor colorWithWhite:1 alpha:.25].CGColor;self.layer.borderWidth=.5;[self addTarget:self action:@selector(open) forControlEvents:UIControlEventTouchUpInside];self.accessibilityLabel=@"IconCustom — оформление всех иконок";}return self;}
- (void)open{if(ICEnabled)ICStyleMenu(nil);}
@end
static void ICSyncEditButton(SBIconListView *list,BOOL editing){if(!list)return;UIWindow *host=list.window;if(!host)return;ICHomeWindow=host;ICCustomizeButton *button=objc_getAssociatedObject(host,&ICCustomizeKey);if(!button&&editing&&ICEnabled){button=[[ICCustomizeButton alloc]initWithFrame:CGRectZero];[host addSubview:button];objc_setAssociatedObject(host,&ICCustomizeKey,button,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}button.hidden=!ICEnabled||!editing;button.frame=CGRectMake((host.bounds.size.width-106)/2,host.safeAreaInsets.top+42,106,30);if(!button.hidden&&host.subviews.lastObject!=button)[host bringSubviewToFront:button];}
static BOOL ICViewEditing(SBIconView *view){if(EVMethodMatches(view.class,@selector(isEditing),NO,EVBool,NULL,0)){id value=ICValue(view,@"editing");if([value isKindOfClass:NSNumber.class])return[value boolValue];}return ICEditing;}

@interface ICHandle:UIButton
@property(nonatomic,weak) SBIconView *owner;
@property(nonatomic) CGFloat startingWidth;
- (void)resize:(UIPanGestureRecognizer *)gesture;
@end
@implementation ICHandle
- (instancetype)initWithFrame:(CGRect)frame{self=[super initWithFrame:frame];if(self){self.backgroundColor=[UIColor colorWithWhite:.2 alpha:.9];self.layer.cornerRadius=8;[self setTitle:@"↔" forState:UIControlStateNormal];self.titleLabel.font=[UIFont systemFontOfSize:16];[self addTarget:self action:@selector(customize) forControlEvents:UIControlEventTouchUpInside];UIPanGestureRecognizer *pan=[[UIPanGestureRecognizer alloc]initWithTarget:self action:@selector(resize:)];pan.cancelsTouchesInView=YES;[self addGestureRecognizer:pan];}return self;}
- (void)customize{ICStyleMenu(ICIdentifier(self.owner.icon));}
- (void)resize:(UIPanGestureRecognizer *)gesture{SBIconListView *list=ICList(self.owner);if(!list||!ICEnabled)return;ICGrid grid;CGRect rect;if(!ICReadGrid(list.model,&grid)||!ICReadRect(list,&rect))return;CGFloat step=rect.size.width/grid.columns;if(step<10)return;if(gesture.state==UIGestureRecognizerStateBegan)self.startingWidth=ICSpan(self.owner.icon);CGFloat width=self.startingWidth+[gesture translationInView:list].x/step;unsigned span=width<1.5?1:(width<3?2:4);self.accessibilityValue=[NSString stringWithFormat:@"1 × %u",span];if(gesture.state!=UIGestureRecognizerStateEnded)return;NSString *identifier=ICIdentifier(self.owner.icon);if(!identifier)return;id previous=ICWidths[identifier];ICWidths[identifier]=@(span);ICSize sizes[256];unsigned positions[256];if(!ICPlan(list,grid,sizes,positions)){if(previous)ICWidths[identifier]=previous;else[ICWidths removeObjectForKey:identifier];ICMessage(@"На странице не хватает свободных ячеек. Перенеси часть значков на другую страницу и попробуй снова.");return;}ICStore(CFSTR("Widths"),ICWidths);}
@end

static void ICDecorate(SBIconView *view){
 SBIconListView *list=ICList(view);NSString *identifier=ICIdentifier(view.icon);UIView *background=objc_getAssociatedObject(view,&ICBackgroundKey);ICHandle *handle=objc_getAssociatedObject(view,&ICHandleKey);UIImageView *overlay=objc_getAssociatedObject(view,&ICOverlayKey);
 if(!ICEnabled||!list||!identifier){background.hidden=YES;handle.hidden=YES;overlay.hidden=YES;return;}
 NSDictionary *map=objc_getAssociatedObject(list.model,&ICMapKey);unsigned span=[map[identifier] unsignedIntValue];if(!span)span=1;
 UIView *imageView=ICValue(view,@"iconImageView");if(![imageView isKindOfClass:UIView.class])imageView=ICValue(view,@"_iconImageView");if(![imageView isKindOfClass:UIView.class])return;
 CGRect imageFrame=imageView.frame;if(imageFrame.size.width<1||imageFrame.size.height<1)return;imageFrame.origin.x=(view.bounds.size.width-imageFrame.size.width)/2;if(!CGRectEqualToRect(imageView.frame,imageFrame))imageView.frame=imageFrame;
 ICGrid grid;CGRect rect;if(!ICReadGrid(list.model,&grid)||!ICReadRect(list,&rect))return;CGFloat step=rect.size.width/grid.columns;CGFloat width=imageFrame.size.width+(span-1)*step;CGRect tile=CGRectMake((view.bounds.size.width-width)/2,imageFrame.origin.y,width,imageFrame.size.height);
 NSDictionary *style=ICStyle(identifier);NSInteger mode=[style[@"mode"] integerValue];BOOL dark=mode==1;if(@available(iOS 13.0,*))if(mode==2)dark=view.traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark;
 if(!background){UIVisualEffectView *glass=[[UIVisualEffectView alloc]initWithEffect:nil];glass.userInteractionEnabled=NO;[view insertSubview:glass atIndex:0];background=glass;objc_setAssociatedObject(view,&ICBackgroundKey,glass,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}
 background.hidden=NO;if(!CGRectEqualToRect(background.frame,tile))background.frame=tile;background.layer.cornerRadius=tile.size.height*.25;background.clipsToBounds=YES;
 BOOL usesGlass=[style[@"glass"] boolValue];NSString *glassSignature=[NSString stringWithFormat:@"%d-%d",usesGlass,dark];if(![glassSignature isEqual:objc_getAssociatedObject(view,&ICGlassSignatureKey)]){((UIVisualEffectView *)background).effect=usesGlass?[UIBlurEffect effectWithStyle:dark?UIBlurEffectStyleDark:UIBlurEffectStyleLight]:nil;background.backgroundColor=[UIColor colorWithWhite:dark?.08:.9 alpha:usesGlass?.25:1];background.layer.borderWidth=usesGlass?.6:0;background.layer.borderColor=[UIColor colorWithWhite:1 alpha:.3].CGColor;objc_setAssociatedObject(view,&ICGlassSignatureKey,glassSignature,OBJC_ASSOCIATION_COPY_NONATOMIC);}
 if(!handle){handle=[[ICHandle alloc]initWithFrame:CGRectZero];handle.owner=view;handle.accessibilityLabel=@"Размер и оформление IconCustom";[view addSubview:handle];objc_setAssociatedObject(view,&ICHandleKey,handle,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}
 CGRect handleFrame=CGRectMake(CGRectGetMaxX(tile)-18,CGRectGetMaxY(tile)-18,22,22);if(!CGRectEqualToRect(handle.frame,handleFrame))handle.frame=handleFrame;handle.hidden=!ICViewEditing(view);if(view.subviews.lastObject!=handle)[view bringSubviewToFront:handle];
 if(mode==2){overlay.hidden=YES;return;}
 NSString *signature=[NSString stringWithFormat:@"%@-%ld-%@-%p-%p",identifier,(long)mode,style[@"color"],imageView.layer.contents,ICValue(imageView,@"image")];
 if(![signature isEqual:objc_getAssociatedObject(view,&ICSignatureKey)]){
  UIImage *base=nil;id candidate=ICValue(imageView,@"image");if([candidate isKindOfClass:UIImage.class])base=candidate;
  if(!base&&imageView.layer.contents&&CFGetTypeID((__bridge CFTypeRef)imageView.layer.contents)==CGImageGetTypeID())base=[UIImage imageWithCGImage:(__bridge CGImageRef)imageView.layer.contents];
  // Do not invoke the native/third-party icon renderer recursively from layout.
  // Unsupported renderers retain their own icon instead of receiving a snapshot.
  if(!base.CGImage){overlay.hidden=YES;return;}
  if(base.CGImage){CIImage *input=[CIImage imageWithCGImage:base.CGImage];CIFilter *filter=[CIFilter filterWithName:mode==3?@"CIFalseColor":@"CIColorControls"];[filter setValue:input forKey:kCIInputImageKey];if(mode==3){NSString *hex=[style[@"color"] isKindOfClass:NSString.class]?style[@"color"]:@"#D8D8D8";unsigned value=0xD8D8D8;if(hex.length==7)[[NSScanner scannerWithString:[hex substringFromIndex:1]]scanHexInt:&value];[filter setValue:[CIColor colorWithRed:.03 green:.03 blue:.03] forKey:@"inputColor0"];[filter setValue:[CIColor colorWithRed:((value>>16)&255)/255. green:((value>>8)&255)/255. blue:(value&255)/255.] forKey:@"inputColor1"];}else[filter setValue:@(dark?-.14:.08) forKey:kCIInputBrightnessKey];static CIContext *context;if(!context)context=[CIContext contextWithOptions:nil];CGImageRef output=[context createCGImage:filter.outputImage fromRect:input.extent];if(output){if(!overlay){overlay=[UIImageView new];overlay.userInteractionEnabled=NO;[view addSubview:overlay];objc_setAssociatedObject(view,&ICOverlayKey,overlay,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}overlay.image=[UIImage imageWithCGImage:output scale:base.scale orientation:base.imageOrientation];CGImageRelease(output);objc_setAssociatedObject(view,&ICSignatureKey,signature,OBJC_ASSOCIATION_COPY_NONATOMIC);}}
 }
 if(!CGRectEqualToRect(overlay.frame,imageFrame))overlay.frame=imageFrame;overlay.layer.cornerRadius=imageFrame.size.height*.25;overlay.clipsToBounds=YES;overlay.hidden=overlay.image==nil;if(view.subviews.lastObject!=handle)[view bringSubviewToFront:handle];
}

%group ICCore
%hook SBIconListView
- (void)layoutSubviews{%orig;if(!ICEnabled)return;BOOL root=[ICValue(self,@"iconLocation") isEqual:@"SBIconLocationRoot"];if(!root)return;[ICLists addObject:self];id editing=ICValue(self,@"editing");if([editing isKindOfClass:NSNumber.class])ICEditing=[editing boolValue];ICSyncEditButton(self,ICEditing);}
- (id)gridCellInfo{
 id original=%orig;objc_setAssociatedObject(self.model,&ICMapKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 if(!ICEnabled||![ICValue(self,@"iconLocation") isEqual:@"SBIconLocationRoot"]||!ICNeedsPacking(self.model)||!original)return original;
 ICGrid grid;if(!ICReadGrid(original,&grid))return original;ICSize sizes[256];unsigned positions[256];if(!ICPlan(self,grid,sizes,positions))return original;
 id copy=ICCopyGridInfo(original,grid,sizes,(unsigned)self.model.icons.count,positions);if(!copy)return original;
 NSMutableDictionary *map=[NSMutableDictionary new];NSArray *icons=[self.model.icons copy];for(unsigned i=0;i<icons.count;i++){NSString *identifier=ICIdentifier(icons[i]);if(identifier)map[identifier]=@(sizes[i].width);}objc_setAssociatedObject(self.model,&ICMapKey,map,OBJC_ASSOCIATION_RETAIN_NONATOMIC);return copy;
}
%end
%hook SBIconView
- (void)setFrame:(CGRect)frame{SBIconListView *list=ICEnabled?ICList(self):nil;ICGrid grid;CGRect rect;if(list&&ICReadGrid(list.model,&grid)&&ICReadRect(list,&rect)){CGFloat step=rect.size.width/grid.columns;NSNumber *stored=objc_getAssociatedObject(self,&ICBaseWidthKey);if(step>10&&frame.size.width<step*1.3){stored=@(frame.size.width);objc_setAssociatedObject(self,&ICBaseWidthKey,stored,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}NSDictionary *map=objc_getAssociatedObject(list.model,&ICMapKey);unsigned span=[map[ICIdentifier(self.icon)?:@""] unsignedIntValue];if(stored&&step>10&&span>1&&span<=4)frame.size.width=stored.doubleValue+(span-1)*step;}%orig(frame);}
- (void)layoutSubviews{%orig;if(!ICEnabled)return;if([objc_getAssociatedObject(self,&ICDecoratingKey) boolValue])return;objc_setAssociatedObject(self,&ICDecoratingKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);@try{ICDecorate(self);}@finally{objc_setAssociatedObject(self,&ICDecoratingKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}}
%end
%end
%group ICEditViews
%hook SBIconView
- (void)setEditing:(BOOL)editing animated:(BOOL)animated{ICEditing=editing;%orig;[self setNeedsLayout];ICSyncEditButton(ICList(self),editing);}
%end
%end
%group ICAppearance
%hook SBIconView
- (void)traitCollectionDidChange:(UITraitCollection *)previous{%orig;[self setNeedsLayout];}
%end
%end
// Do not add an isEditing selector to SBIconController: it is absent on some
// releases, which would leave the generated original implementation unavailable.
// A shared UIAction title is not a reliable way to identify 26Home's menu.
// The per-icon handle and Settings remain available without intercepting it.
static BOOL ICRuntimeReady(void){Class list=objc_getClass("SBIconListView"),view=objc_getClass("SBIconView");return list&&[list isSubclassOfClass:UIView.class]&&view&&[view isSubclassOfClass:UIView.class]&&
 EVMethodMatches(list,@selector(layoutSubviews),NO,EVVoid,NULL,0)&&EVMethodMatches(list,@selector(model),NO,EVObject,NULL,0)&&EVMethodMatches(list,@selector(gridCellInfo),NO,EVObject,NULL,0)&&
 EVMethodMatches(view,@selector(icon),NO,EVObject,NULL,0)&&EVMethodMatches(view,@selector(setFrame:),NO,EVVoid,(EVType[]){EVRect},1)&&EVMethodMatches(view,@selector(layoutSubviews),NO,EVVoid,NULL,0);}
static void ICInstall(void){static BOOL core=NO,views=NO,appearance=NO,installing=NO;if(!ICEnabled||installing)return;installing=YES;@try{if(!core&&ICRuntimeReady()){EVArmStartup(ICDomain);%init(ICCore);core=YES;}Class cls=objc_getClass("SBIconView");if(core&&!views&&EVMethodMatches(cls,@selector(setEditing:animated:),NO,EVVoid,(EVType[]){EVBool,EVBool},2)){%init(ICEditViews);views=YES;}if(core&&!appearance&&EVMethodMatches(cls,@selector(traitCollectionDidChange:),NO,EVVoid,(EVType[]){EVObject},1)){%init(ICAppearance);appearance=YES;}CFPreferencesSetAppValue(CFSTR("RuntimeStatus"),core?CFSTR("Обработчики подключены"):CFSTR("Системные методы этой версии не поддержаны"),ICDomain);CFPreferencesAppSynchronize(ICDomain);}@finally{installing=NO;}}
static void ICChanged(CFNotificationCenterRef center,void *observer,CFStringRef name,const void *object,CFDictionaryRef info){dispatch_async(dispatch_get_main_queue(),^{ICLoad();ICInstall();ICRefresh();if(!ICEnabled)EVCleanStartup(ICDomain);});}
static void ICRespring(CFNotificationCenterRef center,void *observer,CFStringRef name,const void *object,CFDictionaryRef info){dispatch_async(dispatch_get_main_queue(),^{EVCleanProjectStartup();exit(0);});}
%ctor{EVRecoverStartup(ICDomain);ICLists=[NSHashTable weakObjectsHashTable];ICLoad();ICInstall();[NSNotificationCenter.defaultCenter addObserverForName:NSBundleDidLoadNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){ICInstall();}];CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,ICChanged,CFSTR("io.evolution.iconcustom/changed"),NULL,CFNotificationSuspensionBehaviorCoalesce);CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,ICRespring,CFSTR("io.evolution/respring"),NULL,CFNotificationSuspensionBehaviorCoalesce);}
