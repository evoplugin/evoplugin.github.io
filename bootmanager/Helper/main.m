#import <Foundation/Foundation.h>
#import <ImageIO/ImageIO.h>
#import <CommonCrypto/CommonDigest.h>
#include <sys/stat.h>
#include <fcntl.h>
#include <unistd.h>
#include <errno.h>
#include <string.h>
#include <grp.h>
#include <sys/wait.h>
#include <signal.h>

#ifndef BM_MOBILE_UID
#define BM_MOBILE_UID 501
#endif
#define BM_LIMIT (16*1024*1024)

static NSString *BMBasePath(void) {
#ifdef BM_HELPER_TEST
    return [[NSString stringWithUTF8String:getenv("BM_TEST_ROOT")] stringByAppendingPathComponent:@"basebin"];
#else
    return @"/var/jb/basebin";
#endif
}
static NSString *BMInputPath(void) {
#ifdef BM_HELPER_TEST
    return [[NSString stringWithUTF8String:getenv("BM_TEST_ROOT")] stringByAppendingPathComponent:@"data/pending.jp2"];
#else
    return @"/var/mobile/Library/Application Support/BootManager/pending.jp2";
#endif
}
static NSData *BMReadFD(int fd, uid_t owner, size_t limit) {
    struct stat s;
    if (fd<0 || fstat(fd,&s) || !S_ISREG(s.st_mode) || s.st_uid!=owner || s.st_nlink!=1 || s.st_size<0 || (uint64_t)s.st_size>limit || (s.st_mode&0022)) return nil;
    NSMutableData *data=[NSMutableData dataWithLength:(NSUInteger)s.st_size]; size_t offset=0;
    while(offset<data.length) { ssize_t n=read(fd,(char *)data.mutableBytes+offset,data.length-offset); if(n<0&&errno==EINTR)continue; if(n<=0)return nil; offset+=(size_t)n; }
    return data;
}
static NSData *BMReadAt(int directory, const char *name, size_t limit) {
    int fd=openat(directory,name,O_RDONLY|O_NOFOLLOW|O_CLOEXEC);
    NSData *data=BMReadFD(fd,0,limit); if(fd>=0)close(fd); return data;
}
static BOOL BMSafeDestination(int directory,const char *name) {
    struct stat s; if(fstatat(directory,name,&s,AT_SYMLINK_NOFOLLOW))return errno==ENOENT;
    return S_ISREG(s.st_mode)&&s.st_uid==0&&s.st_nlink==1&&!(s.st_mode&0022);
}
static BOOL BMWriteAt(int directory,const char *name,NSData *data,mode_t mode) {
    if(!BMSafeDestination(directory,name))return NO;
    char temporary[80]; snprintf(temporary,sizeof(temporary),".bootmanager-%08x-%08x",arc4random(),arc4random());
    int fd=openat(directory,temporary,O_WRONLY|O_CREAT|O_EXCL|O_NOFOLLOW|O_CLOEXEC,mode); if(fd<0)return NO;
    BOOL success=YES; size_t offset=0;
    while(offset<data.length) { ssize_t n=write(fd,(const char *)data.bytes+offset,data.length-offset); if(n<0&&errno==EINTR)continue; if(n<=0){success=NO;break;} offset+=(size_t)n; }
    if(fchown(fd,0,0)||fchmod(fd,mode)||fsync(fd))success=NO;
    if(close(fd))success=NO;
    if(success && renameat(directory,temporary,directory,name))success=NO;
    if(!success)unlinkat(directory,temporary,0);
    return success;
}
static NSString *BMHash(NSData *data) {
    if(!data)return @"";
    unsigned char hash[CC_SHA256_DIGEST_LENGTH]; CC_SHA256(data.bytes,(CC_LONG)data.length,hash);
    NSMutableString *value=[NSMutableString new]; for(int i=0;i<CC_SHA256_DIGEST_LENGTH;i++)[value appendFormat:@"%02x",hash[i]]; return value;
}
static BOOL BMValidImage(NSData *data) {
    if(!data.length || data.length>BM_LIMIT)return NO;
    CGImageSourceRef source=CGImageSourceCreateWithData((__bridge CFDataRef)data,NULL); if(!source)return NO;
    BOOL valid=NO;
    if(CGImageSourceGetCount(source)==1 && CGImageSourceGetType(source) && CFEqual(CGImageSourceGetType(source),CFSTR("public.jpeg-2000"))) {
        NSDictionary *p=CFBridgingRelease(CGImageSourceCopyPropertiesAtIndex(source,0,NULL));
        uint64_t w=[p[(__bridge id)kCGImagePropertyPixelWidth] unsignedLongLongValue],h=[p[(__bridge id)kCGImagePropertyPixelHeight] unsignedLongLongValue];
        if(w>0 && h>0 && w<=4096 && h<=4096 && w*h<=12000000) { CGImageRef image=CGImageSourceCreateImageAtIndex(source,0,NULL); valid=image!=NULL; if(image)CGImageRelease(image); }
    }
    CFRelease(source); return valid;
}
static BOOL BMNativeAvailable(int directory) {
    NSData *hook=BMReadAt(directory,"launchdhook.dylib",32*1024*1024);
    if(!hook)return NO;
    const char marker[]="bootlogo.jp2";
    return memmem(hook.bytes,hook.length,marker,sizeof(marker)-1)!=NULL;
}
static BOOL BMValidateAsMobile(NSData *image) {
#ifdef BM_HELPER_TEST
    NSString *path=[[NSString stringWithUTF8String:getenv("BM_TEST_ROOT")] stringByAppendingPathComponent:@"validator"];
#elif BM_ROOTLESS
    NSString *path=@"/var/jb/usr/libexec/bootmanager-validate";
#else
    NSString *path=@"/usr/libexec/bootmanager-validate";
#endif
    const char *executable=path.fileSystemRepresentation;
    struct stat validator; if(lstat(executable,&validator)||!S_ISREG(validator.st_mode)||validator.st_uid!=0||(validator.st_mode&0022)||(validator.st_mode&(S_ISUID|S_ISGID)))return NO;
    int channel[2];if(pipe(channel))return NO;
    signal(SIGPIPE,SIG_IGN);
    pid_t child=fork();
    if(child==0) {
        close(channel[1]);
        if(channel[0]!=STDIN_FILENO) {if(dup2(channel[0],STDIN_FILENO)<0)_exit(13);close(channel[0]);}
        if(setgroups(0,NULL)||setgid(BM_MOBILE_UID)||setuid(BM_MOBILE_UID))_exit(13);
        char *args[]={(char *)executable,"validate",NULL};char *env[]={"PATH=/usr/bin:/bin","HOME=/var/mobile",NULL};
        execve(executable,args,env);_exit(13);
    }
    close(channel[0]);if(child<0){close(channel[1]);return NO;}
    size_t offset=0;BOOL written=YES;
    while(offset<image.length){ssize_t n=write(channel[1],(const char *)image.bytes+offset,image.length-offset);if(n<0&&errno==EINTR)continue;if(n<=0){written=NO;break;}offset+=(size_t)n;}
    close(channel[1]);int status=0;pid_t waited;
    do{waited=waitpid(child,&status,0);}while(waited<0&&errno==EINTR);
    return written&&waited==child&&WIFEXITED(status)&&WEXITSTATUS(status)==0;
}
static int BMApply(int directory,NSData *image) {
    if(!BMSafeDestination(directory,"bootlogo.jp2"))return 23;
    NSData *oldState=BMReadAt(directory,".bootmanager-state.plist",65536);
    NSDictionary *state=oldState ? [NSPropertyListSerialization propertyListWithData:oldState options:NSPropertyListImmutable format:NULL error:NULL] : nil;
    if(oldState && ![state isKindOfClass:NSDictionary.class])return 23;
    BOOL fresh=!state;
    if(fresh) {
        struct stat info; BOOL exists=fstatat(directory,"bootlogo.jp2",&info,AT_SYMLINK_NOFOLLOW)==0;
        NSData *original=exists ? BMReadAt(directory,"bootlogo.jp2",BM_LIMIT) : nil;
        if(exists && !original)return 23;
        if(original && !BMWriteAt(directory,"bootlogo.bootmanager-original.jp2",original,0644))return 24;
        state=@{@"hadOriginal":@(exists),@"originalHash":original ? BMHash(original) : @""};
    }
    NSMutableDictionary *next=[state mutableCopy]; next[@"appliedHash"]=BMHash(image);
    NSData *stateData=[NSPropertyListSerialization dataWithPropertyList:next format:NSPropertyListBinaryFormat_v1_0 options:0 error:NULL];
    if(!stateData || !BMWriteAt(directory,".bootmanager-state.plist",stateData,0600))return 24;
    if(!BMWriteAt(directory,"bootlogo.jp2",image,0644)) {
        if(oldState)BMWriteAt(directory,".bootmanager-state.plist",oldState,0600);
        else {unlinkat(directory,".bootmanager-state.plist",0);unlinkat(directory,"bootlogo.bootmanager-original.jp2",0);}
        return 24;
    }
    return 0;
}
static int BMRestore(int directory) {
    struct stat s; if(fstatat(directory,".bootmanager-state.plist",&s,AT_SYMLINK_NOFOLLOW))return errno==ENOENT ? 0 : 23;
    NSData *bytes=BMReadAt(directory,".bootmanager-state.plist",65536);
    NSDictionary *state=bytes ? [NSPropertyListSerialization propertyListWithData:bytes options:NSPropertyListImmutable format:NULL error:NULL] : nil;
    if(![state isKindOfClass:NSDictionary.class] || ![state[@"hadOriginal"] isKindOfClass:NSNumber.class] || ![state[@"appliedHash"] isKindOfClass:NSString.class])return 23;
    NSData *current=BMReadAt(directory,"bootlogo.jp2",BM_LIMIT);
    if(![BMHash(current) isEqual:state[@"appliedHash"]])return 25;
    if([state[@"hadOriginal"] boolValue]) {
        NSData *backup=BMReadAt(directory,"bootlogo.bootmanager-original.jp2",BM_LIMIT);
        if(!backup || ![BMHash(backup) isEqual:state[@"originalHash"]] || !BMWriteAt(directory,"bootlogo.jp2",backup,0644))return 24;
    } else if(unlinkat(directory,"bootlogo.jp2",0))return 24;
    unlinkat(directory,".bootmanager-state.plist",0); unlinkat(directory,"bootlogo.bootmanager-original.jp2",0); return 0;
}
static int BMRestart(BOOL native) {
#ifdef BM_HELPER_TEST
    return 20;
#else
    if(setgid(0)||setuid(0))return 13;
    const char *launchers[]={"/var/jb/usr/bin/launchctl","/var/jb/bin/launchctl","/bin/launchctl"};
    const char *respringers[]={"/var/jb/usr/bin/sbreload","/usr/bin/sbreload"};
    char *environment[]={"PATH=/var/jb/usr/bin:/usr/bin:/bin","HOME=/var/root",NULL};
    if(native) for(size_t i=0;i<sizeof(launchers)/sizeof(launchers[0]);i++) { if(access(launchers[i],X_OK)==0){char *args[]={(char *)launchers[i],"reboot","userspace",NULL};execve(args[0],args,environment);} }
    for(size_t i=0;i<sizeof(respringers)/sizeof(respringers[0]);i++) {if(access(respringers[i],X_OK)==0){char *args[]={(char *)respringers[i],NULL};execve(args[0],args,environment);} }
    return 26;
#endif
}
int main(int argc,char **argv) { @autoreleasepool {
    if(argc==2&&!strcmp(argv[1],"validate")) {
        if(getuid()!=BM_MOBILE_UID||geteuid()!=BM_MOBILE_UID)return 13;
        NSMutableData *data=[NSMutableData new];unsigned char buffer[16384];ssize_t n;
        while((n=read(STDIN_FILENO,buffer,sizeof(buffer)))!=0){if(n<0){if(errno==EINTR)continue;return 21;}if(data.length+(size_t)n>BM_LIMIT)return 21;[data appendBytes:buffer length:(NSUInteger)n];}
        return BMValidImage(data)?0:21;
    }
    uid_t caller=getuid(); if(argc!=2 || (caller!=0 && caller!=BM_MOBILE_UID))return 22;
    BOOL apply=!strcmp(argv[1],"apply"),restore=!strcmp(argv[1],"restore"),status=!strcmp(argv[1],"status"),restart=!strcmp(argv[1],"restart");
    if(!apply&&!restore&&!status&&!restart)return 22;
    if(geteuid()!=0)return 13;
    NSData *image=nil;
    if(apply) {
        if(seteuid(BM_MOBILE_UID))return 13;
        int input=open(BMInputPath().fileSystemRepresentation,O_RDONLY|O_NOFOLLOW|O_CLOEXEC);
        image=BMReadFD(input,BM_MOBILE_UID,BM_LIMIT);if(input>=0)close(input);
        if(seteuid(0))return 13;
        BOOL valid=image && BMValidateAsMobile(image);
        if(!valid)return 21;
    }
    int directory=open(BMBasePath().fileSystemRepresentation,O_RDONLY|O_DIRECTORY|O_NOFOLLOW|O_CLOEXEC);struct stat base;
    BOOL protected=directory>=0 && fstat(directory,&base)==0 && base.st_uid==0 && !(base.st_mode&0022);
    BOOL native=protected && BMNativeAvailable(directory);
    int result=20;
    if(restart)result=BMRestart(native);
    else if(protected && restore)result=BMRestore(directory);
    else if(native)result=apply ? BMApply(directory,image) : 0;
    if(directory>=0)close(directory);return result;
} }
