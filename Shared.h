#import <UIKit/UIKit.h>
#import <rootless.h>

#define kNotify "com.0utlier.showtouch15/reload"
// Kept under the jailbreak root so sandboxed apps can read it.
#define kPrefsPath ROOT_PATH_NS(@"/var/mobile/Library/Preferences/com.0utlier.showtouch15.plist")
#define kDefaultColor @"#FF0000:1.000000"

static inline UIColor *STColor(id value) {
    NSString *string = [value isKindOfClass:[NSString class]] ? value : kDefaultColor;
    NSArray *parts = [string componentsSeparatedByString:@":"];
    NSString *hex = [parts[0] stringByReplacingOccurrencesOfString:@"#" withString:@""];
    unsigned int rgb = 0;
    if (hex.length != 6 || ![[NSScanner scannerWithString:hex] scanHexInt:&rgb]) rgb = 0xFF0000;
    CGFloat alpha = parts.count > 1 ? [parts[1] doubleValue] : 1.0;
    return [UIColor colorWithRed:((rgb >> 16) & 0xFF) / 255.0
                           green:((rgb >> 8) & 0xFF) / 255.0
                            blue:(rgb & 0xFF) / 255.0
                           alpha:alpha];
}

static inline NSString *STColorString(UIColor *color) {
    CGFloat r = 1, g = 0, b = 0, a = 1;
    [color getRed:&r green:&g blue:&b alpha:&a];
    #define ST_BYTE(x) ((int)lround(MIN(MAX((x), 0), 1) * 255))
    return [NSString stringWithFormat:@"#%02X%02X%02X:%f", ST_BYTE(r), ST_BYTE(g), ST_BYTE(b), a];
    #undef ST_BYTE
}

static inline NSDictionary *STOldDomain(NSString *domain) {
    NSString *path = [NSString stringWithFormat:@"/var/mobile/Library/Preferences/%@.plist", domain];
    NSMutableDictionary *result = [NSMutableDictionary dictionaryWithContentsOfFile:path] ?: [NSMutableDictionary dictionary];
    for (NSString *key in @[@"enabled", @"touchSize", @"touchColor"]) {
        id value = CFBridgingRelease(CFPreferencesCopyAppValue((__bridge CFStringRef)key, (__bridge CFStringRef)domain));
        if (value) result[key] = value;
    }
    return result;
}

// Copies ShowTouch (com.lnx.showtouch) settings once. Only call from SpringBoard or Settings.
static inline void STMigrate(void) {
    if ([[NSFileManager defaultManager] fileExistsAtPath:kPrefsPath]) return;
    NSDictionary *main = STOldDomain(@"com.lnx.showtouch");
    NSDictionary *color = STOldDomain(@"com.lnx.showtouch.color");
    NSMutableDictionary *prefs = [NSMutableDictionary dictionary];
    if (main[@"enabled"]) prefs[@"enabled"] = main[@"enabled"];
    if (main[@"touchSize"]) prefs[@"touchSize"] = main[@"touchSize"];
    if (color[@"touchColor"]) prefs[@"touchColor"] = color[@"touchColor"];
    if (prefs.count) [prefs writeToFile:kPrefsPath atomically:YES];
}
