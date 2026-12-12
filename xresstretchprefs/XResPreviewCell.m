#import "XResPreviewCell.h"
#import <UIKit/UIKit.h>

#define kPrefsFile @"/var/mobile/Library/Preferences/com.xres.stretch.plist"

@interface XResPreviewCell ()
@property (nonatomic, strong) UIView *phoneContainerView;
@property (nonatomic, strong) UIView *phoneBodyView;
@property (nonatomic, strong) UIView *screenAreaView;
@property (nonatomic, strong) UIView *notchView;
@property (nonatomic, strong) UIView *renderedCanvasView;
@property (nonatomic, strong) UILabel *canvasBadgeLabel;
@property (nonatomic, strong) UILabel *infoTitleLabel;
@property (nonatomic, strong) UILabel *infoDetailsLabel;
@property (nonatomic, strong) UIButton *orientationButton;
@property (nonatomic, assign) BOOL previewLandscape;
@end

@implementation XResPreviewCell

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier specifier:(PSSpecifier *)specifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier specifier:specifier];
    if (self) {
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        self.backgroundColor = [UIColor clearColor];
        _previewLandscape = YES; // Landscape is the classic 4:3 gaming preview
        [self setupUI];
        [self reloadPreviewFromPrefs];
    }
    return self;
}

- (void)setupUI {
    UIView *card = [[UIView alloc] init];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.backgroundColor = [UIColor secondarySystemGroupedBackgroundColor];
    card.layer.cornerRadius = 16.0;
    card.layer.masksToBounds = YES;
    [self.contentView addSubview:card];

    [NSLayoutConstraint activateConstraints:@[
        [card.topAnchor constraintEqualToAnchor:self.contentView.topAnchor constant:8],
        [card.bottomAnchor constraintEqualToAnchor:self.contentView.bottomAnchor constant:-8],
        [card.leadingAnchor constraintEqualToAnchor:self.contentView.leadingAnchor constant:16],
        [card.trailingAnchor constraintEqualToAnchor:self.contentView.trailingAnchor constant:-16],
    ]];

    UILabel *header = [[UILabel alloc] init];
    header.translatesAutoresizingMaskIntoConstraints = NO;
    header.text = @"ОБРАЗЕЦ ЭКРАНА (iPhone X)";
    header.font = [UIFont systemFontOfSize:11 weight:UIFontWeightBold];
    header.textColor = [UIColor secondaryLabelColor];
    [card addSubview:header];

    self.orientationButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.orientationButton.translatesAutoresizingMaskIntoConstraints = NO;
    [self.orientationButton setTitle:@"↻ Повернуть" forState:UIControlStateNormal];
    self.orientationButton.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [self.orientationButton addTarget:self action:@selector(toggleOrientation) forControlEvents:UIControlEventTouchUpInside];
    [card addSubview:self.orientationButton];

    self.phoneContainerView = [[UIView alloc] init];
    self.phoneContainerView.translatesAutoresizingMaskIntoConstraints = NO;
    [card addSubview:self.phoneContainerView];

    self.phoneBodyView = [[UIView alloc] init];
    self.phoneBodyView.backgroundColor = [UIColor colorWithWhite:0.08 alpha:1.0];
    self.phoneBodyView.layer.cornerRadius = 18.0;
    self.phoneBodyView.layer.borderWidth = 2.0;
    self.phoneBodyView.layer.borderColor = [UIColor colorWithWhite:0.30 alpha:1.0].CGColor;
    [self.phoneContainerView addSubview:self.phoneBodyView];

    self.screenAreaView = [[UIView alloc] init];
    self.screenAreaView.backgroundColor = [UIColor blackColor];
    self.screenAreaView.layer.cornerRadius = 14.0;
    self.screenAreaView.layer.masksToBounds = YES;
    [self.phoneBodyView addSubview:self.screenAreaView];

    self.renderedCanvasView = [[UIView alloc] init];
    self.renderedCanvasView.backgroundColor = [UIColor colorWithRed:0.11 green:0.16 blue:0.26 alpha:1.0];
    self.renderedCanvasView.layer.borderWidth = 1.5;
    self.renderedCanvasView.layer.borderColor = [UIColor systemTealColor].CGColor;
    [self.screenAreaView addSubview:self.renderedCanvasView];

    // Mockup game/UI elements inside renderedCanvasView so stretch distortion is clearly visible
    UIView *circleTarget = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 36, 36)];
    circleTarget.tag = 101;
    circleTarget.layer.cornerRadius = 18.0;
    circleTarget.layer.borderWidth = 2.0;
    circleTarget.layer.borderColor = [UIColor systemYellowColor].CGColor;
    circleTarget.backgroundColor = [UIColor colorWithRed:1.0 green:0.8 blue:0.0 alpha:0.20];
    [self.renderedCanvasView addSubview:circleTarget];

    UIView *crossH = [[UIView alloc] initWithFrame:CGRectMake(8, 17, 20, 2)];
    crossH.backgroundColor = [UIColor systemYellowColor];
    [circleTarget addSubview:crossH];

    UIView *crossV = [[UIView alloc] initWithFrame:CGRectMake(17, 8, 2, 20)];
    crossV.backgroundColor = [UIColor systemYellowColor];
    [circleTarget addSubview:crossV];

    self.canvasBadgeLabel = [[UILabel alloc] init];
    self.canvasBadgeLabel.font = [UIFont monospacedSystemFontOfSize:10 weight:UIFontWeightBold];
    self.canvasBadgeLabel.textColor = [UIColor whiteColor];
    self.canvasBadgeLabel.textAlignment = NSTextAlignmentCenter;
    self.canvasBadgeLabel.numberOfLines = 2;
    [self.renderedCanvasView addSubview:self.canvasBadgeLabel];

    self.notchView = [[UIView alloc] init];
    self.notchView.backgroundColor = [UIColor colorWithWhite:0.08 alpha:1.0];
    self.notchView.layer.cornerRadius = 4.0;
    [self.screenAreaView addSubview:self.notchView];

    self.infoTitleLabel = [[UILabel alloc] init];
    self.infoTitleLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.infoTitleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    self.infoTitleLabel.textColor = [UIColor labelColor];
    self.infoTitleLabel.textAlignment = NSTextAlignmentCenter;
    [card addSubview:self.infoTitleLabel];

    self.infoDetailsLabel = [[UILabel alloc] init];
    self.infoDetailsLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.infoDetailsLabel.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular];
    self.infoDetailsLabel.textColor = [UIColor secondaryLabelColor];
    self.infoDetailsLabel.textAlignment = NSTextAlignmentCenter;
    self.infoDetailsLabel.numberOfLines = 2;
    [card addSubview:self.infoDetailsLabel];

    [NSLayoutConstraint activateConstraints:@[
        [header.topAnchor constraintEqualToAnchor:card.topAnchor constant:12],
        [header.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:14],

        [self.orientationButton.centerYAnchor constraintEqualToAnchor:header.centerYAnchor],
        [self.orientationButton.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-14],

        [self.phoneContainerView.topAnchor constraintEqualToAnchor:header.bottomAnchor constant:10],
        [self.phoneContainerView.centerXAnchor constraintEqualToAnchor:card.centerXAnchor],
        [self.phoneContainerView.heightAnchor constraintEqualToConstant:118],
        [self.phoneContainerView.widthAnchor constraintEqualToConstant:250],

        [self.infoTitleLabel.topAnchor constraintEqualToAnchor:self.phoneContainerView.bottomAnchor constant:10],
        [self.infoTitleLabel.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:12],
        [self.infoTitleLabel.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-12],

        [self.infoDetailsLabel.topAnchor constraintEqualToAnchor:self.infoTitleLabel.bottomAnchor constant:4],
        [self.infoDetailsLabel.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:12],
        [self.infoDetailsLabel.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-12],
        [self.infoDetailsLabel.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-12],
    ]];
}

- (void)toggleOrientation {
    self.previewLandscape = !self.previewLandscape;
    [self reloadPreviewFromPrefs];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    [self reloadPreviewFromPrefs];
}

- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)specifier {
    [super refreshCellContentsWithSpecifier:specifier];
    [self reloadPreviewFromPrefs];
}

- (void)reloadPreviewFromPrefs {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:kPrefsFile] ?: @{};
    BOOL enabled = prefs[@"enabled"] ? [prefs[@"enabled"] boolValue] : NO;
    NSInteger presetMode = prefs[@"presetMode"] ? [prefs[@"presetMode"] integerValue] : 1;
    BOOL stretch = prefs[@"stretchEnabled"] ? [prefs[@"stretchEnabled"] boolValue] : YES;

    CGFloat customW = prefs[@"customWidth"] ? [prefs[@"customWidth"] doubleValue] : 1500.0;
    CGFloat customH = prefs[@"customHeight"] ? [prefs[@"customHeight"] doubleValue] : 1125.0;
    if (customW < 240.0) customW = 1125.0;
    if (customH < 240.0) customH = 2436.0;

    // Native iPhone X: 375 x 812 pt (1125 x 2436 px @3x)
    CGFloat nativeScale = 3.0;
    CGSize realPt = self.previewLandscape ? CGSizeMake(812.0, 375.0) : CGSizeMake(375.0, 812.0);
    CGSize targetPt = realPt;
    NSString *modeName = @"Дефолт (iPhone X)";

    if (enabled) {
        CGFloat shortSide = MIN(realPt.width, realPt.height);
        if (presetMode == 1) {
            if (self.previewLandscape) {
                CGFloat long43 = round(shortSide * (4.0 / 3.0));
                targetPt = CGSizeMake(long43, shortSide);
            } else {
                targetPt = CGSizeMake(round(realPt.width * (3.0 / 4.0)), realPt.height);
            }
            modeName = @"4:3";
        } else if (presetMode == 2) {
            if (self.previewLandscape) {
                CGFloat long169 = round(shortSide * (16.0 / 9.0));
                targetPt = CGSizeMake(long169, shortSide);
            } else {
                targetPt = CGSizeMake(round(realPt.width * (9.0 / 16.0)), realPt.height);
            }
            modeName = @"16:9";
        } else if (presetMode == 3) {
            CGFloat cw = customW / nativeScale;
            CGFloat ch = customH / nativeScale;
            CGFloat minD = MIN(cw, ch);
            CGFloat maxD = MAX(cw, ch);
            targetPt = self.previewLandscape ? CGSizeMake(maxD, minD) : CGSizeMake(minD, maxD);
            modeName = @"Кастом";
        }
    }

    // Position the phone bezel inside phoneContainerView (250x118)
    CGFloat bodyW = self.previewLandscape ? 242.0 : 58.0;
    CGFloat bodyH = self.previewLandscape ? 112.0 : 116.0;
    CGFloat bx = (250.0 - bodyW) / 2.0;
    CGFloat by = (118.0 - bodyH) / 2.0;
    self.phoneBodyView.frame = CGRectMake(bx, by, bodyW, bodyH);
    self.phoneBodyView.layer.cornerRadius = self.previewLandscape ? 18.0 : 12.0;
    self.screenAreaView.frame = CGRectMake(4, 4, bodyW - 8, bodyH - 8);
    self.screenAreaView.layer.cornerRadius = self.previewLandscape ? 14.0 : 9.0;

    if (self.previewLandscape) {
        self.notchView.frame = CGRectMake(0, (self.screenAreaView.bounds.size.height - 40) / 2.0, 7, 40);
    } else {
        self.notchView.frame = CGRectMake((self.screenAreaView.bounds.size.width - 28) / 2.0, 0, 28, 6);
    }

    CGSize boxSize = self.screenAreaView.bounds.size;
    CGFloat scaleX = 1.0;
    CGFloat scaleY = 1.0;

    if (!enabled || presetMode == 0) {
        scaleX = 1.0;
        scaleY = 1.0;
    } else if (stretch) {
        scaleX = realPt.width / targetPt.width;
        scaleY = realPt.height / targetPt.height;
    } else {
        CGFloat fit = MIN(realPt.width / targetPt.width, realPt.height / targetPt.height);
        scaleX = fit;
        scaleY = fit;
    }

    // Map logical ratio into preview box
    CGFloat previewW = boxSize.width * (targetPt.width / realPt.width);
    CGFloat previewH = boxSize.height * (targetPt.height / realPt.height);

    self.renderedCanvasView.transform = CGAffineTransformIdentity;
    self.renderedCanvasView.bounds = CGRectMake(0, 0, previewW, previewH);
    self.renderedCanvasView.center = CGPointMake(boxSize.width / 2.0, boxSize.height / 2.0);
    self.renderedCanvasView.transform = CGAffineTransformMakeScale(scaleX, scaleY);

    UIView *circle = [self.renderedCanvasView viewWithTag:101];
    circle.center = CGPointMake(previewW / 2.0, previewH / 2.0 - 8.0);

    self.canvasBadgeLabel.frame = CGRectMake(4, previewH - 26, previewW - 8, 22);
    self.canvasBadgeLabel.text = [NSString stringWithFormat:@"%.0f×%.0f px", targetPt.width * nativeScale, targetPt.height * nativeScale];

    NSString *statusStr = enabled ? (stretch ? @"Растянуто на весь экран" : @"С полосами (без растяжения)") : @"Твик выключен (оригинал)";
    self.infoTitleLabel.text = [NSString stringWithFormat:@"%@ • %@", modeName, statusStr];
    self.infoDetailsLabel.text = [NSString stringWithFormat:@"%.0f×%.0f px (%.0f×%.0f pt @3x)\nМасштаб X: %.0f%%  Y: %.0f%%",
                                  targetPt.width * nativeScale, targetPt.height * nativeScale,
                                  targetPt.width, targetPt.height,
                                  scaleX * 100.0, scaleY * 100.0];
}

@end
