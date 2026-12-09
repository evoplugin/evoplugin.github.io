#ifndef TGUPDATEBYPASS_PARSER_POLICY_H
#define TGUPDATEBYPASS_PARSER_POLICY_H
#import <Foundation/Foundation.h>
#include "UpdatePolicy.h"
typedef id (^TGResponseParser)(NSData *data);
static inline id TGParseUpdateAnswer(TGResponseParser parser,NSData *original,BOOL enabled){
 if(!parser)return nil;if(enabled){@try{id value=parser([NSData dataWithBytes:TGNoAppUpdateBytes length:sizeof(TGNoAppUpdateBytes)]);if(value)return value;}@catch(NSException *exception){}}
 return parser(original);
}
static inline TGResponseParser TGWrapUpdateParser(TGResponseParser parser,BOOL updateRequest){
 // Preserve the exact parser object for every unrelated request.
 if(!parser||!updateRequest)return parser;TGResponseParser original=[parser copy];
 return[^id(NSData *data){return TGParseUpdateAnswer(original,data,YES);} copy];
}
#endif
