#import "XResRootListController.h"
#import "XResPreviewCell.h"
#import <rootless.h>

#define kPrefsFile @"/var/mobile/Library/Preferences/com.xres.stretch.plist"
#define kRootlessPrefsFile ROOT_PATH_NS(@"/var/mobile/Library/Preferences/com.xres.stretch.plist")
#define kReloadNotification CFSTR("com.xres.stretch/ReloadPrefs")

@implementation XResRootListController

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:kPrefsFile];
    if (prefs) {
        [self syncPreferencesDict:prefs];
    }
    [self refreshLivePreviewCell];
}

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

- (void)syncPreferencesDict:(NSDictionary *)prefs {
    [prefs writeToFile:kPrefsFile atomically:YES];
    [[NSFileManager defaultManager] setAttributes:@{NSFilePosixPermissions: @(0644)} ofItemAtPath:kPrefsFile error:nil];

    NSString *rootlessDir = [kRootlessPrefsFile stringByDeletingLastPathComponent];
    [[NSFileManager defaultManager] createDirectoryAtPath:rootlessDir withIntermediateDirectories:YES attributes:nil error:nil];
    [prefs writeToFile:kRootlessPrefsFile atomically:YES];
    [[NSFileManager defaultManager] setAttributes:@{NSFilePosixPermissions: @(0644)} ofItemAtPath:kRootlessPrefsFile error:nil];

    NSUserDefaults *suite = [[NSUserDefaults alloc] initWithSuiteName:@"com.xres.stretch"];
    for (NSString *k in prefs) {
        [suite setObject:prefs[k] forKey:k];
    }
    [suite synchronize];

    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(), kReloadNotification, NULL, NULL, YES);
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

    [self syncPreferencesDict:prefs];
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

    [self syncPreferencesDict:prefs];
    [self reloadSpecifiers];
    [self refreshLivePreviewCell];
}

@end
