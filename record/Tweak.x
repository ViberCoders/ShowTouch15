// Lock screen screen recording, adapted from RecordAnywhere by Muirey03
// (https://github.com/Muirey03/RecordAnywhere). Updated for rootless iOS 15, December 2026.
// The extra iOS 15 methods were identified from lclrc's Dopamine build, RecordAnywhere 1.1.0.
#import <Foundation/Foundation.h>

@interface RPRecordingManager : NSObject
@end
@interface RPSystemRecordSession : NSObject
@end
@interface RPControlCenterModuleViewController : NSObject
@end

%group Daemon
%hook RPRecordingManager
// replayd never learns that the device is locked.
- (void)setUpDeviceLockNotifications {}
- (void)setDeviceLocked:(BOOL)locked { %orig(NO); }
- (BOOL)deviceLocked { return NO; }
// iOS 15: these are what still ended a recording on lock. nil also reads as NO.
- (id)checkDeviceLockedRequirement { return nil; }
- (void)handleDeviceLockedWarning {}
%end

%hook RPSystemRecordSession
- (void)handleDeviceLockedWarning {}
%end
%end

%group SpringBoard
%hook RPControlCenterModuleViewController
// Lets the Control Center record button work without unlocking.
- (void)moduleAuthenticateWithCompletionHandler:(void (^)(BOOL))completion {
    if (completion) completion(YES);
}
- (void)authenticateWithCompletionHandler:(void (^)(BOOL))completion {
    if (completion) completion(YES);
}
%end
%end

// Says in the system log whether each hooked method exists on this iOS version.
static void report(NSString *className, SEL selector) {
    Class cls = NSClassFromString(className);
    NSLog(@"[ShowTouch15] %@ %@: %@", className, NSStringFromSelector(selector),
          [cls instancesRespondToSelector:selector] ? @"found" : @"MISSING");
}

%ctor {
    @autoreleasepool {
        if ([[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.springboard"]) {
            // The class lives in a Control Center module that may not be loaded yet.
            [[NSBundle bundleWithPath:@"/System/Library/ControlCenter/Bundles/ReplayKitModule.bundle"] load];
            report(@"RPControlCenterModuleViewController", @selector(moduleAuthenticateWithCompletionHandler:));
            report(@"RPControlCenterModuleViewController", @selector(authenticateWithCompletionHandler:));
            %init(SpringBoard);
        } else {
            report(@"RPRecordingManager", @selector(setDeviceLocked:));
            report(@"RPRecordingManager", @selector(deviceLocked));
            report(@"RPRecordingManager", @selector(checkDeviceLockedRequirement));
            report(@"RPRecordingManager", @selector(handleDeviceLockedWarning));
            report(@"RPSystemRecordSession", @selector(handleDeviceLockedWarning));
            %init(Daemon);
        }
    }
}
