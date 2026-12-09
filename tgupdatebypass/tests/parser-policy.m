#import "../ParserPolicy.h"
#include <assert.h>
#include <stdio.h>
int main(void){@autoreleasepool{
 NSData *original=[@"real response" dataUsingEncoding:NSUTF8StringEncoding];
 NSData *none=[NSData dataWithBytes:TGNoAppUpdateBytes length:4];
 NSObject *sentinel=[NSObject new];__block NSUInteger calls=0;
 TGResponseParser parser=^id(NSData *data){calls++;return[data isEqual:none]?sentinel:data;};
 assert(TGParseUpdateAnswer(parser,original,NO)==original&&calls==1);
 assert(TGParseUpdateAnswer(parser,original,YES)==sentinel&&calls==2);
 TGResponseParser unsupported=^id(NSData *data){return[data isEqual:none]?nil:data;};
 assert(TGParseUpdateAnswer(unsupported,original,YES)==original);
 TGResponseParser throwing=^id(NSData *data){if([data isEqual:none])@throw[NSException exceptionWithName:@"UnsupportedConstructor" reason:nil userInfo:nil];return data;};
 assert(TGParseUpdateAnswer(throwing,original,YES)==original);
 assert(!TGParseUpdateAnswer(nil,original,YES));assert(!TGWrapUpdateParser(nil,YES));
 TGResponseParser generic=TGWrapUpdateParser(parser,NO);
 assert(generic==parser);assert(generic(original)==original);
 assert(TGWrapUpdateParser(parser,YES)(original)==sentinel);
 const uint8_t legacy[]={0x11,0xf3,0x87,0x89};
 const uint8_t middle[]={0x8f,0x15,0xa7,0x1d};
 const uint8_t modern[]={0x30,0xce,0xbb,0xcc};
 for(NSData *response in @[[NSData dataWithBytes:legacy length:4],[NSData dataWithBytes:middle length:4],[NSData dataWithBytes:modern length:4]]){
  assert(generic(response)==response);assert(TGWrapUpdateParser(parser,YES)(response)==sentinel);
  assert(TGWrapUpdateParser(unsupported,NO)(response)==response);
 }
 const uint8_t nested[]={0x15,0xc4,0xb5,0x1c,0x30,0xce,0xbb,0xcc};
 NSData *other=[NSData dataWithBytes:nested length:sizeof(nested)];
 assert(generic(other)==other);
 assert(generic(none)==sentinel);
 puts("TG parser policy: unrelated parser identity retained, three update formats, unknown requests unchanged, nil/throwing parser fallback passed.");
}return 0;}
