#import "ImageAppearance.h"
static CFStringRef const ICDomain=CFSTR("io.evolution.iconcustom");
static BOOL ICEnabled=NO,ICGlass=NO;
static NSInteger ICMode=2;
static NSString *ICColor=@"#74BFFF";
static NSDictionary *ICStyles=@{},*ICWidths=@{};
static NSHashTable *ICImageViews,*ICIconViews,*ICLists,*ICDragging;
static NSObject *ICLock;
static NSCache *ICImageCache;
static UIImage *ICExample;
static NSString *ICPendingMessage;
static NSUInteger ICGeneration=0;
static char ICImageGenerationKey,ICNativeFrameKey,ICReflowKey,ICScaleKey,ICLabelKey;
static __weak UIWindow *ICHomeWindow;
static void ICInstall(void);
static void ICRefresh(void);
static void ICShowPanel(NSString *identifier);
static id ICValue(id object,NSString *key){@try{return[object valueForKey:key];}@catch(NSException *exception){return nil;}}
static NSString *ICIdentifier(id icon){id value=ICValue(icon,@"applicationBundleID");return[value isKindOfClass:NSString.class]&&[value length]?value:nil;}
static id ICPref(CFStringRef key){return CFBridgingRelease(CFPreferencesCopyAppValue(key,ICDomain));}
static void ICLoad(void){CFPreferencesAppSynchronize(ICDomain);@synchronized(ICLock){id enabled=ICPref(CFSTR("Enabled"));ICEnabled=[enabled isKindOfClass:NSNumber.class]&&[enabled boolValue];id mode=ICPref(CFSTR("Mode")),color=ICPref(CFSTR("Color")),glass=ICPref(CFSTR("Glass")),styles=ICPref(CFSTR("StyleOverrides")),widths=ICPref(CFSTR("Widths"));ICMode=[mode isKindOfClass:NSNumber.class]?[mode integerValue]:2;ICColor=[color isKindOfClass:NSString.class]?color:@"#74BFFF";ICGlass=[glass isKindOfClass:NSNumber.class]&&[glass boolValue];ICStyles=[styles isKindOfClass:NSDictionary.class]?[styles copy]:@{};ICWidths=[widths isKindOfClass:NSDictionary.class]?[widths copy]:@{};ICGeneration++;[ICImageCache removeAllObjects];}}
static NSDictionary *ICStyle(NSString *identifier){@synchronized(ICLock){NSDictionary *item=[ICStyles[identifier?:@""] isKindOfClass:NSDictionary.class]?ICStyles[identifier?:@""]:@{};return@{@"mode":[item[@"mode"] isKindOfClass:NSNumber.class]?item[@"mode"]:@(ICMode),@"color":[item[@"color"] isKindOfClass:NSString.class]?item[@"color"]:ICColor,@"glass":[item[@"glass"] isKindOfClass:NSNumber.class]?item[@"glass"]:@(ICGlass)};}}
static void ICWrite(CFStringRef key,id value){CFPreferencesSetAppValue(key,(__bridge CFPropertyListRef)value,ICDomain);CFPreferencesAppSynchronize(ICDomain);ICLoad();ICInstall();ICRefresh();}
static void ICSetStyle(NSString *identifier,NSString *key,id value){NSMutableDictionary *styles=[ICStyles mutableCopy];if(identifier){NSMutableDictionary *style=[styles[identifier] isKindOfClass:NSDictionary.class]?[styles[identifier] mutableCopy]:[NSMutableDictionary new];style[key]=value;styles[identifier]=style;}else{for(NSString *name in styles.allKeys){NSMutableDictionary *style=[styles[name] mutableCopy];[style removeObjectForKey:key];styles[name]=style;}NSString *pref=[key isEqual:@"mode"]?@"Mode":([key isEqual:@"color"]?@"Color":@"Glass");CFPreferencesSetAppValue((__bridge CFStringRef)pref,(__bridge CFPropertyListRef)value,ICDomain);}CFPreferencesSetAppValue(CFSTR("Enabled"),kCFBooleanTrue,ICDomain);ICWrite(CFSTR("StyleOverrides"),styles);}
static UIImage *ICBitmap(UIImage *source,NSDictionary *style,BOOL dark){if(![source isKindOfClass:UIImage.class]||!source.CGImage)return source;NSInteger mode=[style[@"mode"]integerValue];if(mode==2)mode=dark?1:0;BOOL glass=[style[@"glass"]boolValue];if(mode==0&&!glass)return source;unsigned rgb=0x74BFFF;NSString *hex=style[@"color"];if([hex isKindOfClass:NSString.class]&&hex.length==7)[[NSScanner scannerWithString:[hex substringFromIndex:1]]scanHexInt:&rgb];CGImageRef image=ICCreateAppearance(source.CGImage,mode,rgb,glass);if(!image)return source;UIImage *result=[UIImage imageWithCGImage:image scale:source.scale orientation:source.imageOrientation];CGImageRelease(image);return result;}
static UIImage *ICNativeImage(id owner,UIImage *source){if(![source isKindOfClass:UIImage.class])return source;@synchronized(ICLock){NSString *exampleID=ICIdentifier(ICValue(owner,@"icon"));if(!ICExample||[exampleID isEqual:@"com.apple.weather"])ICExample=source;if(!ICEnabled)return source;NSNumber *generation=objc_getAssociatedObject(source,&ICImageGenerationKey);if(generation.unsignedIntegerValue==ICGeneration&&generation)return source;id icon=ICValue(owner,@"icon");NSString *identifier=ICIdentifier(icon);NSDictionary *style=ICStyle(identifier);BOOL dark=NO;if(@available(iOS 13.0,*))if([owner isKindOfClass:UIView.class])dark=((UIView *)owner).traitCollection.userInterfaceStyle==UIUserInterfaceStyleDark;if(!ICExample||[identifier isEqual:@"com.apple.weather"])ICExample=source;NSArray *key=@[source,identifier?:@"",@(ICGeneration),@(dark)];UIImage *cached=[ICImageCache objectForKey:key];if(cached)return cached;UIImage *image=ICBitmap(source,style,dark);if(image!=source){objc_setAssociatedObject(image,&ICImageGenerationKey,@(ICGeneration),OBJC_ASSOCIATION_RETAIN_NONATOMIC);[ICImageCache setObject:image forKey:key cost:CGImageGetWidth(image.CGImage)*CGImageGetHeight(image.CGImage)*4];}return image;}}
