#import "XResRootListController.h"
#import "XResPreviewCell.h"

#define kPrefsFile @"/var/mobile/Library/Preferences/com.xres.stretch.plist"
#define kReloadNotification CFSTR("com.xres.stretch/ReloadPrefs")

@implementation XResRootListController

- (NSArray *)specifiers {
    if (!_specifiers) {
        _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    }
    return _specifiers;
}

- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:kPrefsFile];
    NSString *key = [specifier propertyForKey:@"key"];
    if (prefs && key && prefs[key] != nil) {
        return prefs[key];
    }
    return [specifier propertyForKey:@"default"];
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    NSString *key = [specifier propertyForKey:@"key"];
    if (!key) return;

    NSMutableDictionary *prefs = [NSMutableDictionary dictionaryWithContentsOfFile:kPrefsFile] ?: [NSMutableDictionary dictionary];
    if (value) {
        prefs[key] = value;
    } else {
        [prefs removeObjectForKey:key];
    }

    [prefs writeToFile:kPrefsFile atomically:YES];
    // Ensure sandboxed apps can read the plist on iOS 16
    [[NSFileManager defaultManager] setAttributes:@{NSFilePosixPermissions: @(0644)} ofItemAtPath:kPrefsFile error:nil];

    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), kReloadNotification, NULL, NULL, YES);
    [self refreshLivePreviewCell];
}

- (void)refreshLivePreviewCell {
    dispatch_async(dispatch_get_main_queue(), ^{
        for (UITableViewCell *cell in self.table.visibleCells) {
            if ([cell isKindOfClass:[XResPreviewCell class]]) {
                [(XResPreviewCell *)cell reloadPreviewFromPrefs];
            }
        }
    });
}

- (void)resetToDefaultIPhoneX:(PSSpecifier *)specifier {
    NSMutableDictionary *prefs = [NSMutableDictionary dictionaryWithContentsOfFile:kPrefsFile] ?: [NSMutableDictionary dictionary];
    prefs[@"enabled"] = @YES;
    prefs[@"presetMode"] = @0; // Default iPhone X
    prefs[@"stretchEnabled"] = @YES;
    prefs[@"customWidth"] = @"1125";
    prefs[@"customHeight"] = @"2436";

    [prefs writeToFile:kPrefsFile atomically:YES];
    [[NSFileManager defaultManager] setAttributes:@{NSFilePosixPermissions: @(0644)} ofItemAtPath:kPrefsFile error:nil];

    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), kReloadNotification, NULL, NULL, YES);
    [self reloadSpecifiers];
    [self refreshLivePreviewCell];
}

@end
