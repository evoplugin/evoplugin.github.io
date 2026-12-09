#import "../Project.h"
#include <assert.h>
#include <stdio.h>
int main(void){@autoreleasepool{
 assert(![BMPProjectFilename(YES)isEqual:BMPProjectFilename(NO)]);
 NSString *folder=[NSTemporaryDirectory()stringByAppendingPathComponent:NSUUID.UUID.UUIDString];[NSFileManager.defaultManager createDirectoryAtPath:folder withIntermediateDirectories:NO attributes:nil error:nil];
 [@{@"target":@"apple"}writeToFile:[folder stringByAppendingPathComponent:BMPProjectFilename(YES)] atomically:YES];[@{@"target":@"jailbreak"}writeToFile:[folder stringByAppendingPathComponent:BMPProjectFilename(NO)] atomically:YES];
 assert([[NSDictionary dictionaryWithContentsOfFile:[folder stringByAppendingPathComponent:BMPProjectFilename(YES)]][@"target"]isEqual:@"apple"]);assert([[NSDictionary dictionaryWithContentsOfFile:[folder stringByAppendingPathComponent:BMPProjectFilename(NO)]][@"target"]isEqual:@"jailbreak"]);[NSFileManager.defaultManager removeItemAtPath:folder error:nil];
 assert(!BMPAssetName(@"../logo.png"));assert(!BMPAssetName(@"/tmp/a.png"));assert(BMPAssetName(@"01234567-0123-0123-0123-012345678901.png"));
 NSMutableArray *items=[NSMutableArray new];for(int i=0;i<150;i++)[items addObject:@{@"id":[NSString stringWithFormat:@"%d",i],@"kind":@"photo",@"asset":@"01234567-0123-0123-0123-012345678901.png",@"w":@(-5),@"h":@99,@"x":@(NAN),@"rotation":@999}];
 NSDictionary *p=BMPNormalize(@{@"items":items,@"backgroundRGB":@[@(-1),@999,@(NAN)],@"backgroundAsset":@"../../private.png"});assert([p[@"items"]count]==100);assert(!p[@"backgroundAsset"]);assert([p[@"backgroundRGB"][0]intValue]==0&&[p[@"backgroundRGB"][1]intValue]==255&&[p[@"backgroundRGB"][2]intValue]==0);NSDictionary *first=p[@"items"][0];assert([first[@"w"]doubleValue]==.02&&[first[@"h"]doubleValue]==2&&[first[@"x"]doubleValue]==.5&&[first[@"rotation"]doubleValue]==180);
 assert([BMPNormalize(@{@"items":@[]})[@"items"]count]==0);assert([BMPNormalize(@{@"items":@[@{@"id":@"a",@"kind":@"apple"},@{@"id":@"a",@"kind":@"apple"},@{@"kind":@"photo",@"asset":@"../bad.png"}]})[@"items"]count]==1);
 puts("Project: 100 photos, empty canvas, duplicate IDs, RGB/transform bounds and traversal rejection passed.");
}return 0;}
