#import <UIKit/UIKit.h>

#if __has_include(<Preferences/PSTableCell.h>)
#import <Preferences/PSTableCell.h>
#import <Preferences/PSSpecifier.h>
#else
@class PSSpecifier;
@interface PSTableCell : UITableViewCell
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier specifier:(PSSpecifier *)specifier;
- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)specifier;
@end
#endif

@interface XResPreviewCell : PSTableCell
- (void)reloadPreviewFromPrefs;
@end
