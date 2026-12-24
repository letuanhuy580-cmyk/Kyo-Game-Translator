#import "KGTDisplaySettingsViewController.h"
#import <math.h>
#import <QuartzCore/QuartzCore.h>

@interface KGTPreviewAlignedLabel : UILabel
@property (nonatomic) UIControlContentVerticalAlignment verticalAlignment;
@end

@implementation KGTPreviewAlignedLabel

- (CGRect)textRectForBounds:(CGRect)bounds limitedToNumberOfLines:(NSInteger)numberOfLines {
    CGRect textRect = [super textRectForBounds:bounds limitedToNumberOfLines:numberOfLines];
    if (self.verticalAlignment == UIControlContentVerticalAlignmentTop) {
        textRect.origin.y = CGRectGetMinY(bounds);
    } else if (self.verticalAlignment == UIControlContentVerticalAlignmentBottom) {
        textRect.origin.y = CGRectGetMaxY(bounds) - CGRectGetHeight(textRect);
    } else {
        textRect.origin.y = CGRectGetMinY(bounds) + (CGRectGetHeight(bounds) - CGRectGetHeight(textRect)) / 2.0;
    }
    return textRect;
}

- (void)drawTextInRect:(CGRect)rect {
    [super drawTextInRect:[self textRectForBounds:rect limitedToNumberOfLines:self.numberOfLines]];
}

@end

@interface KGTDisplaySettingsViewController ()
@property (nonatomic, strong) NSLayoutConstraint *sidebarWidthConstraint;
@property (nonatomic, strong) UIView *previewStage;
@property (nonatomic, strong) UIView *previewBubble;
@property (nonatomic, strong) CAGradientLayer *previewGradient;
@property (nonatomic, strong) KGTPreviewAlignedLabel *previewTextLabel;
@property (nonatomic, strong) UILabel *previewHintLabel;
@property (nonatomic, strong) UISwitch *showLatestSwitch;
@property (nonatomic, strong) UIButton *applyButton;
@property (nonatomic, strong) NSArray<UIButton *> *placementButtons;
@property (nonatomic, strong) NSArray<UIButton *> *verticalButtons;
@property (nonatomic, strong) NSArray<UIButton *> *horizontalButtons;
@property (nonatomic) NSInteger selectedPlacement;
@property (nonatomic) CGRect selectedNormalizedRect;
@property (nonatomic) CGPoint dragStartPoint;
@property (nonatomic) CGRect dragStartFrame;
@end

@implementation KGTDisplaySettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Cài đặt hiển thị";
    self.view.backgroundColor = [UIColor colorWithRed:0.035 green:0.055 blue:0.105 alpha:1.0];
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc]
        initWithTitle:@"Đóng" style:UIBarButtonItemStylePlain
        target:self action:@selector(closeSettings)];

    if (CGRectIsEmpty(self.currentTranslationNormalizedRect)) {
        self.currentTranslationNormalizedRect = CGRectMake(0.27, 0.37, 0.46, 0.26);
    }
    self.selectedNormalizedRect = [self clampedNormalizedRect:self.currentTranslationNormalizedRect];
    self.selectedPlacement = [self presetIndexForRect:self.selectedNormalizedRect];

    if (self.currentTextAlignment != NSTextAlignmentLeft &&
        self.currentTextAlignment != NSTextAlignmentRight) {
        self.currentTextAlignment = NSTextAlignmentCenter;
    }
    if (self.currentVerticalAlignment != UIControlContentVerticalAlignmentTop &&
        self.currentVerticalAlignment != UIControlContentVerticalAlignmentBottom) {
        self.currentVerticalAlignment = UIControlContentVerticalAlignmentCenter;
    }

    UIView *sidebar = [self buildSidebar];
    UIScrollView *mainScroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    mainScroll.translatesAutoresizingMaskIntoConstraints = NO;
    mainScroll.alwaysBounceVertical = YES;
    mainScroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;

    UIStackView *mainContent = [[UIStackView alloc] initWithFrame:CGRectZero];
    mainContent.translatesAutoresizingMaskIntoConstraints = NO;
    mainContent.axis = UILayoutConstraintAxisVertical;
    mainContent.spacing = 13.0;
    mainContent.layoutMargins = UIEdgeInsetsMake(14.0, 15.0, 20.0, 15.0);
    mainContent.layoutMarginsRelativeArrangement = YES;
    [mainScroll addSubview:mainContent];

    UIStackView *columns = [[UIStackView alloc] initWithArrangedSubviews:@[sidebar, mainScroll]];
    columns.translatesAutoresizingMaskIntoConstraints = NO;
    columns.axis = UILayoutConstraintAxisHorizontal;
    columns.alignment = UIStackViewAlignmentFill;
    columns.spacing = 0.0;
    [self.view addSubview:columns];

    self.sidebarWidthConstraint = [sidebar.widthAnchor constraintEqualToConstant:174.0];
    [NSLayoutConstraint activateConstraints:@[
        [columns.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor],
        [columns.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor],
        [columns.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [columns.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor],
        self.sidebarWidthConstraint,
        [mainContent.leadingAnchor constraintEqualToAnchor:mainScroll.contentLayoutGuide.leadingAnchor],
        [mainContent.trailingAnchor constraintEqualToAnchor:mainScroll.contentLayoutGuide.trailingAnchor],
        [mainContent.topAnchor constraintEqualToAnchor:mainScroll.contentLayoutGuide.topAnchor],
        [mainContent.bottomAnchor constraintEqualToAnchor:mainScroll.contentLayoutGuide.bottomAnchor],
        [mainContent.widthAnchor constraintEqualToAnchor:mainScroll.frameLayoutGuide.widthAnchor]
    ]];

    UILabel *heading = [self label:@"✦  Xem trước vị trí bản dịch"
                               size:21.0
                              color:UIColor.whiteColor
                              weight:UIFontWeightBold];
    [mainContent addArrangedSubview:heading];

    [mainContent addArrangedSubview:[self buildPreviewCard]];
    [mainContent addArrangedSubview:[self buildPlacementCard]];
    [mainContent addArrangedSubview:[self buildAlignmentCard]];

    UIView *bottomRow = [[UIView alloc] initWithFrame:CGRectZero];
    bottomRow.translatesAutoresizingMaskIntoConstraints = NO;

    UILabel *toggleTitle = [self label:@"Hiện bản dịch gần nhất"
                                   size:13.0
                                  color:UIColor.whiteColor
                                  weight:UIFontWeightSemibold];
    toggleTitle.translatesAutoresizingMaskIntoConstraints = NO;
    self.showLatestSwitch = [[UISwitch alloc] initWithFrame:CGRectZero];
    self.showLatestSwitch.translatesAutoresizingMaskIntoConstraints = NO;
    self.showLatestSwitch.on = self.showsLatestTranslation;
    [self.showLatestSwitch addTarget:self action:@selector(showLatestChanged:)
                    forControlEvents:UIControlEventValueChanged];

    self.applyButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.applyButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.applyButton.backgroundColor = [UIColor colorWithRed:0.35 green:0.29 blue:0.98 alpha:1.0];
    self.applyButton.layer.cornerRadius = 15.0;
    [self.applyButton setTitle:@"✓  Áp dụng" forState:UIControlStateNormal];
    [self.applyButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    self.applyButton.titleLabel.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightBold];
    [self.applyButton addTarget:self action:@selector(applySettings) forControlEvents:UIControlEventTouchUpInside];

    [bottomRow addSubview:toggleTitle];
    [bottomRow addSubview:self.showLatestSwitch];
    [bottomRow addSubview:self.applyButton];
    [NSLayoutConstraint activateConstraints:@[
        [bottomRow.heightAnchor constraintGreaterThanOrEqualToConstant:50.0],
        [toggleTitle.leadingAnchor constraintEqualToAnchor:bottomRow.leadingAnchor],
        [toggleTitle.centerYAnchor constraintEqualToAnchor:bottomRow.centerYAnchor],
        [self.showLatestSwitch.leadingAnchor constraintEqualToAnchor:toggleTitle.trailingAnchor constant:10.0],
        [self.showLatestSwitch.centerYAnchor constraintEqualToAnchor:bottomRow.centerYAnchor],
        [self.applyButton.trailingAnchor constraintEqualToAnchor:bottomRow.trailingAnchor],
        [self.applyButton.centerYAnchor constraintEqualToAnchor:bottomRow.centerYAnchor],
        [self.applyButton.leadingAnchor constraintGreaterThanOrEqualToAnchor:self.showLatestSwitch.trailingAnchor constant:12.0],
        [self.applyButton.widthAnchor constraintGreaterThanOrEqualToConstant:128.0],
        [self.applyButton.heightAnchor constraintEqualToConstant:48.0]
    ]];
    [mainContent addArrangedSubview:bottomRow];

    UILabel *footnote = [self label:@"Kéo khung xem trước để đặt vị trí tùy ý. Thay đổi chỉ được áp dụng khi nhấn Áp dụng."
                               size:11.0
                              color:[UIColor colorWithWhite:1.0 alpha:0.56]
                              weight:UIFontWeightRegular];
    footnote.numberOfLines = 0;
    [mainContent addArrangedSubview:footnote];

    [self updatePlacementSelection];
    [self updateAlignmentSelection];
    [self updatePreviewBubble];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    CGFloat width = CGRectGetWidth(self.view.bounds);
    self.sidebarWidthConstraint.constant = width < 560.0 ? 112.0 : 174.0;
    [self updatePreviewBubble];
}

#pragma mark - Sidebar

- (UIView *)buildSidebar {
    UIView *sidebar = [[UIView alloc] initWithFrame:CGRectZero];
    sidebar.translatesAutoresizingMaskIntoConstraints = NO;
    sidebar.backgroundColor = [UIColor colorWithRed:0.035 green:0.055 blue:0.12 alpha:0.98];
    sidebar.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.08].CGColor;
    sidebar.layer.borderWidth = 1.0;

    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectZero];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 9.0;
    stack.layoutMargins = UIEdgeInsetsMake(15.0, 10.0, 14.0, 10.0);
    stack.layoutMarginsRelativeArrangement = YES;
    [sidebar addSubview:stack];

    UILabel *mark = [self label:@"✦ KYO"
                           size:20.0
                          color:[UIColor colorWithRed:0.76 green:0.79 blue:1.0 alpha:1.0]
                          weight:UIFontWeightHeavy];
    mark.textAlignment = NSTextAlignmentCenter;
    [stack addArrangedSubview:mark];

    UILabel *brand = [self label:@"Kyo Game\nTranslator"
                            size:14.0
                           color:UIColor.whiteColor
                           weight:UIFontWeightBold];
    brand.textAlignment = NSTextAlignmentCenter;
    brand.numberOfLines = 2;
    [stack addArrangedSubview:brand];

    UIView *separator = [[UIView alloc] initWithFrame:CGRectZero];
    separator.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    [separator.heightAnchor constraintEqualToConstant:1.0].active = YES;
    [stack addArrangedSubview:separator];

    [stack addArrangedSubview:[self navigationButton:@"⚙  Cài đặt hiển thị" selected:YES action:nil]];
    [stack addArrangedSubview:[self navigationButton:@"ϟ  Chế độ dịch" selected:NO action:@selector(openMode)]];
    [stack addArrangedSubview:[self navigationButton:@"◎  Ngôn ngữ" selected:NO action:@selector(showLanguageInfo)]];
    [stack addArrangedSubview:[self navigationButton:@"✣  API Connection" selected:NO action:@selector(openAPI)]];
    [stack addArrangedSubview:[self navigationButton:@"☷  Giao diện" selected:NO action:@selector(showAppearanceInfo)]];
    [stack addArrangedSubview:[self navigationButton:@"ⓘ  Thông tin" selected:NO action:@selector(showAboutInfo)]];

    UIView *spacer = [[UIView alloc] initWithFrame:CGRectZero];
    [stack addArrangedSubview:spacer];

    UILabel *tip = [self label:@"Dịch game\ndễ dàng với Kyo! ♡"
                           size:11.0
                          color:[UIColor colorWithWhite:1.0 alpha:0.70]
                          weight:UIFontWeightMedium];
    tip.numberOfLines = 0;
    tip.textAlignment = NSTextAlignmentCenter;
    tip.backgroundColor = [UIColor colorWithRed:0.24 green:0.24 blue:0.58 alpha:0.32];
    tip.layer.cornerRadius = 11.0;
    tip.clipsToBounds = YES;
    [stack addArrangedSubview:tip];

    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:sidebar.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:sidebar.trailingAnchor],
        [stack.topAnchor constraintEqualToAnchor:sidebar.topAnchor],
        [stack.bottomAnchor constraintEqualToAnchor:sidebar.bottomAnchor]
    ]];
    return sidebar;
}

- (UIButton *)navigationButton:(NSString *)title selected:(BOOL)selected action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    button.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    button.titleLabel.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightSemibold];
    button.titleLabel.numberOfLines = 2;
    button.titleLabel.lineBreakMode = NSLineBreakByWordWrapping;
    button.layer.cornerRadius = 10.0;
    button.backgroundColor = selected
        ? [UIColor colorWithRed:0.30 green:0.34 blue:0.95 alpha:0.95]
        : [UIColor colorWithWhite:1.0 alpha:0.035];
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:selected ? UIColor.whiteColor : [UIColor colorWithWhite:1.0 alpha:0.72]
                  forState:UIControlStateNormal];
    [button.heightAnchor constraintGreaterThanOrEqualToConstant:42.0].active = YES;
    if (action) [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

#pragma mark - Preview

- (UIView *)buildPreviewCard {
    UIView *card = [self card];
    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectZero];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 7.0;
    [card addSubview:stack];

    UIStackView *header = [[UIStackView alloc] initWithFrame:CGRectZero];
    header.axis = UILayoutConstraintAxisHorizontal;
    header.alignment = UIStackViewAlignmentCenter;
    header.distribution = UIStackViewDistributionFill;
    UILabel *headerLabel = [self label:@"🎮  MÀN HÌNH GAME MẪU"
                                  size:11.0
                                 color:[UIColor colorWithRed:0.72 green:0.82 blue:1.0 alpha:1.0]
                                 weight:UIFontWeightBold];
    UILabel *previewBadge = [self label:@"● PREVIEW"
                                   size:10.0
                                  color:[UIColor colorWithRed:0.56 green:1.0 blue:0.72 alpha:1.0]
                                  weight:UIFontWeightBold];
    previewBadge.textAlignment = NSTextAlignmentRight;
    [header addArrangedSubview:headerLabel];
    [header addArrangedSubview:previewBadge];
    [stack addArrangedSubview:header];

    self.previewStage = [[UIView alloc] initWithFrame:CGRectZero];
    self.previewStage.translatesAutoresizingMaskIntoConstraints = NO;
    self.previewStage.clipsToBounds = YES;
    self.previewStage.layer.cornerRadius = 12.0;
    self.previewStage.layer.borderWidth = 1.0;
    self.previewStage.layer.borderColor = [UIColor colorWithRed:0.36 green:0.48 blue:0.85 alpha:0.85].CGColor;
    self.previewStage.backgroundColor = [UIColor colorWithRed:0.18 green:0.37 blue:0.60 alpha:1.0];

    CAGradientLayer *gradient = [CAGradientLayer layer];
    gradient.frame = CGRectMake(0, 0, 900, 180);
    gradient.colors = @[
        (id)[UIColor colorWithRed:0.23 green:0.49 blue:0.76 alpha:1.0].CGColor,
        (id)[UIColor colorWithRed:0.31 green:0.38 blue:0.68 alpha:1.0].CGColor,
        (id)[UIColor colorWithRed:0.15 green:0.24 blue:0.43 alpha:1.0].CGColor
    ];
    gradient.startPoint = CGPointMake(0.0, 0.0);
    gradient.endPoint = CGPointMake(1.0, 1.0);
    self.previewGradient = gradient;
    [self.previewStage.layer insertSublayer:gradient atIndex:0];
    [stack addArrangedSubview:self.previewStage];
    [self.previewStage.heightAnchor constraintEqualToConstant:166.0].active = YES;

    UILabel *sceneTitle = [self label:@"GAME SCENE"
                                  size:10.0
                                 color:[UIColor colorWithWhite:1.0 alpha:0.62]
                                 weight:UIFontWeightHeavy];
    sceneTitle.translatesAutoresizingMaskIntoConstraints = NO;
    [self.previewStage addSubview:sceneTitle];
    [NSLayoutConstraint activateConstraints:@[
        [sceneTitle.leadingAnchor constraintEqualToAnchor:self.previewStage.leadingAnchor constant:10.0],
        [sceneTitle.topAnchor constraintEqualToAnchor:self.previewStage.topAnchor constant:8.0]
    ]];

    self.previewBubble = [[UIView alloc] initWithFrame:CGRectZero];
    self.previewBubble.backgroundColor = [UIColor colorWithRed:0.035 green:0.065 blue:0.15 alpha:0.94];
    self.previewBubble.layer.cornerRadius = 9.0;
    self.previewBubble.layer.borderWidth = 1.5;
    self.previewBubble.layer.borderColor = [UIColor colorWithRed:0.33 green:0.62 blue:1.0 alpha:1.0].CGColor;
    [self.previewStage addSubview:self.previewBubble];

    self.previewTextLabel = [[KGTPreviewAlignedLabel alloc] initWithFrame:CGRectZero];
    self.previewTextLabel.text = @"Bản dịch hiển thị ở đây";
    self.previewTextLabel.textColor = UIColor.whiteColor;
    self.previewTextLabel.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightSemibold];
    self.previewTextLabel.numberOfLines = 2;
    self.previewTextLabel.adjustsFontSizeToFitWidth = YES;
    self.previewTextLabel.minimumScaleFactor = 0.70;
    [self.previewBubble addSubview:self.previewTextLabel];

    UIPanGestureRecognizer *drag = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragPreviewBubble:)];
    drag.minimumNumberOfTouches = 1;
    drag.maximumNumberOfTouches = 1;
    [self.previewBubble addGestureRecognizer:drag];

    self.previewHintLabel = [self label:@"Kéo khung này để đặt vị trí tùy ý"
                                    size:10.0
                                   color:[UIColor colorWithWhite:1.0 alpha:0.76]
                                   weight:UIFontWeightMedium];
    self.previewHintLabel.translatesAutoresizingMaskIntoConstraints = NO;
    [stack addArrangedSubview:self.previewHintLabel];

    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:12.0],
        [stack.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-12.0],
        [stack.topAnchor constraintEqualToAnchor:card.topAnchor constant:11.0],
        [stack.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-10.0]
    ]];
    return card;
}

- (void)dragPreviewBubble:(UIPanGestureRecognizer *)gesture {
    if (gesture.state == UIGestureRecognizerStateBegan) {
        self.dragStartFrame = self.previewBubble.frame;
        self.dragStartPoint = [gesture locationInView:self.previewStage];
        self.selectedPlacement = 3;
        [self updatePlacementSelection];
        return;
    }
    if (gesture.state != UIGestureRecognizerStateChanged) return;

    CGPoint point = [gesture locationInView:self.previewStage];
    CGRect frame = self.dragStartFrame;
    frame.origin.x += point.x - self.dragStartPoint.x;
    frame.origin.y += point.y - self.dragStartPoint.y;
    frame.origin.x = MIN(MAX(0.0, frame.origin.x), MAX(0.0, self.previewStage.bounds.size.width - frame.size.width));
    frame.origin.y = MIN(MAX(0.0, frame.origin.y), MAX(0.0, self.previewStage.bounds.size.height - frame.size.height));
    self.previewBubble.frame = frame;
    self.selectedNormalizedRect = CGRectMake(
        frame.origin.x / MAX(1.0, self.previewStage.bounds.size.width),
        frame.origin.y / MAX(1.0, self.previewStage.bounds.size.height),
        frame.size.width / MAX(1.0, self.previewStage.bounds.size.width),
        frame.size.height / MAX(1.0, self.previewStage.bounds.size.height)
    );
}

- (void)updatePreviewBubble {
    if (!self.previewStage || CGRectIsEmpty(self.previewStage.bounds)) return;
    self.previewGradient.frame = self.previewStage.bounds;
    CGRect bounds = self.previewStage.bounds;
    CGRect rect = self.selectedNormalizedRect;
    CGFloat width = MIN(bounds.size.width, MAX(88.0, rect.size.width * bounds.size.width));
    CGFloat height = MIN(bounds.size.height, MAX(42.0, rect.size.height * bounds.size.height));
    CGFloat x = MIN(MAX(0.0, rect.origin.x * bounds.size.width), MAX(0.0, bounds.size.width - width));
    CGFloat y = MIN(MAX(0.0, rect.origin.y * bounds.size.height), MAX(0.0, bounds.size.height - height));
    self.previewBubble.frame = CGRectMake(x, y, width, height);
    self.previewTextLabel.frame = CGRectInset(self.previewBubble.bounds, 8.0, 4.0);
    self.previewTextLabel.textAlignment = self.currentTextAlignment;
    self.previewTextLabel.verticalAlignment = self.currentVerticalAlignment;
    self.previewBubble.hidden = !self.showsLatestTranslation;
}

#pragma mark - Placement controls

- (UIView *)buildPlacementCard {
    UIView *card = [self card];
    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectZero];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 9.0;
    [card addSubview:stack];

    UILabel *title = [self label:@"⌖  Vị trí khung dịch"
                             size:14.0
                            color:UIColor.whiteColor
                            weight:UIFontWeightBold];
    [stack addArrangedSubview:title];

    UIScrollView *horizontalScroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    horizontalScroll.translatesAutoresizingMaskIntoConstraints = NO;
    horizontalScroll.showsHorizontalScrollIndicator = NO;
    UIStackView *buttons = [[UIStackView alloc] initWithFrame:CGRectZero];
    buttons.translatesAutoresizingMaskIntoConstraints = NO;
    buttons.axis = UILayoutConstraintAxisHorizontal;
    buttons.spacing = 8.0;
    buttons.distribution = UIStackViewDistributionFillEqually;
    [horizontalScroll addSubview:buttons];

    NSArray<NSString *> *titles = @[@"↖\nGóc trên trái", @"↘\nGóc dưới phải", @"◎\nChính giữa", @"⤢\nTùy chỉnh\n(kéo thả)"];
    NSMutableArray<UIButton *> *made = [NSMutableArray array];
    for (NSUInteger i = 0; i < titles.count; i++) {
        UIButton *button = [self placementButton:titles[i] index:(NSInteger)i];
        [made addObject:button];
        [buttons addArrangedSubview:button];
        [button.widthAnchor constraintEqualToConstant:112.0].active = YES;
    }
    self.placementButtons = made;

    [NSLayoutConstraint activateConstraints:@[
        [buttons.leadingAnchor constraintEqualToAnchor:horizontalScroll.contentLayoutGuide.leadingAnchor],
        [buttons.trailingAnchor constraintEqualToAnchor:horizontalScroll.contentLayoutGuide.trailingAnchor],
        [buttons.topAnchor constraintEqualToAnchor:horizontalScroll.contentLayoutGuide.topAnchor],
        [buttons.bottomAnchor constraintEqualToAnchor:horizontalScroll.contentLayoutGuide.bottomAnchor],
        [buttons.heightAnchor constraintEqualToAnchor:horizontalScroll.frameLayoutGuide.heightAnchor],
        [horizontalScroll.heightAnchor constraintEqualToConstant:91.0]
    ]];
    [stack addArrangedSubview:horizontalScroll];

    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:12.0],
        [stack.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-12.0],
        [stack.topAnchor constraintEqualToAnchor:card.topAnchor constant:12.0],
        [stack.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-12.0]
    ]];
    return card;
}

- (UIButton *)placementButton:(NSString *)title index:(NSInteger)index {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    button.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.055];
    button.layer.cornerRadius = 12.0;
    button.layer.borderWidth = 1.5;
    button.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightSemibold];
    button.titleLabel.numberOfLines = 3;
    button.titleLabel.textAlignment = NSTextAlignmentCenter;
    button.tag = index;
    [button addTarget:self action:@selector(selectPlacement:) forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)selectPlacement:(UIButton *)sender {
    NSInteger index = sender.tag;
    self.selectedPlacement = index;
    if (index == 0) {
        self.selectedNormalizedRect = CGRectMake(0.04, 0.07, 0.43, 0.26);
    } else if (index == 1) {
        self.selectedNormalizedRect = CGRectMake(0.53, 0.67, 0.43, 0.26);
    } else if (index == 2) {
        self.selectedNormalizedRect = CGRectMake(0.285, 0.37, 0.43, 0.26);
    } else {
        self.selectedNormalizedRect = [self clampedNormalizedRect:self.selectedNormalizedRect];
        self.previewHintLabel.text = @"Kéo trực tiếp khung xem trước để đặt vị trí tùy ý";
    }
    [self updatePlacementSelection];
    [self updatePreviewBubble];
}

- (void)updatePlacementSelection {
    [self.placementButtons enumerateObjectsUsingBlock:^(UIButton *button, NSUInteger idx, BOOL *stop) {
        (void)stop;
        BOOL selected = (NSInteger)idx == self.selectedPlacement;
        button.backgroundColor = selected
            ? [UIColor colorWithRed:0.18 green:0.37 blue:0.92 alpha:0.35]
            : [UIColor colorWithWhite:1.0 alpha:0.055];
        button.layer.borderColor = selected
            ? [UIColor colorWithRed:0.32 green:0.63 blue:1.0 alpha:1.0].CGColor
            : [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;
        button.layer.shadowColor = selected ? [UIColor colorWithRed:0.24 green:0.48 blue:1.0 alpha:1.0].CGColor : UIColor.clearColor.CGColor;
        button.layer.shadowOpacity = selected ? 0.55 : 0.0;
        button.layer.shadowRadius = selected ? 7.0 : 0.0;
        button.layer.shadowOffset = CGSizeZero;
    }];
}

#pragma mark - Text alignment

- (UIView *)buildAlignmentCard {
    UIView *card = [self card];
    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectZero];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 9.0;
    [card addSubview:stack];

    UILabel *title = [self label:@"☷  Căn chữ trong khung"
                             size:14.0
                            color:UIColor.whiteColor
                            weight:UIFontWeightBold];
    [stack addArrangedSubview:title];

    UILabel *verticalTitle = [self label:@"VỊ TRÍ THEO CHIỀU DỌC"
                                     size:10.0
                                    color:[UIColor colorWithWhite:1.0 alpha:0.63]
                                    weight:UIFontWeightBold];
    [stack addArrangedSubview:verticalTitle];
    NSArray<NSString *> *verticalNames = @[@"↑  Trên", @"↕  Giữa", @"↓  Dưới"];
    NSMutableArray<UIButton *> *verticalMade = [NSMutableArray array];
    UIStackView *verticalRow = [[UIStackView alloc] initWithFrame:CGRectZero];
    verticalRow.axis = UILayoutConstraintAxisHorizontal;
    verticalRow.spacing = 7.0;
    verticalRow.distribution = UIStackViewDistributionFillEqually;
    for (NSUInteger i = 0; i < verticalNames.count; i++) {
        UIButton *button = [self alignmentButton:verticalNames[i] tag:(NSInteger)i];
        [button addTarget:self action:@selector(selectVerticalAlignment:) forControlEvents:UIControlEventTouchUpInside];
        [verticalMade addObject:button];
        [verticalRow addArrangedSubview:button];
    }
    self.verticalButtons = verticalMade;
    [stack addArrangedSubview:verticalRow];

    UILabel *horizontalTitle = [self label:@"CĂN CHỮ NGANG"
                                       size:10.0
                                      color:[UIColor colorWithWhite:1.0 alpha:0.63]
                                      weight:UIFontWeightBold];
    [stack addArrangedSubview:horizontalTitle];
    NSArray<NSString *> *horizontalNames = @[@"☰  Trái", @"☷  Giữa", @"☰  Phải"];
    NSMutableArray<UIButton *> *horizontalMade = [NSMutableArray array];
    UIStackView *horizontalRow = [[UIStackView alloc] initWithFrame:CGRectZero];
    horizontalRow.axis = UILayoutConstraintAxisHorizontal;
    horizontalRow.spacing = 7.0;
    horizontalRow.distribution = UIStackViewDistributionFillEqually;
    for (NSUInteger i = 0; i < horizontalNames.count; i++) {
        UIButton *button = [self alignmentButton:horizontalNames[i] tag:(NSInteger)i];
        [button addTarget:self action:@selector(selectHorizontalAlignment:) forControlEvents:UIControlEventTouchUpInside];
        [horizontalMade addObject:button];
        [horizontalRow addArrangedSubview:button];
    }
    self.horizontalButtons = horizontalMade;
    [stack addArrangedSubview:horizontalRow];

    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:card.leadingAnchor constant:12.0],
        [stack.trailingAnchor constraintEqualToAnchor:card.trailingAnchor constant:-12.0],
        [stack.topAnchor constraintEqualToAnchor:card.topAnchor constant:12.0],
        [stack.bottomAnchor constraintEqualToAnchor:card.bottomAnchor constant:-12.0],
        [verticalRow.heightAnchor constraintEqualToConstant:37.0],
        [horizontalRow.heightAnchor constraintEqualToConstant:37.0]
    ]];
    return card;
}

- (UIButton *)alignmentButton:(NSString *)title tag:(NSInteger)tag {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    button.tag = tag;
    button.layer.cornerRadius = 9.0;
    button.layer.borderWidth = 1.0;
    button.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;
    button.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.045];
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:11.0 weight:UIFontWeightSemibold];
    return button;
}

- (void)selectVerticalAlignment:(UIButton *)sender {
    self.currentVerticalAlignment = sender.tag == 0
        ? UIControlContentVerticalAlignmentTop
        : (sender.tag == 2 ? UIControlContentVerticalAlignmentBottom : UIControlContentVerticalAlignmentCenter);
    [self updateAlignmentSelection];
    [self updatePreviewBubble];
}

- (void)selectHorizontalAlignment:(UIButton *)sender {
    self.currentTextAlignment = sender.tag == 0
        ? NSTextAlignmentLeft : (sender.tag == 2 ? NSTextAlignmentRight : NSTextAlignmentCenter);
    [self updateAlignmentSelection];
    [self updatePreviewBubble];
}

- (void)updateAlignmentSelection {
    NSInteger vertical = self.currentVerticalAlignment == UIControlContentVerticalAlignmentTop
        ? 0 : (self.currentVerticalAlignment == UIControlContentVerticalAlignmentBottom ? 2 : 1);
    NSInteger horizontal = self.currentTextAlignment == NSTextAlignmentLeft
        ? 0 : (self.currentTextAlignment == NSTextAlignmentRight ? 2 : 1);

    [self.verticalButtons enumerateObjectsUsingBlock:^(UIButton *button, NSUInteger idx, BOOL *stop) {
        (void)stop;
        [self styleAlignmentButton:button selected:(NSInteger)idx == vertical];
    }];
    [self.horizontalButtons enumerateObjectsUsingBlock:^(UIButton *button, NSUInteger idx, BOOL *stop) {
        (void)stop;
        [self styleAlignmentButton:button selected:(NSInteger)idx == horizontal];
    }];
}

- (void)styleAlignmentButton:(UIButton *)button selected:(BOOL)selected {
    button.backgroundColor = selected
        ? [UIColor colorWithRed:0.26 green:0.34 blue:0.94 alpha:0.95]
        : [UIColor colorWithWhite:1.0 alpha:0.045];
    button.layer.borderColor = selected
        ? [UIColor colorWithRed:0.40 green:0.56 blue:1.0 alpha:1.0].CGColor
        : [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;
}

#pragma mark - Actions

- (void)showLatestChanged:(UISwitch *)sender {
    self.showsLatestTranslation = sender.isOn;
    [self updatePreviewBubble];
}

- (void)applySettings {
    CGRect rect = [self clampedNormalizedRect:self.selectedNormalizedRect];
    if (self.applyHandler) {
        self.applyHandler(rect,
                          self.currentTextAlignment,
                          self.currentVerticalAlignment,
                          self.showsLatestTranslation);
    }
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)openAPI {
    if (self.openAPIHandler) self.openAPIHandler();
}

- (void)openMode {
    if (self.chooseModeHandler) self.chooseModeHandler();
}

- (void)showLanguageInfo {
    [self showInfo:@"Ngôn ngữ đầu ra hiện tại là Tiếng Việt. Kyo tiếp tục nhận diện ngôn ngữ nguồn tự động."];
}

- (void)showAppearanceInfo {
    [self showInfo:@"Khung bản dịch dùng nền kính mờ. Có thể kéo và thay đổi kích thước trực tiếp trên màn hình game khi mở khóa khung."];
}

- (void)showAboutInfo {
    [self showInfo:@"Kyo Game Translator — cài đặt hiển thị bản dịch trong game."];
}

- (void)showInfo:(NSString *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Kyo Game Translator"
                                                                    message:message
                                                             preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)closeSettings {
    [self dismissViewControllerAnimated:YES completion:nil];
}

#pragma mark - Helpers

- (UIView *)card {
    UIView *view = [[UIView alloc] initWithFrame:CGRectZero];
    view.translatesAutoresizingMaskIntoConstraints = NO;
    view.backgroundColor = [UIColor colorWithRed:0.075 green:0.10 blue:0.18 alpha:0.94];
    view.layer.cornerRadius = 14.0;
    view.layer.borderWidth = 1.0;
    view.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.11].CGColor;
    return view;
}

- (UILabel *)label:(NSString *)text size:(CGFloat)size color:(UIColor *)color weight:(UIFontWeight)weight {
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.text = text;
    label.font = [UIFont systemFontOfSize:size weight:weight];
    label.textColor = color;
    label.numberOfLines = 0;
    return label;
}

- (CGRect)clampedNormalizedRect:(CGRect)rect {
    if (CGRectIsNull(rect) || CGRectIsInfinite(rect) || CGRectIsEmpty(rect)) {
        return CGRectMake(0.27, 0.37, 0.46, 0.26);
    }
    rect.size.width = MIN(1.0, MAX(0.15, rect.size.width));
    rect.size.height = MIN(1.0, MAX(0.12, rect.size.height));
    rect.origin.x = MIN(MAX(0.0, rect.origin.x), MAX(0.0, 1.0 - rect.size.width));
    rect.origin.y = MIN(MAX(0.0, rect.origin.y), MAX(0.0, 1.0 - rect.size.height));
    return rect;
}

- (NSInteger)presetIndexForRect:(CGRect)rect {
    CGRect topLeft = CGRectMake(0.04, 0.07, 0.43, 0.26);
    CGRect bottomRight = CGRectMake(0.53, 0.67, 0.43, 0.26);
    CGRect center = CGRectMake(0.285, 0.37, 0.43, 0.26);
    NSArray<NSValue *> *presets = @[[NSValue valueWithCGRect:topLeft],
                                    [NSValue valueWithCGRect:bottomRight],
                                    [NSValue valueWithCGRect:center]];
    for (NSUInteger i = 0; i < presets.count; i++) {
        CGRect candidate = presets[i].CGRectValue;
        if (fabs(candidate.origin.x - rect.origin.x) < 0.06 &&
            fabs(candidate.origin.y - rect.origin.y) < 0.06) return (NSInteger)i;
    }
    return 3;
}

@end
