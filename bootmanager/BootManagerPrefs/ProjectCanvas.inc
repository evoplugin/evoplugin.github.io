#import "../Project.h"
#import <QuartzCore/QuartzCore.h>
static NSString *BMPAssetPath(NSString *name){return BMPAssetName(name)?[[BM_DIRECTORY stringByAppendingPathComponent:@"project-assets"]stringByAppendingPathComponent:name]:nil;}
static UIImage *BMPApple(BOOL dark){UIGraphicsBeginImageContextWithOptions(CGSizeMake(512,512),NO,1);NSString *glyph=@"\uf8ff";NSDictionary *attributes=@{NSFontAttributeName:[UIFont systemFontOfSize:430],NSForegroundColorAttributeName:dark?UIColor.blackColor:UIColor.whiteColor};CGSize size=[glyph sizeWithAttributes:attributes];[glyph drawAtPoint:CGPointMake((512-size.width)/2,(512-size.height)/2) withAttributes:attributes];UIImage *image=UIGraphicsGetImageFromCurrentImageContext();UIGraphicsEndImageContext();return image;}
@class BMCanvas;
@interface BMFullscreenPreview:UIViewController @end
@implementation BMFullscreenPreview
- (BOOL)prefersStatusBarHidden{return YES;}
- (BOOL)prefersHomeIndicatorAutoHidden{return YES;}
@end
@interface BMItemView:UIImageView
@property(nonatomic,strong) NSMutableDictionary *item;
@property(nonatomic,weak) BMCanvas *canvas;
@end
@interface BMCanvas:UIView
@property(nonatomic,strong) NSMutableDictionary *project;
@property(nonatomic,strong) NSMutableDictionary<NSString *,BMItemView *> *itemViews;
@property(nonatomic,strong) NSMutableDictionary *selected;
@property(nonatomic,strong) UIImageView *backgroundImage;
@property(nonatomic,copy) void(^onSelect)(NSMutableDictionary *item);
- (void)sync;
- (UIImage *)renderAtSize:(CGSize)size;
@end
@implementation BMItemView
- (instancetype)initWithImage:(UIImage *)image{self=[super initWithImage:image];if(self){self.userInteractionEnabled=YES;self.contentMode=UIViewContentModeScaleToFill;UIPanGestureRecognizer *pan=[[UIPanGestureRecognizer alloc]initWithTarget:self action:@selector(move:)];[self addGestureRecognizer:pan];UITapGestureRecognizer *tap=[[UITapGestureRecognizer alloc]initWithTarget:self action:@selector(select:)];[tap requireGestureRecognizerToFail:pan];[self addGestureRecognizer:tap];}return self;}
- (void)select:(UITapGestureRecognizer *)tap{self.canvas.selected=self.item;[self.canvas sync];if(self.canvas.onSelect)self.canvas.onSelect(self.item);}
- (void)move:(UIPanGestureRecognizer *)pan{if(!self.canvas.bounds.size.width||!self.canvas.bounds.size.height)return;self.canvas.selected=self.item;CGPoint delta=[pan translationInView:self.canvas];self.item[@"x"]=@(MIN(1,MAX(0,[self.item[@"x"] doubleValue]+delta.x/self.canvas.bounds.size.width)));self.item[@"y"]=@(MIN(1,MAX(0,[self.item[@"y"] doubleValue]+delta.y/self.canvas.bounds.size.height)));[pan setTranslation:CGPointZero inView:self.canvas];[self.canvas setNeedsLayout];}
@end
@implementation BMCanvas
- (instancetype)initWithFrame:(CGRect)frame{self=[super initWithFrame:frame];if(self){self.clipsToBounds=YES;self.itemViews=[NSMutableDictionary new];self.backgroundImage=[UIImageView new];self.backgroundImage.contentMode=UIViewContentModeScaleAspectFill;self.backgroundImage.clipsToBounds=YES;[self addSubview:self.backgroundImage];}return self;}
- (void)sync{NSArray *rgb=self.project[@"backgroundRGB"];self.backgroundColor=[UIColor colorWithRed:[rgb[0]doubleValue]/255 green:[rgb[1]doubleValue]/255 blue:[rgb[2]doubleValue]/255 alpha:1];NSString *background=self.project[@"backgroundAsset"];if(![self.backgroundImage.accessibilityIdentifier isEqual:background]){self.backgroundImage.image=background?[UIImage imageWithContentsOfFile:BMPAssetPath(background)]:nil;self.backgroundImage.accessibilityIdentifier=background;}
 NSMutableSet *alive=[NSMutableSet new];BOOL dark=([rgb[0]doubleValue]*.2126+[rgb[1]doubleValue]*.7152+[rgb[2]doubleValue]*.0722)>180;
 for(NSMutableDictionary *item in self.project[@"items"]){NSString *key=item[@"id"];[alive addObject:key];BMItemView *view=self.itemViews[key];if(!view){UIImage *image=[item[@"kind"]isEqual:@"apple"]?BMPApple(dark):[UIImage imageWithContentsOfFile:BMPAssetPath(item[@"asset"])];view=[[BMItemView alloc]initWithImage:image];view.item=item;view.canvas=self;self.itemViews[key]=view;[self addSubview:view];}if([item[@"kind"]isEqual:@"apple"]){NSString *signature=dark?@"dark":@"light";if(![view.accessibilityIdentifier isEqual:signature]){view.image=BMPApple(dark);view.accessibilityIdentifier=signature;}}[self bringSubviewToFront:view];}
 for(NSString *key in [self.itemViews.allKeys copy])if(![alive containsObject:key]){[self.itemViews[key]removeFromSuperview];[self.itemViews removeObjectForKey:key];}[self setNeedsLayout];}
- (void)layoutSubviews{[super layoutSubviews];self.backgroundImage.frame=self.bounds;for(BMItemView *view in self.itemViews.allValues){NSDictionary *item=view.item;view.bounds=CGRectMake(0,0,self.bounds.size.width*[item[@"w"]doubleValue],self.bounds.size.height*[item[@"h"]doubleValue]);view.center=CGPointMake(self.bounds.size.width*[item[@"x"]doubleValue],self.bounds.size.height*[item[@"y"]doubleValue]);view.transform=CGAffineTransformScale(CGAffineTransformMakeRotation([item[@"rotation"]doubleValue]*M_PI/180),[item[@"flipX"]boolValue]?-1:1,[item[@"flipY"]boolValue]?-1:1);view.layer.borderWidth=item==self.selected?1.5:0;view.layer.borderColor=UIColor.whiteColor.CGColor;}}
- (UIImage *)renderAtSize:(CGSize)size{if(self.bounds.size.width<=0||self.bounds.size.height<=0)return nil;NSMutableDictionary *selected=self.selected;CGFloat border=self.layer.borderWidth;self.layer.borderWidth=0;self.selected=nil;[self setNeedsLayout];[self layoutIfNeeded];UIGraphicsBeginImageContextWithOptions(size,YES,1);CGContextRef context=UIGraphicsGetCurrentContext();CGContextScaleCTM(context,size.width/self.bounds.size.width,size.height/self.bounds.size.height);[self.layer renderInContext:context];UIImage *result=UIGraphicsGetImageFromCurrentImageContext();UIGraphicsEndImageContext();self.selected=selected;self.layer.borderWidth=border;[self setNeedsLayout];return result;}
@end
