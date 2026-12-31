// ShowTouch15: rootless iOS 15 port of ShowTouch by LonestarX (GPL-3.0). Modified December 2026.
#import "Shared.h"

@interface STWindow : UIWindow
@end
@implementation STWindow
- (BOOL)_ignoresHitTest { return YES; }
- (BOOL)_canBecomeKeyWindow { return NO; }
@end

static NSInteger mode = 1;          // 0 off, 1 always, 2 only while the screen is captured
static CGFloat touchSize = 30;
static UIColor *touchColor;
static NSMapTable<UITouch *, STWindow *> *dots;

static void clearDots(void) {
    for (STWindow *dot in dots.objectEnumerator) dot.hidden = YES;
    [dots removeAllObjects];
}

static void removeDot(UITouch *touch) {
    [dots objectForKey:touch].hidden = YES;
    [dots removeObjectForKey:touch];
}

static void showTouch(UITouch *touch) {
    UIWindow *window = touch.window;
    BOOL over = touch.phase == UITouchPhaseEnded || touch.phase == UITouchPhaseCancelled;
    if (over || !window || mode == 0 || (mode == 2 && !window.screen.isCaptured)) {
        removeDot(touch);
        return;
    }
    UIWindowScene *scene = window.windowScene;
    id<UICoordinateSpace> space = scene ? scene.coordinateSpace : window.screen.coordinateSpace;
    CGPoint point = [window convertPoint:[touch locationInView:nil] toCoordinateSpace:space];

    STWindow *dot = [dots objectForKey:touch];
    if (!dot) {
        dot = scene ? [[STWindow alloc] initWithWindowScene:scene]
                    : [[STWindow alloc] initWithFrame:CGRectZero];
        dot.userInteractionEnabled = NO;
        dot.windowLevel = UIWindowLevelStatusBar + 100000;
        [dots setObject:dot forKey:touch];
    }
    dot.bounds = CGRectMake(0, 0, touchSize, touchSize);
    dot.center = point;
    dot.backgroundColor = touchColor;
    dot.layer.cornerRadius = touchSize / 2;
    dot.hidden = NO;
}

%hook UIApplication
- (void)sendEvent:(UIEvent *)event {
    %orig;
    if (event.type != UIEventTypeTouches) return;
    for (UITouch *touch in event.allTouches) showTouch(touch);
}
%end

static void reloadPrefs(void) {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:kPrefsPath];
    mode = prefs[@"enabled"] ? [prefs[@"enabled"] integerValue] : 1;
    touchSize = prefs[@"touchSize"] ? [prefs[@"touchSize"] doubleValue] : 30;
    touchColor = STColor(prefs[@"touchColor"]);
    if (mode == 0) clearDots();
}

static void prefsChanged(CFNotificationCenterRef c, void *o, CFStringRef n, const void *obj, CFDictionaryRef info) {
    dispatch_async(dispatch_get_main_queue(), ^{ reloadPrefs(); });
}

%ctor {
    @autoreleasepool {
        dots = [[NSMapTable alloc] initWithKeyOptions:NSPointerFunctionsStrongMemory | NSPointerFunctionsObjectPointerPersonality
                                         valueOptions:NSPointerFunctionsStrongMemory
                                             capacity:5];
        if ([[NSBundle mainBundle].bundleIdentifier isEqualToString:@"com.apple.springboard"]) STMigrate();
        reloadPrefs();
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(), NULL, prefsChanged,
                                        CFSTR(kNotify), NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
        // A touch that never gets an end event must not leave a dot behind.
        for (NSString *name in @[UIApplicationWillResignActiveNotification, UIApplicationDidEnterBackgroundNotification]) {
            [[NSNotificationCenter defaultCenter] addObserverForName:name object:nil queue:nil
                                                          usingBlock:^(NSNotification *note) { clearDots(); }];
        }
        %init;
    }
}
