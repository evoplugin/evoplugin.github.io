#ifndef ICONCUSTOM_IMAGE_APPEARANCE_H
#define ICONCUSTOM_IMAGE_APPEARANCE_H
#import <Foundation/Foundation.h>
#import <CoreImage/CoreImage.h>
#import <CoreGraphics/CoreGraphics.h>
#import <dispatch/dispatch.h>
#include <math.h>
// Produces a new native icon bitmap. No colour overlay is attached to icon views.
static inline CGImageRef ICCreateAppearance(CGImageRef source,NSInteger mode,unsigned rgb,BOOL glass) CF_RETURNS_RETAINED {
 if(!source)return NULL;CIImage *image=[CIImage imageWithCGImage:source];CGRect extent=image.extent;
 if(CGRectIsEmpty(extent)||CGRectIsInfinite(extent))return NULL;
 @try{
  if(mode==3){CIFilter *filter=[CIFilter filterWithName:@"CIFalseColor"];[filter setValue:image forKey:kCIInputImageKey];[filter setValue:[CIColor colorWithRed:.035 green:.035 blue:.04] forKey:@"inputColor0"];[filter setValue:[CIColor colorWithRed:((rgb>>16)&255)/255. green:((rgb>>8)&255)/255. blue:(rgb&255)/255.] forKey:@"inputColor1"];image=filter.outputImage;}
  else if(mode==1){CIFilter *filter=[CIFilter filterWithName:@"CIGammaAdjust"];[filter setValue:image forKey:kCIInputImageKey];[filter setValue:@1.55 forKey:@"inputPower"];image=filter.outputImage;}
  if(glass){CIFilter *filter=[CIFilter filterWithName:@"CIColorControls"];[filter setValue:image forKey:kCIInputImageKey];[filter setValue:@.055 forKey:kCIInputBrightnessKey];[filter setValue:@.9 forKey:kCIInputSaturationKey];image=filter.outputImage;CIFilter *alpha=[CIFilter filterWithName:@"CIColorMatrix"];[alpha setValue:image forKey:kCIInputImageKey];[alpha setValue:[CIVector vectorWithX:0 Y:0 Z:0 W:.88] forKey:@"inputAVector"];image=alpha.outputImage;}
  if(!image)return NULL;static CIContext *context;static dispatch_once_t once;dispatch_once(&once,^{context=[CIContext contextWithOptions:nil];});return[context createCGImage:image fromRect:extent];
 }@catch(NSException *exception){return NULL;}
}
#endif
