#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>
#import <CoreGraphics/CoreGraphics.h>
int main(int argc,char **argv) { @autoreleasepool {
    if(argc!=2)return 1;
    CGColorSpaceRef colors=CGColorSpaceCreateDeviceRGB();
    CGContextRef context=CGBitmapContextCreate(NULL,32,32,8,0,colors,kCGImageAlphaPremultipliedLast);
    CGColorSpaceRelease(colors); if(!context)return 2;
    CGContextSetRGBFillColor(context,.3,.3,.3,1);CGContextFillRect(context,CGRectMake(0,0,32,32));
    CGImageRef image=CGBitmapContextCreateImage(context);CGContextRelease(context);
    NSURL *url=[NSURL fileURLWithPath:[NSString stringWithUTF8String:argv[1]]];
    CGImageDestinationRef destination=CGImageDestinationCreateWithURL((__bridge CFURLRef)url,CFSTR("public.jpeg-2000"),1,NULL);
    if(!destination){CGImageRelease(image);return 3;}
    CGImageDestinationAddImage(destination,image,NULL);BOOL ok=CGImageDestinationFinalize(destination);
    CFRelease(destination);CGImageRelease(image);return ok?0:4;
} }
