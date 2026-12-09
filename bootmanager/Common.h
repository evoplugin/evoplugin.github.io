#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <ImageIO/ImageIO.h>
#include <spawn.h>
#include <sys/wait.h>
#include <sys/stat.h>
#include <math.h>
#include <unistd.h>
#include <errno.h>

#define BM_DIRECTORY @"/var/mobile/Library/Application Support/BootManager"
#if BM_ROOTLESS
#define BM_PREFIX @"/var/jb"
#else
#define BM_PREFIX @""
#endif

static inline CGFloat BMNumber(id value, CGFloat fallback, CGFloat minimum, CGFloat maximum) {
    double number = [value isKindOfClass:NSNumber.class] ? [value doubleValue] : fallback;
    return isfinite(number) ? MIN(maximum, MAX(minimum, number)) : fallback;
}
static inline NSMutableDictionary *BMConfiguration(NSDictionary *value) {
    if (![value isKindOfClass:NSDictionary.class]) value = @{};
    return [@{@"enabled": @([value[@"enabled"] isKindOfClass:NSNumber.class] && [value[@"enabled"] boolValue]),
              @"custom": @([value[@"custom"] isKindOfClass:NSNumber.class] && [value[@"custom"] boolValue]),
              @"light": @([value[@"light"] isKindOfClass:NSNumber.class] && [value[@"light"] boolValue]),
              @"composite": @([value[@"composite"] isKindOfClass:NSNumber.class] && [value[@"composite"] boolValue]),
              @"backgroundRGB": ([value[@"backgroundRGB"] isKindOfClass:NSArray.class]&&[value[@"backgroundRGB"] count]==3)?@[@(BMNumber(value[@"backgroundRGB"][0],0,0,255)),@(BMNumber(value[@"backgroundRGB"][1],0,0,255)),@(BMNumber(value[@"backgroundRGB"][2],0,0,255))]:(([value[@"light"] isKindOfClass:NSNumber.class]&&[value[@"light"]boolValue])?@[@255,@255,@255]:@[@0,@0,@0]),
              @"size": @(BMNumber(value[@"size"], .18, .08, .8)),
              @"x": @(BMNumber(value[@"x"], .5, .1, .9)),
              @"y": @(BMNumber(value[@"y"], .5, .1, .9))} mutableCopy];
}
static inline void BMDrawLogo(CGSize size, NSDictionary *config, UIImage *image) {
    BOOL light = [config[@"light"] boolValue];
    NSArray *rgb=config[@"backgroundRGB"];
    UIColor *background=[rgb isKindOfClass:NSArray.class]&&rgb.count==3?[UIColor colorWithRed:BMNumber(rgb[0],0,0,255)/255 green:BMNumber(rgb[1],0,0,255)/255 blue:BMNumber(rgb[2],0,0,255)/255 alpha:1]:(light?UIColor.whiteColor:UIColor.blackColor);
    [background setFill];
    UIRectFill((CGRect){CGPointZero, size});
    if([config[@"composite"]boolValue]&&image){[image drawInRect:(CGRect){CGPointZero,size}];return;}
    CGFloat side = size.width * BMNumber(config[@"size"], .18, .08, .8);
    CGPoint center = CGPointMake(size.width * BMNumber(config[@"x"], .5, .1, .9), size.height * BMNumber(config[@"y"], .5, .1, .9));
    if ([config[@"custom"] boolValue] && image) {
        CGFloat scale = side / MAX(image.size.width, image.size.height);
        CGSize fitted = CGSizeMake(image.size.width * scale, image.size.height * scale);
        [image drawInRect:CGRectMake(center.x-fitted.width/2, center.y-fitted.height/2, fitted.width, fitted.height)];
    } else {
        NSDictionary *attributes = @{NSFontAttributeName:[UIFont systemFontOfSize:side], NSForegroundColorAttributeName:light ? UIColor.blackColor : UIColor.whiteColor};
        NSString *apple = @"\uf8ff";
        CGSize glyph = [apple sizeWithAttributes:attributes];
        [apple drawAtPoint:CGPointMake(center.x-glyph.width/2,center.y-glyph.height/2) withAttributes:attributes];
    }
}
static inline UIImage *BMRender(CGSize size, NSDictionary *config, UIImage *image) {
    UIGraphicsBeginImageContextWithOptions(size, YES, 1);
    BMDrawLogo(size, config, image);
    UIImage *rendered = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();
    return rendered;
}
static inline int BMRunHelper(const char *action) {
    NSString *path = [BM_PREFIX stringByAppendingString:@"/usr/libexec/bootmanager-helper"];
    char *arguments[] = {(char *)path.fileSystemRepresentation, (char *)action, NULL};
    char *environment[] = {(char *)"PATH=/var/jb/usr/bin:/usr/bin:/bin", (char *)"HOME=/var/mobile", NULL};
    pid_t child = 0;
    int result = posix_spawn(&child, arguments[0], NULL, NULL, arguments, environment);
    if (result) return 100 + result;
    int status = 0;
    while (waitpid(child, &status, 0) < 0) { if (errno != EINTR) return 101; }
    return WIFEXITED(status) ? WEXITSTATUS(status) : 102;
}
