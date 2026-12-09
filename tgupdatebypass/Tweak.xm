#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <dispatch/dispatch.h>
#import <mach-o/dyld.h>
#include <atomic>
#import "../shared/RuntimeGuard.h"
#import "ParserPolicy.h"

// Always active in Telegram. No preference domain, toggles or account data.
static BOOL TGUpdatePayload(NSData *payload){return[payload isKindOfClass:NSData.class]&&TGIsUpdateRequest(payload.bytes,payload.length);}
%group TGModern
%hook MTRequest
- (void)setPayload:(NSData *)payload metadata:(id)metadata shortMetadata:(id)shortMetadata responseParser:(TGResponseParser)parser{
 %orig(payload,metadata,shortMetadata,TGWrapUpdateParser(parser,TGUpdatePayload(payload)));
}
%end
%end
%group TGLegacy
%hook MTRequest
- (void)setPayload:(NSData *)payload metadata:(id)metadata responseParser:(TGResponseParser)parser{
 %orig(payload,metadata,TGWrapUpdateParser(parser,TGUpdatePayload(payload)));
}
%end
%end
%group TGReader
%hook MTRequest
- (TGResponseParser)responseParser{return TGWrapUpdateParser(%orig,NO);}
%end
%end
static void TGInstall(void){
 static BOOL modern=NO,legacy=NO,reader=NO;Class request=NSClassFromString(@"MTRequest");
 EVType four[]={EVObject,EVObject,EVObject,EVBlock},three[]={EVObject,EVObject,EVBlock};
 if(!modern&&EVMethodMatches(request,NSSelectorFromString(@"setPayload:metadata:shortMetadata:responseParser:"),NO,EVVoid,four,4)){modern=YES;%init(TGModern);}
 if(!legacy&&EVMethodMatches(request,NSSelectorFromString(@"setPayload:metadata:responseParser:"),NO,EVVoid,three,3)){legacy=YES;%init(TGLegacy);}
 if(!modern&&!legacy&&!reader&&EVMethodMatches(request,NSSelectorFromString(@"responseParser"),NO,EVBlock,NULL,0)){reader=YES;%init(TGReader);}
}
static std::atomic_bool TGQueued(false);
static void TGImageAdded(const struct mach_header *header,intptr_t slide){
 if(TGQueued.exchange(true))return;
 dispatch_async(dispatch_get_main_queue(),^{TGQueued.store(false);TGInstall();});
}
%ctor{
 // Re-signed copies may have a different bundle ID but the same executable.
 if(![[NSBundle.mainBundle objectForInfoDictionaryKey:@"CFBundleExecutable"]isEqualToString:@"Telegram"])return;
 TGInstall();_dyld_register_func_for_add_image(TGImageAdded);
}
