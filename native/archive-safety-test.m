#import <Foundation/Foundation.h>
#import "SSZipArchive.h"
int main(int argc,const char **argv) {
    @autoreleasepool {
        if (argc!=2) return 2;
        NSString *root=@(argv[1]);
        for (NSString *name in @[@"valid",@"traversal",@"absolute",@"symlink"]) {
            NSString *destination=[root stringByAppendingPathComponent:[@"out-" stringByAppendingString:name]];
            [[NSFileManager defaultManager] createDirectoryAtPath:destination withIntermediateDirectories:YES attributes:nil error:nil];
            NSError *error=nil;
            BOOL result=[SSZipArchive unzipFileAtPath:[root stringByAppendingPathComponent:[name stringByAppendingString:@".zip"]] toDestination:destination overwrite:YES password:nil error:&error];
            if (result != [name isEqualToString:@"valid"]) { fprintf(stderr,"Unexpected archive result: %s\n",name.UTF8String); return 1; }
        }
        for (NSString *name in @[@"escape",@"absolute-escape",@"symlink-escape"]) if ([[NSFileManager defaultManager] fileExistsAtPath:[root stringByAppendingPathComponent:name]]) return 1;
        puts("Archive safety: valid IPA layout passed; traversal, absolute paths and escaping symlinks rejected.");
    }
    return 0;
}
