#import <UIKit/UIKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>
#import <rootless.h>

#define kDirectPrefsPath @"/var/mobile/Library/Preferences/com.xres.stretch.plist"
#define kRootlessPrefsPath ROOT_PATH_NS(@"/var/mobile/Library/Preferences/com.xres.stretch.plist")
#define kReloadNotification CFSTR("com.xres.stretch/ReloadPrefs")

// iPhone X native defaults: 1125 x 2436 px @3x (375 x 812 pt)
static const CGFloat kDefaultIPhoneXWidthPx  = 1125.0;
static const CGFloat kDefaultIPhoneXHeightPx = 2436.0;
static const CGFloat kMinCustomPx            = 240.0;
static const CGFloat kMaxCustomPx            = 4096.0;

typedef NS_ENUM(NSInteger, XResPresetMode) {
    XResPresetDefault = 0, // 1125x2436 (iPhone X native)
    XResPreset43      = 1, // 4:3 aspect ratio
    XResPreset169     = 2, // 16:9 aspect ratio
    XResPresetCustom  = 3  // User-defined width & height in pixels
};

typedef NS_ENUM(NSInteger, XResAppScope) {
    XResScopeSelectedApps = 0,
    XResScopeAllApps      = 1,
    XResScopeEverywhere   = 2
};

static BOOL gEnabled = NO;
static XResPresetMode gPresetMode = XResPreset43;
static BOOL gStretchEnabled = YES;
static XResAppScope gAppScope = XResScopeEverywhere;
static CGFloat gCustomWidthPx = 1500.0;
static CGFloat gCustomHeightPx = 1125.0;
static NSSet<NSString *> *gSelectedApps = nil;

static BOOL gIsAdjustingWindow = NO;

static BOOL isSystemProtectedBundle(NSString *bundleID) {
    if (!bundleID || bundleID.length == 0) return YES;
    static NSSet *protectedSet = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        protectedSet = [NSSet setWithObjects:
            @"com.apple.Preferences",
            @"com.apple.backboardd",
            @"com.apple.mobilephone",
            @"com.apple.InCallService",
            nil];
    });
    return [protectedSet containsObject:bundleID];
}

static NSDictionary *readMergedPreferences(void) {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:kRootlessPrefsPath];
    if (!prefs || prefs.count == 0) {
        prefs = [NSDictionary dictionaryWithContentsOfFile:kDirectPrefsPath];
    }
    if (!prefs || prefs.count == 0) {
        NSUserDefaults *suite = [[NSUserDefaults alloc] initWithSuiteName:@"com.xres.stretch"];
        NSDictionary *dict = [suite dictionaryRepresentation];
        if (dict[@"enabled"] != nil || dict[@"presetMode"] != nil) {
            prefs = dict;
        }
    }
    return prefs;
}

static void loadPreferences(void) {
    NSDictionary *prefs = readMergedPreferences();
    if (!prefs) {
        gEnabled = NO;
        gPresetMode = XResPreset43;
        gStretchEnabled = YES;
        gAppScope = XResScopeEverywhere;
        gCustomWidthPx = 1500.0;
        gCustomHeightPx = 1125.0;
        gSelectedApps = [NSSet set];
        return;
    }

    gEnabled = prefs[@"enabled"] ? [prefs[@"enabled"] boolValue] : NO;
    gPresetMode = prefs[@"presetMode"] ? [prefs[@"presetMode"] integerValue] : XResPreset43;
    gStretchEnabled = prefs[@"stretchEnabled"] ? [prefs[@"stretchEnabled"] boolValue] : YES;
    gAppScope = prefs[@"appScope"] ? [prefs[@"appScope"] integerValue] : XResScopeEverywhere;

    CGFloat w = prefs[@"customWidth"] ? [prefs[@"customWidth"] doubleValue] : 1500.0;
    CGFloat h = prefs[@"customHeight"] ? [prefs[@"customHeight"] doubleValue] : 1125.0;
    if (w < kMinCustomPx) w = kDefaultIPhoneXWidthPx;
    if (w > kMaxCustomPx) w = kMaxCustomPx;
    if (h < kMinCustomPx) h = kDefaultIPhoneXHeightPx;
    if (h > kMaxCustomPx) h = kMaxCustomPx;
    gCustomWidthPx = w;
    gCustomHeightPx = h;

    NSArray *apps = prefs[@"selectedApps"];
    if ([apps isKindOfClass:[NSArray class]]) {
        gSelectedApps = [NSSet setWithArray:apps];
    } else {
        gSelectedApps = [NSSet set];
    }
}

static BOOL isTweakActiveForCurrentApp(void) {
    if (!gEnabled || gPresetMode == XResPresetDefault) {
        return NO;
    }

    NSString *bundleID = [NSBundle mainBundle].bundleIdentifier;
    if (isSystemProtectedBundle(bundleID)) {
        return NO;
    }

    if ([bundleID isEqualToString:@"com.apple.springboard"]) {
        return (gAppScope == XResScopeEverywhere);
    }

    if (gAppScope == XResScopeAllApps || gAppScope == XResScopeEverywhere) {
        return YES;
    }
    return [gSelectedApps containsObject:bundleID];
}

static BOOL shouldTransformWindow(UIWindow *window) {
    if (!window) return NO;
    if (window.windowLevel != UIWindowLevelNormal) return NO;
    NSString *clsName = NSStringFromClass([window class]);
    if ([clsName containsString:@"RootScene"] ||
        [clsName containsString:@"TextEffects"] ||
        [clsName containsString:@"Keyboard"] ||
        [clsName containsString:@"StatusBar"]) {
        return NO;
    }
    return YES;
}

static CGSize targetLogicalSizeForRealSize(CGSize realSize, CGFloat nativeScale) {
    if (nativeScale <= 0) nativeScale = 3.0;
    if (realSize.width <= 0 || realSize.height <= 0) {
        return realSize;
    }

    BOOL isLandscape = realSize.width > realSize.height;
    CGFloat shortSide = MIN(realSize.width, realSize.height);

    switch (gPresetMode) {
        case XResPreset43: {
            // Keep native short side (375pt = 1125px) so Dock & UI never overflow width in portrait,
            // and in landscape render crisp 1500x1125px stretched 162% horizontally.
            CGFloat longSide43 = round(shortSide * (4.0 / 3.0));
            return isLandscape ? CGSizeMake(longSide43, shortSide) : CGSizeMake(shortSide, longSide43);
        }
        case XResPreset169: {
            CGFloat longSide169 = round(shortSide * (16.0 / 9.0));
            return isLandscape ? CGSizeMake(longSide169, shortSide) : CGSizeMake(shortSide, longSide169);
        }
        case XResPresetCustom: {
            CGFloat cw = gCustomWidthPx / nativeScale;
            CGFloat ch = gCustomHeightPx / nativeScale;
            CGFloat minDim = MIN(cw, ch);
            CGFloat maxDim = MAX(cw, ch);
            return isLandscape ? CGSizeMake(maxDim, minDim) : CGSizeMake(minDim, maxDim);
        }
        case XResPresetDefault:
        default:
            return realSize;
    }
}

static void applyStretchToWindow(UIWindow *window) {
    if (gIsAdjustingWindow || !isTweakActiveForCurrentApp() || !shouldTransformWindow(window)) {
        return;
    }

    UIScreen *screen = window.screen ?: [UIScreen mainScreen];
    CGSize realSize = screen.bounds.size;
    if (realSize.width <= 0 || realSize.height <= 0) {
        return;
    }

    CGFloat scale = screen.nativeScale > 0 ? screen.nativeScale : 3.0;
    CGSize targetSize = targetLogicalSizeForRealSize(realSize, scale);
    if (targetSize.width <= 0 || targetSize.height <= 0) {
        return;
    }

    CGFloat scaleX = 1.0;
    CGFloat scaleY = 1.0;
    if (gStretchEnabled) {
        scaleX = realSize.width / targetSize.width;
        scaleY = realSize.height / targetSize.height;
    } else {
        CGFloat fitScale = MIN(realSize.width / targetSize.width, realSize.height / targetSize.height);
        scaleX = fitScale;
        scaleY = fitScale;
    }

    gIsAdjustingWindow = YES;
    window.transform = CGAffineTransformIdentity;
    window.bounds = CGRectMake(0, 0, targetSize.width, targetSize.height);
    window.center = CGPointMake(realSize.width / 2.0, realSize.height / 2.0);
    window.contentScaleFactor = scale;
    for (UIView *subview in window.subviews) {
        subview.frame = window.bounds;
        subview.clipsToBounds = YES;
    }
    if (window.rootViewController && window.rootViewController.view) {
        window.rootViewController.view.frame = window.bounds;
        [window.rootViewController.view layoutIfNeeded];
    }
    window.layer.magnificationFilter = kCAFilterTrilinear;
    window.layer.minificationFilter = kCAFilterTrilinear;
    window.transform = CGAffineTransformMakeScale(scaleX, scaleY);
    window.clipsToBounds = YES;
    window.layer.masksToBounds = YES;
    gIsAdjustingWindow = NO;
}

static void reloadPrefsCallback(CFNotificationCenterRef center, void *observer, CFStringRef name, const void *object, CFDictionaryRef userInfo) {
    loadPreferences();
    dispatch_async(dispatch_get_main_queue(), ^{
        for (UIWindowScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]]) {
                for (UIWindow *win in scene.windows) {
                    if (isTweakActiveForCurrentApp()) {
                        applyStretchToWindow(win);
                    } else if (shouldTransformWindow(win)) {
                        CGSize realSize = (win.screen ?: [UIScreen mainScreen]).bounds.size;
                        gIsAdjustingWindow = YES;
                        win.transform = CGAffineTransformIdentity;
                        win.frame = CGRectMake(0, 0, realSize.width, realSize.height);
                        if (win.rootViewController && win.rootViewController.view) {
                            win.rootViewController.view.frame = win.bounds;
                        }
                        gIsAdjustingWindow = NO;
                    }
                }
            }
        }
    });
}

%hook UIWindow

- (void)setFrame:(CGRect)frame {
    if (!gIsAdjustingWindow && isTweakActiveForCurrentApp() && shouldTransformWindow(self)) {
        gIsAdjustingWindow = YES;
        self.transform = CGAffineTransformIdentity;
        gIsAdjustingWindow = NO;
        %orig;
        applyStretchToWindow(self);
        return;
    }
    %orig;
}

- (void)setBounds:(CGRect)bounds {
    %orig;
    applyStretchToWindow(self);
}

- (void)setCenter:(CGPoint)center {
    %orig;
    applyStretchToWindow(self);
}

- (void)layoutSubviews {
    %orig;
    applyStretchToWindow(self);
}

- (void)makeKeyAndVisible {
    %orig;
    applyStretchToWindow(self);
}

%end

%ctor {
    @autoreleasepool {
        loadPreferences();
        CFNotificationCenterAddObserver(
            CFNotificationCenterGetDarwinNotifyCenter(),
            NULL,
            reloadPrefsCallback,
            kReloadNotification,
            NULL,
            CFNotificationSuspensionBehaviorDeliverImmediately
        );
        [[NSNotificationCenter defaultCenter] addObserverForName:UIWindowDidBecomeVisibleNotification
                                                          object:nil
                                                           queue:[NSOperationQueue mainQueue]
                                                      usingBlock:^(NSNotification *note) {
            if ([note.object isKindOfClass:[UIWindow class]]) {
                applyStretchToWindow((UIWindow *)note.object);
            }
        }];
    }
}
