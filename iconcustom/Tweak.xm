#import <UIKit/UIKit.h>
#import <objc/runtime.h>
#import <CoreFoundation/CoreFoundation.h>
#import "GridInfo.h"
#import "../shared/RuntimeGuard.h"
#import "../shared/StartupGuard.h"
#import "Appearance.inc"
#import "MenuPolicy.h"
#import "CustomizePanel.inc"
#include <stdlib.h>

@interface SBIconView:UIView
- (id)icon;
- (BOOL)isEditing;
@end
@interface SBIconListView:UIView
- (id)model;
- (id)iconLocation;
- (id)gridCellInfo;
- (id)iconViewForIcon:(id)icon;
- (ICGrid)iconGridSizeForClass:(NSUInteger)kind;
@end
static BOOL ICGridValue(id object,ICGrid *grid){id value=ICValue(object,@"gridSize");if(![value isKindOfClass:NSValue.class]||!EVTypeMatches([value objCType],EVGrid))return NO;[value getValue:grid size:sizeof(*grid)];return grid->columns>0&&grid->columns<=16&&grid->rows>0&&grid->rows<=16;}
static NSUInteger ICIndex(id info,NSUInteger index){SEL sel=NSSelectorFromString(@"gridCellIndexForIconIndex:");if(!EVMethodMatches([info class],sel,NO,EVUnsigned,(EVType[]){EVUnsigned},1))return NSNotFound;NSInvocation *call=[NSInvocation invocationWithMethodSignature:[info methodSignatureForSelector:sel]];call.target=info;call.selector=sel;[call setArgument:&index atIndex:2];[call invoke];NSUInteger result=NSNotFound;[call getReturnValue:&result];return result;}
static SBIconListView *ICRootList(UIView *view){for(UIView *p=view.superview;p;p=p.superview)if([p isKindOfClass:NSClassFromString(@"SBIconListView")]&&[ICValue(p,@"iconLocation")isEqual:@"SBIconLocationRoot"])return(SBIconListView *)p;return nil;}
static BOOL ICListEditing(SBIconListView *list){id editing=ICValue(list,@"editing");return[editing isKindOfClass:NSNumber.class]&&[editing boolValue];}
static unsigned ICWidth(id icon){id value=ICWidths[ICIdentifier(icon)?:@""];unsigned width=[value isKindOfClass:NSNumber.class]?[value unsignedIntValue]:1;return width==2||width==4?width:1;}
static BOOL ICNativePlan(SBIconListView *list,ICGrid grid,ICSize *sizes,unsigned *positions){NSArray *icons=ICValue(list.model,@"icons");if(![icons isKindOfClass:NSArray.class]||icons.count>256)return NO;for(unsigned i=0;i<icons.count;i++){id icon=icons[i];ICGrid native={1,1};id kind=ICValue(icon,@"gridSizeClass");if(EVMethodMatches(list.class,@selector(iconGridSizeForClass:),NO,EVGrid,(EVType[]){EVUnsigned},1)&&[kind isKindOfClass:NSNumber.class])native=[list iconGridSizeForClass:[kind unsignedIntegerValue]];else if(!ICIdentifier(icon))return NO;sizes[i]=(ICSize){native.columns,native.rows};if(native.columns==1&&native.rows==1)sizes[i].width=ICWidth(icon);}return ICPack(grid.columns,grid.rows,sizes,(unsigned)icons.count,positions);}
@interface ICNativeFrame:NSObject
@property(nonatomic) CGRect frame;
@property(nonatomic,weak) id icon;
@property(nonatomic,weak) UIView *list;
@end
@implementation ICNativeFrame @end
static void ICRestoreFrames(SBIconListView *list){if(!list)return;for(UIView *view in ICIconViews.allObjects)if(ICRootList(view)==list){ICNativeFrame *state=objc_getAssociatedObject(view,&ICNativeFrameKey);if(state){if(state.list==list&&state.icon==ICValue(view,@"icon")&&!CGRectEqualToRect(view.frame,state.frame))view.frame=state.frame;objc_setAssociatedObject(view,&ICNativeFrameKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}}}
// Native model, native grid maps and saved icon order are never overwritten.
// While editing or dragging, every view returns to the native grid.
static void ICReflow(SBIconListView *list){
 if(!ICEnabled||ICDragging.count||ICListEditing(list)||[objc_getAssociatedObject(list,&ICReflowKey)boolValue])return;
 NSArray *icons=ICValue(list.model,@"icons");if(![icons isKindOfClass:NSArray.class]||!icons.count||icons.count>256)return;BOOL wide=NO;for(id icon in icons)if(ICWidth(icon)>1)wide=YES;if(!wide)return;
 ICGrid grid;if(!ICGridValue(list.model,&grid))return;ICSize sizes[256];unsigned positions[256];if(!ICNativePlan(list,grid,sizes,positions))return;
 if(!EVMethodMatches(list.class,@selector(iconViewForIcon:),NO,EVObject,(EVType[]){EVObject},1))return;
 id info=[list gridCellInfo];NSMutableArray *views=[NSMutableArray new],*frames=[NSMutableArray new],*cells=[NSMutableArray new];
 for(NSUInteger i=0;i<icons.count;i++){id view=[list iconViewForIcon:icons[i]];NSUInteger cell=ICIndex(info,i);if(![view isKindOfClass:UIView.class]||cell>=grid.columns*grid.rows)return;UIView *v=view;if(![v isDescendantOfView:list])return;[views addObject:v];[frames addObject:[NSValue valueWithCGRect:[list convertRect:v.frame fromView:v.superview]]];[cells addObject:@(cell)];}
 id rectValue=ICValue(list,@"iconLayoutRect");if(![rectValue isKindOfClass:NSValue.class]||!EVTypeMatches([rectValue objCType],EVRect))return;CGRect layout=[rectValue CGRectValue];CGFloat dx=layout.size.width/grid.columns,dy=layout.size.height/grid.rows;
 // Derive cell spacing from native frames when two comparable rows/columns exist.
 BOOL haveX=NO,haveY=NO;for(NSUInteger i=0;i<views.count;i++)for(NSUInteger j=i+1;j<views.count;j++){if(!ICIdentifier(icons[i])||!ICIdentifier(icons[j]))continue;NSUInteger a=[cells[i]unsignedIntegerValue],b=[cells[j]unsignedIntegerValue];CGRect fa=[frames[i]CGRectValue],fb=[frames[j]CGRectValue];NSInteger col=(NSInteger)(b%grid.columns)-(NSInteger)(a%grid.columns),row=(NSInteger)(b/grid.columns)-(NSInteger)(a/grid.columns);if(!haveX&&col&&row==0){dx=(fb.origin.x-fa.origin.x)/col;haveX=YES;}if(!haveY&&row&&col==0){dy=(fb.origin.y-fa.origin.y)/row;haveY=YES;}}
 if(!isfinite(dx)||!isfinite(dy)||dx<20||dy<20)return;objc_setAssociatedObject(list,&ICReflowKey,@YES,OBJC_ASSOCIATION_RETAIN_NONATOMIC);
 @try{for(NSUInteger i=0;i<views.count;i++){UIView *view=views[i];CGRect frame=[frames[i]CGRectValue];ICNativeFrame *state=[ICNativeFrame new];state.frame=view.frame;state.icon=icons[i];state.list=list;objc_setAssociatedObject(view,&ICNativeFrameKey,state,OBJC_ASSOCIATION_RETAIN_NONATOMIC);NSUInteger cell=[cells[i]unsignedIntegerValue];frame.origin.x+=((NSInteger)(positions[i]%grid.columns)-(NSInteger)(cell%grid.columns))*dx;frame.origin.y+=((NSInteger)(positions[i]/grid.columns)-(NSInteger)(cell/grid.columns))*dy;if(ICIdentifier(icons[i]))frame.size.width+=(sizes[i].width-1)*dx;frame=[view.superview convertRect:frame fromView:list];if(!CGRectEqualToRect(view.frame,frame))view.frame=frame;[view setNeedsLayout];}}@finally{objc_setAssociatedObject(list,&ICReflowKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}
}
static void ICSetWidth(SBIconView *view,unsigned width){SBIconListView *list=ICRootList(view);NSString *identifier=ICIdentifier(view.icon);if(!list||!identifier)return;NSMutableDictionary *widths=[ICWidths mutableCopy];widths[identifier]=@(width);NSDictionary *previous=ICWidths;ICWidths=widths;ICGrid grid;ICSize sizes[256];unsigned positions[256];BOOL fits=ICGridValue(list.model,&grid)&&ICNativePlan(list,grid,sizes,positions);ICWidths=previous;if(!fits){ICPendingMessage=@"Для этого размера нужны свободные ячейки на странице. Освободи место и попробуй снова.";ICShowPanel(identifier);return;}CFPreferencesSetAppValue(CFSTR("Enabled"),kCFBooleanTrue,ICDomain);ICWrite(CFSTR("Widths"),widths);}
static void ICRefresh(void){static BOOL queued=NO;if(queued)return;queued=YES;dispatch_async(dispatch_get_main_queue(),^{queued=NO;for(id view in ICImageViews.allObjects){if(EVMethodMatches([view class],NSSelectorFromString(@"clearCachedImages"),NO,EVVoid,NULL,0)){NSInvocation *call=[NSInvocation invocationWithMethodSignature:[view methodSignatureForSelector:NSSelectorFromString(@"clearCachedImages")]];call.target=view;call.selector=NSSelectorFromString(@"clearCachedImages");[call invoke];}if([view isKindOfClass:UIView.class])[(UIView *)view setNeedsLayout];if(EVMethodMatches([view class],NSSelectorFromString(@"updateImageAnimated:"),NO,EVVoid,(EVType[]){EVBool},1)){NSInvocation *call=[NSInvocation invocationWithMethodSignature:[view methodSignatureForSelector:NSSelectorFromString(@"updateImageAnimated:")]];call.target=view;call.selector=NSSelectorFromString(@"updateImageAnimated:");BOOL animated=NO;[call setArgument:&animated atIndex:2];[call invoke];}}for(UIView *view in ICIconViews.allObjects)[view setNeedsLayout];for(SBIconListView *list in ICLists.allObjects){ICRestoreFrames(list);[list setNeedsLayout];if(EVMethodMatches(list.class,NSSelectorFromString(@"setIconsNeedLayout"),NO,EVVoid,NULL,0)){NSInvocation *call=[NSInvocation invocationWithMethodSignature:[list methodSignatureForSelector:NSSelectorFromString(@"setIconsNeedLayout")]];call.target=list;call.selector=NSSelectorFromString(@"setIconsNeedLayout");[call invoke];}}});}

%group ICContents
%hook SBIconImageView
- (id)contentsImage{return ICNativeImage(self,%orig);}
%end
%end
%group ICDisplayed
%hook SBIconImageView
- (id)displayedImage{return ICNativeImage(self,%orig);}
%end
%end
%group ICSquare
%hook SBIconImageView
- (id)squareContentsImage{return ICNativeImage(self,%orig);}
%end
%end
%group ICImages
%hook SBIconImageView
- (void)layoutSubviews{UIView *view=(UIView *)self;NSValue *previous=objc_getAssociatedObject(self,&ICScaleKey);if(previous){view.transform=previous.CGAffineTransformValue;objc_setAssociatedObject(self,&ICScaleKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}%orig;[ICImageViews addObject:self];if(ICEnabled&&[ICPref(CFSTR("LargeIcons"))boolValue]){objc_setAssociatedObject(self,&ICScaleKey,[NSValue valueWithCGAffineTransform:view.transform],OBJC_ASSOCIATION_RETAIN_NONATOMIC);view.transform=CGAffineTransformScale(view.transform,1.12,1.12);}}
- (void)traitCollectionDidChange:(UITraitCollection *)previous{%orig;if(ICEnabled)ICRefresh();}
%end
%end
%group ICListsHook
%hook SBIconListView
- (void)layoutIconsIfNeeded{ICRestoreFrames(self);%orig;if([ICValue(self,@"iconLocation")isEqual:@"SBIconLocationRoot"]){[ICLists addObject:self];ICHomeWindow=((UIView *)self).window;ICReflow(self);}}
%end
%end
%group ICViews
%hook SBIconView
- (void)layoutSubviews{UIView *oldLabel=ICValue(self,@"labelView");NSNumber *hidden=objc_getAssociatedObject(self,&ICLabelKey);if([oldLabel isKindOfClass:UIView.class]&&hidden){oldLabel.hidden=hidden.boolValue;objc_setAssociatedObject(self,&ICLabelKey,nil,OBJC_ASSOCIATION_RETAIN_NONATOMIC);}%orig;[ICIconViews addObject:self];if(!ICEnabled)return;UIView *label=ICValue(self,@"labelView");if([label isKindOfClass:UIView.class]&&[ICPref(CFSTR("LargeIcons"))boolValue]){objc_setAssociatedObject(self,&ICLabelKey,@(label.hidden),OBJC_ASSOCIATION_RETAIN_NONATOMIC);label.hidden=YES;}SBIconListView *list=ICRootList(self);if(!list)return;UIView *image=ICValue(self,@"iconImageView");if(![image isKindOfClass:UIView.class])image=ICValue(self,@"_iconImageView");if([image isKindOfClass:UIView.class]){CGRect frame=image.frame;frame.origin.x=(self.bounds.size.width-frame.size.width)/2;if(!CGRectEqualToRect(image.frame,frame))image.frame=frame;}}
%end
%end
%group ICDrag
%hook SBIconView
- (void)setDragging:(BOOL)dragging{if(dragging){[ICDragging addObject:self];ICRestoreFrames(ICRootList(self));}%orig;if(!dragging){[ICDragging removeObject:self];dispatch_after(dispatch_time(DISPATCH_TIME_NOW,.3*NSEC_PER_SEC),dispatch_get_main_queue(),^{ICRefresh();});}}
%end
%end
%group ICEditing
%hook SBIconView
- (void)setEditing:(BOOL)editing animated:(BOOL)animated{if(editing)ICRestoreFrames(ICRootList(self));%orig;if(!editing)ICRefresh();}
%end
%end
%group ICShortcutItems
%hook SBIconView
- (id)effectiveApplicationShortcutItems{id original=%orig;if(!ICRootList(self)||!ICIdentifier(self.icon)||(original&&![original isKindOfClass:NSArray.class]))return original;Class cls=NSClassFromString(@"SBSApplicationShortcutItem");if(!EVMethodMatches(cls,NSSelectorFromString(@"setType:"),NO,EVVoid,(EVType[]){EVObject},1)||!EVMethodMatches(cls,NSSelectorFromString(@"setLocalizedTitle:"),NO,EVVoid,(EVType[]){EVObject},1))return original;NSMutableArray *items=original?[original mutableCopy]:[NSMutableArray new];for(NSString *suffix in @[@"appearance",@"1",@"2",@"4"]){id item=[cls new];@try{[item setValue:[@"io.evolution.iconcustom." stringByAppendingString:suffix] forKey:@"type"];[item setValue:[suffix isEqual:@"appearance"]?@"Оформление иконки":[@"Размер 1 × " stringByAppendingString:suffix] forKey:@"localizedTitle"];[items addObject:item];}@catch(NSException *exception){return original;}}return items;}
%end
%end
%group ICShortcutAction
%hook SBIconView
+ (void)activateShortcut:(id)shortcut withBundleIdentifier:(id)bundle forIconView:(id)view{NSString *type=ICValue(shortcut,@"type");if([type isKindOfClass:NSString.class]&&[type hasPrefix:@"io.evolution.iconcustom."]&&[view isKindOfClass:NSClassFromString(@"SBIconView")]){NSString *suffix=[type substringFromIndex:[@"io.evolution.iconcustom." length]];if([suffix isEqual:@"appearance"])ICShowPanel(ICIdentifier([view icon]));else{unsigned size=[suffix intValue];if(size==1||size==2||size==4)ICSetWidth(view,size);}return;}%orig;}
%end
%end
static NSArray *ICCustomizeElements(NSArray *children){if(@available(iOS 13.0,*)){NSMutableArray *titles=[NSMutableArray new];for(UIMenuElement *element in children)[titles addObject:element.title?:@""];if(ICHomeEditMenuMatches(titles)){NSMutableArray *items=[children mutableCopy];for(NSUInteger i=0;i<items.count;i++){UIMenuElement *element=items[i];if([@[@"customize",@"настроить",@"настройка"]containsObject:element.title.lowercaseString])items[i]=[UIAction actionWithTitle:element.title image:element.image identifier:@"io.evolution.iconcustom.appearance" handler:^(UIAction *action){ICShowPanel(nil);}];}return items;}}return children;}
%group ICNativeMenu
%hook UIMenu
+ (UIMenu *)menuWithTitle:(NSString *)title image:(UIImage *)image identifier:(UIMenuIdentifier)identifier options:(UIMenuOptions)options children:(NSArray<UIMenuElement *> *)children{return %orig(title,image,identifier,options,ICCustomizeElements(children));}
%end
%end
%group ICMenuTitle
%hook UIMenu
+ (UIMenu *)menuWithTitle:(NSString *)title children:(NSArray<UIMenuElement *> *)children{return %orig(title,ICCustomizeElements(children));}
%end
%end
%group ICMenuChildren
%hook UIMenu
+ (UIMenu *)menuWithChildren:(NSArray<UIMenuElement *> *)children{return %orig(ICCustomizeElements(children));}
%end
%end
static void ICInstall(void){static BOOL armed=NO;if(ICEnabled&&!armed){armed=YES;EVArmStartup(ICDomain);}static NSMutableSet *installed;if(!installed)installed=[NSMutableSet new];Class image=NSClassFromString(@"SBIconImageView"),view=NSClassFromString(@"SBIconView"),list=NSClassFromString(@"SBIconListView");
if(![installed containsObject:@"contents"]&&(EVMethodMatches(image,@selector(contentsImage),NO,EVObject,NULL,0))){[installed addObject:@"contents"];%init(ICContents);}
if(![installed containsObject:@"displayed"]&&(EVMethodMatches(image,@selector(displayedImage),NO,EVObject,NULL,0))){[installed addObject:@"displayed"];%init(ICDisplayed);}
if(![installed containsObject:@"square"]&&(EVMethodMatches(image,@selector(squareContentsImage),NO,EVObject,NULL,0))){[installed addObject:@"square"];%init(ICSquare);}
if(![installed containsObject:@"images"]&&(EVMethodMatches(image,@selector(layoutSubviews),NO,EVVoid,NULL,0)&&EVMethodMatches(image,@selector(traitCollectionDidChange:),NO,EVVoid,(EVType[]){EVObject},1))){[installed addObject:@"images"];%init(ICImages);}
if(![installed containsObject:@"lists"]&&(EVMethodMatches(list,@selector(layoutIconsIfNeeded),NO,EVVoid,NULL,0))){[installed addObject:@"lists"];%init(ICListsHook);}
if(![installed containsObject:@"views"]&&(EVMethodMatches(view,@selector(layoutSubviews),NO,EVVoid,NULL,0))){[installed addObject:@"views"];%init(ICViews);}
if(![installed containsObject:@"drag"]&&(EVMethodMatches(view,@selector(setDragging:),NO,EVVoid,(EVType[]){EVBool},1))){[installed addObject:@"drag"];%init(ICDrag);}
if(![installed containsObject:@"editing"]&&(EVMethodMatches(view,@selector(setEditing:animated:),NO,EVVoid,(EVType[]){EVBool,EVBool},2))){[installed addObject:@"editing"];%init(ICEditing);}
if(![installed containsObject:@"shortcuts"]&&(EVMethodMatches(view,@selector(effectiveApplicationShortcutItems),NO,EVObject,NULL,0))){[installed addObject:@"shortcuts"];%init(ICShortcutItems);}
if(![installed containsObject:@"shortcutAction"]&&(EVMethodMatches(view,@selector(activateShortcut:withBundleIdentifier:forIconView:),YES,EVVoid,(EVType[]){EVObject,EVObject,EVObject},3))){[installed addObject:@"shortcutAction"];%init(ICShortcutAction);}
if(@available(iOS 13.0,*)){if(![installed containsObject:@"menu"]&&(EVMethodMatches(UIMenu.class,@selector(menuWithTitle:image:identifier:options:children:),YES,EVObject,(EVType[]){EVObject,EVObject,EVObject,EVUnsigned,EVObject},5))){[installed addObject:@"menu"];%init(ICNativeMenu);}}
if(@available(iOS 13.0,*)){
 if(![installed containsObject:@"menuTitle"]&&EVMethodMatches(UIMenu.class,@selector(menuWithTitle:children:),YES,EVObject,(EVType[]){EVObject,EVObject},2)){[installed addObject:@"menuTitle"];%init(ICMenuTitle);}
 if(![installed containsObject:@"menuChildren"]&&EVMethodMatches(UIMenu.class,@selector(menuWithChildren:),YES,EVObject,(EVType[]){EVObject},1)){[installed addObject:@"menuChildren"];%init(ICMenuChildren);}
}
}
static void ICChanged(CFNotificationCenterRef center,void *observer,CFStringRef name,const void *object,CFDictionaryRef info){dispatch_async(dispatch_get_main_queue(),^{ICLoad();ICRefresh();});}
static void ICRespring(CFNotificationCenterRef center,void *observer,CFStringRef name,const void *object,CFDictionaryRef info){dispatch_async(dispatch_get_main_queue(),^{ICClosePanel();EVCleanProjectStartup();exit(0);});}
%ctor{ICLock=[NSObject new];ICImageViews=[NSHashTable weakObjectsHashTable];ICIconViews=[NSHashTable weakObjectsHashTable];ICLists=[NSHashTable weakObjectsHashTable];ICDragging=[NSHashTable weakObjectsHashTable];ICImageCache=[NSCache new];ICImageCache.countLimit=128;ICImageCache.totalCostLimit=16*1024*1024;EVRecoverStartup(ICDomain);id revision=ICPref(CFSTR("SafetyRevision"));if(![revision isKindOfClass:NSNumber.class]||[revision integerValue]<5){CFPreferencesSetAppValue(CFSTR("Widths"),NULL,ICDomain);CFPreferencesSetAppValue(CFSTR("SafetyRevision"),(__bridge CFNumberRef)@5,ICDomain);CFPreferencesAppSynchronize(ICDomain);}ICLoad();ICInstall();[NSNotificationCenter.defaultCenter addObserverForName:NSBundleDidLoadNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){ICInstall();}];[NSNotificationCenter.defaultCenter addObserverForName:UIApplicationWillResignActiveNotification object:nil queue:NSOperationQueue.mainQueue usingBlock:^(NSNotification *note){ICClosePanel();}];CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,ICChanged,CFSTR("io.evolution.iconcustom/changed"),NULL,CFNotificationSuspensionBehaviorCoalesce);CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),NULL,ICRespring,CFSTR("io.evolution/respring"),NULL,CFNotificationSuspensionBehaviorCoalesce);}
