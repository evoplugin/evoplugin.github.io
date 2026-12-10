#pragma once
#import <Foundation/Foundation.h>
static inline BOOL PABlockedClassName(NSString *name){
    return [name hasPrefix:@"CCUI"]||[name hasPrefix:@"CCUIModular"]||[name hasPrefix:@"CS"]||
        [name hasPrefix:@"SBLock"]||[name hasPrefix:@"SBUILock"]||[name hasPrefix:@"SBStatusBar"]||
        [name hasPrefix:@"UIKeyboard"]||[name hasPrefix:@"UIRemoteKeyboard"];
}
static inline NSInteger PAClassRole(NSString *name){
    static NSSet *home,*apps;static dispatch_once_t once;dispatch_once(&once,^{
        home=[NSSet setWithArray:@[@"SBIconView",@"SBIconImageView",@"SBFolderIconView",@"SBFolderContainerView",@"SBFloatyFolderView",@"SBDockView"]];
        apps=[NSSet setWithArray:@[@"SBAppView",@"SBSceneView",@"SBAppContainerView",@"SBAppSwitcherSnapshotView",@"SBAppSwitcherReusableSnapshotView"]];
    });return [home containsObject:name]?1:([apps containsObject:name]?2:0);
}

