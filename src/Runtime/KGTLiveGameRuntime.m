#import <UIKit/UIKit.h>
#import <math.h>
#import "../Capture/KGTVisionOCRAdapter.h"
#import "../Capture/KGTRecognizedText.h"
#import "../Core/KGTTranslationService.h"
#import "../Core/KGTTranslationProvider.h"
#import "../UI/KGTAPIManagerViewController.h"
#import "../UI/KGTContextPromptViewController.h"

#pragma mark - Editable region frames

@interface KGTResizeHandleView : UIView
@end
@implementation KGTResizeHandleView
@end

@interface KGTLiveRegionFrameView : UIView
@property (nonatomic, copy) NSString *caption;
@property (nonatomic) BOOL showsEditingChrome;
@property (nonatomic, strong) UIView *topLeftHandle;
@property (nonatomic, strong) UIView *bottomRightHandle;
@end

@implementation KGTLiveRegionFrameView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = UIColor.clearColor;
        self.opaque = NO;
        self.userInteractionEnabled = YES;
        _showsEditingChrome = YES;
        _caption = @"";
        self.clipsToBounds = NO;
        self.accessibilityLabel = @"Editable translation region";
        _topLeftHandle = [self newCornerHandle];
        _bottomRightHandle = [self newCornerHandle];
        [self addSubview:_topLeftHandle];
        [self addSubview:_bottomRightHandle];
    }
    return self;
}

- (UIView *)newCornerHandle {
    UIView *handle = [[KGTResizeHandleView alloc] initWithFrame:CGRectMake(0, 0, 22, 22)];
    handle.backgroundColor = [UIColor colorWithRed:0.10 green:0.48 blue:0.78 alpha:0.98];
    handle.layer.cornerRadius = 11.0;
    handle.layer.borderWidth = 2.0;
    handle.layer.borderColor = UIColor.whiteColor.CGColor;
    handle.accessibilityLabel = @"Resize frame corner";
    handle.isAccessibilityElement = YES;
    return handle;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.topLeftHandle.frame = CGRectMake(1, 1, 22, 22);
    self.bottomRightHandle.frame = CGRectMake(MAX(0, self.bounds.size.width - 23),
                                               MAX(0, self.bounds.size.height - 23), 22, 22);
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    return hit == self ? nil : hit;
}

- (void)setShowsEditingChrome:(BOOL)value {
    _showsEditingChrome = value;
    self.topLeftHandle.hidden = !value;
    self.bottomRightHandle.hidden = !value;
    [self setNeedsDisplay];
}

- (void)setCaption:(NSString *)caption {
    _caption = [caption copy] ?: @"";
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect {
    if (!self.showsEditingChrome) return;

    CGContextRef context = UIGraphicsGetCurrentContext();
    if (!context) return;

    CGRect outline = CGRectInset(self.bounds, 1.5, 1.5);
    CGContextSetStrokeColorWithColor(context, [UIColor colorWithRed:0.25 green:0.76 blue:1.0 alpha:0.98].CGColor);
    CGContextSetLineWidth(context, 2.0);
    CGFloat dash[] = {7.0, 4.0};
    CGContextSetLineDash(context, 0, dash, 2);
    CGContextStrokeRect(context, outline);
    CGContextSetLineDash(context, 0, NULL, 0);

    CGFloat mark = 12.0;
    CGContextSetLineWidth(context, 3.0);
    CGContextSetLineCap(context, kCGLineCapRound);
    CGPoint corners[8] = {
        CGPointMake(2, mark), CGPointMake(2, 2), CGPointMake(mark, 2),
        CGPointMake(self.bounds.size.width - mark, 2), CGPointMake(self.bounds.size.width - 2, 2), CGPointMake(self.bounds.size.width - 2, mark),
        CGPointMake(2, self.bounds.size.height - mark), CGPointMake(2, self.bounds.size.height - 2), 
    };
    CGContextMoveToPoint(context, corners[0].x, corners[0].y);
    CGContextAddLineToPoint(context, corners[1].x, corners[1].y);
    CGContextAddLineToPoint(context, corners[2].x, corners[2].y);
    CGContextMoveToPoint(context, corners[3].x, corners[3].y);
    CGContextAddLineToPoint(context, corners[4].x, corners[4].y);
    CGContextAddLineToPoint(context, corners[5].x, corners[5].y);
    CGContextMoveToPoint(context, corners[6].x, corners[6].y);
    CGContextAddLineToPoint(context, corners[7].x, corners[7].y);
    CGContextStrokePath(context);

    CGContextSetFillColorWithColor(context, [UIColor colorWithRed:0.25 green:0.76 blue:1.0 alpha:0.95].CGColor);
    CGRect pill = CGRectMake(7, 7, MIN(148, MAX(86, self.bounds.size.width - 14)), 20);
    UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:pill cornerRadius:7];
    [path fill];

    NSDictionary *attributes = @{
        NSFontAttributeName: [UIFont systemFontOfSize:9 weight:UIFontWeightBold],
        NSForegroundColorAttributeName: UIColor.whiteColor
    };
    [self.caption drawInRect:CGRectInset(pill, 6, 3) withAttributes:attributes];
}

@end

#pragma mark - Translation glass frame

@interface KGTLiveTranslationFrameView : UIView
@property (nonatomic, strong) UIVisualEffectView *glassView;
@property (nonatomic, strong) UILabel *sourceLabel;
@property (nonatomic, strong) UILabel *translationLabel;
@property (nonatomic, strong) UIView *topLeftHandle;
@property (nonatomic, strong) UIView *bottomRightHandle;
@property (nonatomic) BOOL showsEditingChrome;
- (void)setOCRStatus:(NSString *)status recognizedText:(NSString *)text;
- (void)setTranslation:(NSString *)text;
- (void)setGlassLevel:(NSUInteger)level;
@end

@implementation KGTLiveTranslationFrameView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = UIColor.clearColor;
        self.opaque = NO;
        self.userInteractionEnabled = YES;
        _showsEditingChrome = YES;

        _glassView = [[UIVisualEffectView alloc] initWithEffect:
            [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemChromeMaterialDark]];
        _glassView.frame = self.bounds;
        _glassView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _glassView.layer.cornerRadius = 13;
        _glassView.clipsToBounds = YES;
        [self addSubview:_glassView];

        _sourceLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _sourceLabel.translatesAutoresizingMaskIntoConstraints = NO;
        _sourceLabel.text = @"";
        _sourceLabel.hidden = YES;
        _sourceLabel.userInteractionEnabled = NO;
        _sourceLabel.textColor = [UIColor colorWithWhite:1 alpha:0.78];
        _sourceLabel.font = [UIFont systemFontOfSize:10.5 weight:UIFontWeightMedium];
        _sourceLabel.textAlignment = NSTextAlignmentLeft;
        _sourceLabel.numberOfLines = 2;
        _sourceLabel.lineBreakMode = NSLineBreakByTruncatingTail;

        _translationLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _translationLabel.translatesAutoresizingMaskIntoConstraints = NO;
        _translationLabel.text = @"Bản dịch sẽ xuất hiện tại đây.";
        _translationLabel.textColor = [UIColor colorWithWhite:1 alpha:0.98];
        _translationLabel.font = [UIFont systemFontOfSize:19 weight:UIFontWeightSemibold];
        _translationLabel.textAlignment = NSTextAlignmentCenter;
        _translationLabel.numberOfLines = 0;
        _translationLabel.adjustsFontSizeToFitWidth = YES;
        _translationLabel.minimumScaleFactor = 0.48;
        _translationLabel.lineBreakMode = NSLineBreakByWordWrapping;
        _translationLabel.shadowColor = [UIColor colorWithWhite:0 alpha:0.5];
        _translationLabel.shadowOffset = CGSizeMake(0, 1);
        _translationLabel.userInteractionEnabled = NO;
        _glassView.userInteractionEnabled = NO;

        _topLeftHandle = [[KGTResizeHandleView alloc] initWithFrame:CGRectMake(0, 0, 22, 22)];
        _bottomRightHandle = [[KGTResizeHandleView alloc] initWithFrame:CGRectMake(0, 0, 22, 22)];
        for (UIView *handle in @[_topLeftHandle, _bottomRightHandle]) {
            handle.backgroundColor = [UIColor colorWithRed:0.10 green:0.48 blue:0.78 alpha:0.98];
            handle.layer.cornerRadius = 11.0;
            handle.layer.borderWidth = 2.0;
            handle.layer.borderColor = UIColor.whiteColor.CGColor;
            handle.accessibilityLabel = @"Resize translation frame corner";
            handle.isAccessibilityElement = YES;
        }

        UIStackView *contentStack = [[UIStackView alloc] initWithArrangedSubviews:@[_sourceLabel, _translationLabel]];
        contentStack.translatesAutoresizingMaskIntoConstraints = NO;
        contentStack.axis = UILayoutConstraintAxisVertical;
        contentStack.alignment = UIStackViewAlignmentFill;
        contentStack.distribution = UIStackViewDistributionFill;
        contentStack.spacing = 4.0;
        [_glassView.contentView addSubview:contentStack];
        [NSLayoutConstraint activateConstraints:@[
            [contentStack.leadingAnchor constraintEqualToAnchor:_glassView.contentView.leadingAnchor constant:11],
            [contentStack.trailingAnchor constraintEqualToAnchor:_glassView.contentView.trailingAnchor constant:-11],
            [contentStack.topAnchor constraintEqualToAnchor:_glassView.contentView.topAnchor constant:8],
            [contentStack.bottomAnchor constraintEqualToAnchor:_glassView.contentView.bottomAnchor constant:-8],
            [_sourceLabel.heightAnchor constraintLessThanOrEqualToConstant:30]
        ]];
        _glassView.alpha = 0.86;
        self.layer.cornerRadius = 13;
        self.clipsToBounds = NO;
        [self addSubview:_topLeftHandle];
        [self addSubview:_bottomRightHandle];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.topLeftHandle.frame = CGRectMake(1, 1, 22, 22);
    self.bottomRightHandle.frame = CGRectMake(MAX(0, self.bounds.size.width - 23),
                                               MAX(0, self.bounds.size.height - 23), 22, 22);
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    return hit == self ? nil : hit;
}

- (void)setOCRStatus:(NSString *)status recognizedText:(NSString *)text {
    (void)status;
    (void)text;
    // OCR diagnostics belong in the Menu, never over the game scene.
}

- (void)setTranslation:(NSString *)text {
    self.translationLabel.text = text.length > 0 ? text : @"Chưa có bản dịch.";
}

- (void)setGlassLevel:(NSUInteger)level {
    static const CGFloat alphas[] = {0.62, 0.82, 1.0};
    self.glassView.alpha = alphas[level % 3];
}

- (void)setShowsEditingChrome:(BOOL)value {
    _showsEditingChrome = value;
    self.topLeftHandle.hidden = !value;
    self.bottomRightHandle.hidden = !value;
    [self setNeedsDisplay];
}

- (void)drawRect:(CGRect)rect {
    if (!self.showsEditingChrome) return;
    CGContextRef context = UIGraphicsGetCurrentContext();
    if (!context) return;
    CGContextSetStrokeColorWithColor(context, [UIColor colorWithRed:0.42 green:1.0 blue:0.72 alpha:0.98].CGColor);
    CGContextSetLineWidth(context, 2.0);
    CGContextStrokePath(context);
    CGRect outline = CGRectInset(self.bounds, 1.0, 1.0);
    UIBezierPath *path = [UIBezierPath bezierPathWithRoundedRect:outline cornerRadius:13];
    path.lineWidth = 2.0;
    [[UIColor colorWithRed:0.42 green:1.0 blue:0.72 alpha:0.98] setStroke];
    [path stroke];
}

@end

#pragma mark - Orientation-aware overlay host

@interface KGTOverlayRootViewController : UIViewController
@property (nonatomic, weak) UIWindow *hostWindow;
@property (nonatomic, copy) void (^layoutHandler)(CGSize size);
@end

@implementation KGTOverlayRootViewController

- (BOOL)shouldAutorotate {
    return YES;
}

- (UIInterfaceOrientationMask)supportedInterfaceOrientations {
    UIWindow *host = self.hostWindow;
    UIViewController *hostController = host.rootViewController;
    while (hostController.presentedViewController) {
        hostController = hostController.presentedViewController;
    }
    UIInterfaceOrientationMask mask = hostController
        ? hostController.supportedInterfaceOrientations
        : UIInterfaceOrientationMaskAllButUpsideDown;
    return mask != 0 ? mask : UIInterfaceOrientationMaskAllButUpsideDown;
}

- (UIInterfaceOrientation)preferredInterfaceOrientationForPresentation {
    if (@available(iOS 13.0, *)) {
        UIInterfaceOrientation orientation = self.hostWindow.windowScene.interfaceOrientation;
        if (orientation != UIInterfaceOrientationUnknown) return orientation;
    }
#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    UIInterfaceOrientation orientation = UIApplication.sharedApplication.statusBarOrientation;
#pragma clang diagnostic pop
    return orientation == UIInterfaceOrientationUnknown
        ? UIInterfaceOrientationPortrait
        : orientation;
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    if (self.layoutHandler) self.layoutHandler(self.view.bounds.size);
}

@end

#pragma mark - Touch routing

@interface KGTLiveOverlayRootView : UIView
@property (nonatomic, weak) UIView *interactiveToolbar;
@property (nonatomic, weak) UIView *interactiveModalView;
@end

@implementation KGTLiveOverlayRootView

- (BOOL)isInsideInteractiveModal:(UIView *)view {
    UIView *modalRoot = self.interactiveModalView;
    return modalRoot && view && (view == modalRoot || [view isDescendantOfView:modalRoot]);
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    if (!hit || hit == self) return nil;

    // A presented settings/API screen owns its entire view hierarchy. This is
    // important for UITableViewCell and other non-UIControl descendants.
    if ([self isInsideInteractiveModal:hit]) return hit;

    // Only actual controls inside the toolbar receive touches.
    UIView *cursor = hit;
    while (cursor && cursor != self.interactiveToolbar) {
        if ([cursor isKindOfClass:UIControl.class]) return cursor;
        cursor = cursor.superview;
    }
    if (self.interactiveToolbar && cursor == self.interactiveToolbar) return nil;

    // Frame interiors remain transparent; only the two resize handles are active.
    if ([hit isKindOfClass:KGTResizeHandleView.class]) return hit;

    // Re-open bubble and any standalone Kyo control.
    if ([hit isKindOfClass:UIControl.class]) return hit;
    return nil;
}

@end

// The overlay is a separate, higher-level UIWindow. Returning nil for empty
// overlay space is what lets UIKit hit-test the game window underneath it.
@interface KGTOverlayPassthroughWindow : UIWindow
@end

@implementation KGTOverlayPassthroughWindow

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    if (!hit || hit == self.rootViewController.view) return nil;
    return hit;
}

@end

#pragma mark - Live game runtime

@interface KGTLiveGameRuntime : NSObject <UIGestureRecognizerDelegate>
@property (nonatomic, weak) UIWindow *hostWindow;
@property (nonatomic, strong) UIWindow *overlayWindow;
@property (nonatomic, strong) KGTLiveOverlayRootView *rootView;
@property (nonatomic, strong) UIViewController *rootController;
@property (nonatomic, strong) KGTLiveRegionFrameView *scanFrame;
@property (nonatomic, strong) KGTLiveTranslationFrameView *translationFrame;
@property (nonatomic, strong) UIVisualEffectView *toolbar;
@property (nonatomic, strong) UIButton *lockButton;
@property (nonatomic, strong) UIButton *scanButton;
@property (nonatomic, strong) UIButton *glassButton;
@property (nonatomic, strong) UIButton *menuButton;
@property (nonatomic, strong) UIButton *unlockBubble;
@property (nonatomic, strong) KGTVisionOCRAdapter *ocrAdapter;
@property (nonatomic, strong) KGTTranslationService *translationService;
@property (nonatomic, strong) NSTimer *captureTimer;
@property (nonatomic) CGRect scanNormalizedRect;
@property (nonatomic) CGRect translationNormalizedRect;
@property (nonatomic) BOOL locked;
@property (nonatomic) BOOL scanning;
@property (nonatomic) BOOL ocrInFlight;
@property (nonatomic) BOOL translationInFlight;
@property (nonatomic) NSUInteger glassLevel;
@property (nonatomic, copy) NSString *lastRecognizedText;
@property (nonatomic, copy) NSString *pendingText;
@property (nonatomic, copy) NSString *ocrStatusText;
@property (nonatomic, copy) NSString *lastTranslationText;
@property (nonatomic, copy) NSString *lastTranslationError;
@property (nonatomic) KGTTranslationMode translationMode;
@end

@implementation KGTLiveGameRuntime

+ (instancetype)shared {
    static KGTLiveGameRuntime *runtime;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ runtime = [[self alloc] init]; });
    return runtime;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _ocrAdapter = [[KGTVisionOCRAdapter alloc] init];
        _translationService = [[KGTTranslationService alloc] init];
        _scanNormalizedRect = CGRectMake(0.12, 0.28, 0.76, 0.18);
        _translationNormalizedRect = _scanNormalizedRect;
        _lastRecognizedText = @"";
        _pendingText = @"";
        _ocrStatusText = @"Đang khởi tạo bộ quét";
        _lastTranslationText = @"";
        _lastTranslationError = @"";
        _translationMode = KGTTranslationModeQuick;
        _scanning = YES;
    }
    return self;
}

- (BOOL)attachToHostWindow:(UIWindow *)hostWindow {
    if (!NSThread.isMainThread || !hostWindow || !hostWindow.rootViewController) return NO;
    if (self.overlayWindow) return YES;

    UIWindow *overlay = nil;
    if (@available(iOS 13.0, *)) {
        if (hostWindow.windowScene) {
            overlay = [[KGTOverlayPassthroughWindow alloc] initWithWindowScene:hostWindow.windowScene];
        }
    }
    if (!overlay) overlay = [[KGTOverlayPassthroughWindow alloc] initWithFrame:hostWindow.bounds];

    self.hostWindow = hostWindow;
    self.overlayWindow = overlay;
    self.rootView = [[KGTLiveOverlayRootView alloc] initWithFrame:hostWindow.bounds];
    self.rootView.backgroundColor = UIColor.clearColor;
    self.rootView.opaque = NO;
    self.rootView.userInteractionEnabled = YES;

    KGTOverlayRootViewController *rootController = [[KGTOverlayRootViewController alloc] init];
    rootController.hostWindow = hostWindow;
    rootController.view = self.rootView;
    self.rootController = rootController;
    __weak typeof(self) weakRuntime = self;
    rootController.layoutHandler = ^(__unused CGSize size) {
        KGTLiveGameRuntime *runtime = weakRuntime;
        if (!runtime || !runtime.hostWindow || !runtime.overlayWindow) return;
        CGRect hostBounds = runtime.hostWindow.bounds;
        if (!CGRectEqualToRect(runtime.overlayWindow.frame, hostBounds)) {
            runtime.overlayWindow.frame = hostBounds;
        }
        [runtime updateFrameLayout];
    };
    self.rootView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    overlay.frame = hostWindow.bounds;
    overlay.rootViewController = rootController;
    overlay.windowLevel = hostWindow.windowLevel + 2.0;
    overlay.backgroundColor = UIColor.clearColor;
    overlay.opaque = NO;
    overlay.userInteractionEnabled = YES;
    overlay.hidden = NO;

    [self buildOverlay];
    [self updateFrameLayout];
    [self setLocked:NO];
    [self startCaptureTimer];
    return YES;
}

- (void)buildOverlay {
    KGTLiveRegionFrameView *scan = [[KGTLiveRegionFrameView alloc] initWithFrame:CGRectZero];
    scan.caption = @"1  VÙNG QUÉT  •  KÉO / BÓP ĐỂ CHỈNH";
    scan.layer.cornerRadius = 8;
    scan.clipsToBounds = NO;
    [self.rootView addSubview:scan];
    self.scanFrame = scan;

    KGTLiveTranslationFrameView *translation = [[KGTLiveTranslationFrameView alloc] initWithFrame:CGRectZero];
    [self.rootView addSubview:translation];
    self.translationFrame = translation;

    [self installResizeGestureOnHandle:scan.topLeftHandle corner:1];
    [self installResizeGestureOnHandle:scan.bottomRightHandle corner:2];
    [self installResizeGestureOnHandle:translation.topLeftHandle corner:1];
    [self installResizeGestureOnHandle:translation.bottomRightHandle corner:2];

    UIVisualEffectView *bar = [[UIVisualEffectView alloc] initWithEffect:
        [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterialDark]];
    bar.layer.cornerRadius = 13;
    bar.clipsToBounds = YES;
    [self.rootView addSubview:bar];
    self.toolbar = bar;
    self.rootView.interactiveToolbar = bar;

    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectZero];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisHorizontal;
    stack.alignment = UIStackViewAlignmentFill;
    stack.distribution = UIStackViewDistributionFillEqually;
    stack.spacing = 2;
    [bar.contentView addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:bar.contentView.leadingAnchor constant:4],
        [stack.trailingAnchor constraintEqualToAnchor:bar.contentView.trailingAnchor constant:-4],
        [stack.topAnchor constraintEqualToAnchor:bar.contentView.topAnchor constant:3],
        [stack.bottomAnchor constraintEqualToAnchor:bar.contentView.bottomAnchor constant:-3]
    ]];

    self.lockButton = [self toolbarButtonWithTitle:@"Khóa khung" action:@selector(toggleLock)];
    self.scanButton = [self toolbarButtonWithTitle:@"Quét: Bật" action:@selector(toggleScanning)];
    self.glassButton = [self toolbarButtonWithTitle:@"Kính: 86%" action:@selector(cycleGlass)];
    self.menuButton = [self toolbarButtonWithTitle:@"Menu" action:@selector(openMainMenu)];
    [stack addArrangedSubview:self.lockButton];
    [stack addArrangedSubview:self.scanButton];
    [stack addArrangedSubview:self.glassButton];
    [stack addArrangedSubview:self.menuButton];

    UIButton *bubble = [UIButton buttonWithType:UIButtonTypeSystem];
    bubble.backgroundColor = [UIColor colorWithRed:0.09 green:0.23 blue:0.39 alpha:0.96];
    bubble.layer.cornerRadius = 23;
    bubble.layer.borderWidth = 1;
    bubble.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.35].CGColor;
    [bubble setTitle:@"KYO" forState:UIControlStateNormal];
    [bubble setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    bubble.titleLabel.font = [UIFont systemFontOfSize:11 weight:UIFontWeightHeavy];
    bubble.accessibilityLabel = @"Mở khóa và chỉnh khung dịch";
    [bubble addTarget:self action:@selector(unlockFromBubble) forControlEvents:UIControlEventTouchUpInside];
    [self.rootView addSubview:bubble];
    self.unlockBubble = bubble;
}

- (UIButton *)toolbarButtonWithTitle:(NSString *)title action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:10 weight:UIFontWeightSemibold];
    button.titleLabel.adjustsFontSizeToFitWidth = YES;
    button.titleLabel.minimumScaleFactor = 0.7;
    button.accessibilityLabel = title;
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)updateFrameLayout {
    if (!self.rootView) return;
    CGRect bounds = self.rootView.bounds;
    self.scanFrame.frame = CGRectMake(self.scanNormalizedRect.origin.x * bounds.size.width,
                                      self.scanNormalizedRect.origin.y * bounds.size.height,
                                      self.scanNormalizedRect.size.width * bounds.size.width,
                                      self.scanNormalizedRect.size.height * bounds.size.height);
    self.translationFrame.frame = CGRectMake(self.translationNormalizedRect.origin.x * bounds.size.width,
                                             self.translationNormalizedRect.origin.y * bounds.size.height,
                                             self.translationNormalizedRect.size.width * bounds.size.width,
                                             self.translationNormalizedRect.size.height * bounds.size.height);
    CGFloat barWidth = MIN(480.0, MAX(270.0, bounds.size.width - 20.0));
    CGFloat barHeight = 46.0;
    self.toolbar.frame = CGRectMake((bounds.size.width - barWidth) / 2.0,
                                    MAX(8.0, self.rootView.safeAreaInsets.top + 7.0),
                                    barWidth, barHeight);
    self.unlockBubble.frame = CGRectMake(12.0,
                                         MAX(12.0, bounds.size.height - self.rootView.safeAreaInsets.bottom - 58.0),
                                         58.0, 38.0);
}

- (CGRect)normalizedRectForFrame:(CGRect)frame {
    CGSize size = self.rootView.bounds.size;
    if (size.width <= 0 || size.height <= 0) return CGRectZero;
    return CGRectMake(frame.origin.x / size.width, frame.origin.y / size.height,
                      frame.size.width / size.width, frame.size.height / size.height);
}

- (CGRect)clampedFrame:(CGRect)frame {
    CGRect bounds = self.rootView.bounds;
    frame.size.width = MIN(bounds.size.width, MAX(120.0, frame.size.width));
    frame.size.height = MIN(bounds.size.height, MAX(52.0, frame.size.height));
    frame.origin.x = MIN(MAX(0.0, frame.origin.x), MAX(0.0, bounds.size.width - frame.size.width));
    frame.origin.y = MIN(MAX(0.0, frame.origin.y), MAX(0.0, bounds.size.height - frame.size.height));
    return frame;
}

- (void)installResizeGestureOnHandle:(UIView *)handle corner:(NSInteger)corner {
    if (!handle) return;
    handle.tag = corner;
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleCornerResize:)];
    pan.cancelsTouchesInView = NO;
    pan.delegate = self;
    [handle addGestureRecognizer:pan];
}

- (void)handleCornerResize:(UIPanGestureRecognizer *)gesture {
    if (self.locked || !gesture.view.superview) return;
    UIView *frameView = gesture.view.superview;
    CGPoint delta = [gesture translationInView:self.rootView];
    CGRect frame = frameView.frame;
    CGFloat minWidth = 88.0;
    CGFloat minHeight = 52.0;

    if (gesture.view.tag == 1) {
        CGFloat right = CGRectGetMaxX(frame);
        CGFloat bottom = CGRectGetMaxY(frame);
        CGFloat newX = MIN(right - minWidth, MAX(0.0, frame.origin.x + delta.x));
        CGFloat newY = MIN(bottom - minHeight, MAX(0.0, frame.origin.y + delta.y));
        frame.origin.x = newX;
        frame.origin.y = newY;
        frame.size.width = right - newX;
        frame.size.height = bottom - newY;
    } else {
        frame.size.width = MAX(minWidth, frame.size.width + delta.x);
        frame.size.height = MAX(minHeight, frame.size.height + delta.y);
    }

    frameView.frame = [self clampedFrame:frame];
    [gesture setTranslation:CGPointZero inView:self.rootView];

    if (frameView == self.scanFrame) {
        self.scanNormalizedRect = [self normalizedRectForFrame:frameView.frame];
    } else if (frameView == self.translationFrame) {
        self.translationNormalizedRect = [self normalizedRectForFrame:frameView.frame];
    }
}

- (BOOL)gestureRecognizer:(UIGestureRecognizer *)gestureRecognizer
shouldRecognizeSimultaneouslyWithGestureRecognizer:(UIGestureRecognizer *)otherGestureRecognizer {
    return YES;
}

- (void)setLocked:(BOOL)locked {
    _locked = locked;
    // Lock controls frame editing only. It never blocks gameplay touches.
    self.scanFrame.hidden = locked;
    self.scanFrame.showsEditingChrome = !locked;
    self.translationFrame.showsEditingChrome = !locked;
    self.toolbar.hidden = locked;
    self.unlockBubble.hidden = !locked;
    [self.lockButton setTitle:locked ? @"Mở khung" : @"Khóa khung" forState:UIControlStateNormal];
}

- (void)toggleLock {
    [self setLocked:!self.locked];
}

- (void)presentAPIManager {
    if (!self.rootController || self.rootController.presentedViewController) return;
    KGTAPIManagerViewController *manager =
        [[KGTAPIManagerViewController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:manager];
    navigation.modalPresentationStyle = UIModalPresentationFullScreen;
    self.rootView.interactiveModalView = navigation.view;
    [self.rootController presentViewController:navigation animated:YES completion:nil];
}

- (void)openAPIManager {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self openAPIManager]; });
        return;
    }
    UIViewController *presented = self.rootController.presentedViewController;
    if (presented) {
        [presented dismissViewControllerAnimated:YES completion:^{ [self presentAPIManager]; }];
    } else {
        [self presentAPIManager];
    }
}

- (void)presentAIContextEditor {
    if (!self.rootController) return;
    UIViewController *presented = self.rootController.presentedViewController;
    if (presented) {
        [presented dismissViewControllerAnimated:YES completion:^{ [self presentAIContextEditor]; }];
        return;
    }

    KGTContextPromptViewController *editor = [[KGTContextPromptViewController alloc] init];
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:editor];
    navigation.modalPresentationStyle = UIModalPresentationFullScreen;
    self.rootView.interactiveModalView = navigation.view;
    [self.rootController presentViewController:navigation animated:YES completion:nil];
}

- (void)resetRegionFrames {
    self.scanNormalizedRect = CGRectMake(0.12, 0.28, 0.76, 0.18);
    self.translationNormalizedRect = self.scanNormalizedRect;
    [self updateFrameLayout];
}

- (void)openMainMenu {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self openMainMenu]; });
        return;
    }
    NSString *scanState = self.scanning ? @"Đang bật" : @"Đang tạm dừng";
    NSString *recognized = self.lastRecognizedText.length > 0
        ? self.lastRecognizedText
        : @"Chưa nhận được chữ trong vùng quét.";
    NSString *translated = self.lastTranslationText.length > 0
        ? self.lastTranslationText : @"Chưa có bản dịch.";
    NSString *modeName = self.translationMode == KGTTranslationModeAIContext
        ? @"AI ngữ cảnh" : (self.translationMode == KGTTranslationModeHybrid ? @"Kết hợp" : @"Dịch nhanh");
    if (recognized.length > 320) recognized = [[recognized substringToIndex:320] stringByAppendingString:@"…"];
    if (translated.length > 220) translated = [[translated substringToIndex:220] stringByAppendingString:@"…"];
    NSString *errorText = self.lastTranslationError.length > 0
        ? [NSString stringWithFormat:@"\n\nLỗi dịch: %@", self.lastTranslationError] : @"";
    NSString *message = [NSString stringWithFormat:
        @"Quét: %@\nTrạng thái OCR: %@\nChế độ dịch: %@\n\nVăn bản gần nhất:\n%@\n\nBản dịch gần nhất:\n%@%@",
        scanState, self.ocrStatusText ?: @"Đang chờ", modeName, recognized, translated, errorText];
    UIAlertController *menu = [UIAlertController alertControllerWithTitle:@"KYO GAME TRANSLATOR"
                                                                  message:message
                                                           preferredStyle:UIAlertControllerStyleActionSheet];
    __weak typeof(self) weakSelf = self;
    [menu addAction:[UIAlertAction actionWithTitle:@"Dịch vụ / API và Model"
                                             style:UIAlertActionStyleDefault
                                           handler:^(__unused UIAlertAction *action) {
        [weakSelf openAPIManager];
    }]];
    [menu addAction:[UIAlertAction actionWithTitle:@"Ngữ cảnh AI"
                                             style:UIAlertActionStyleDefault
                                           handler:^(__unused UIAlertAction *action) {
        [weakSelf presentAIContextEditor];
    }]];
    [menu addAction:[UIAlertAction actionWithTitle:[NSString stringWithFormat:@"Chế độ dịch · %@", modeName]
                                             style:UIAlertActionStyleDefault
                                           handler:^(__unused UIAlertAction *action) {
        [weakSelf showTranslationModePicker];
    }]];
    [menu addAction:[UIAlertAction actionWithTitle:self.scanning ? @"Tạm dừng quét" : @"Tiếp tục quét"
                                             style:UIAlertActionStyleDefault
                                           handler:^(__unused UIAlertAction *action) {
        [weakSelf toggleScanning];
    }]];
    [menu addAction:[UIAlertAction actionWithTitle:@"Quét lại ngay"
                                             style:UIAlertActionStyleDefault
                                           handler:^(__unused UIAlertAction *action) {
        [weakSelf captureAndRecognize];
    }]];
    [menu addAction:[UIAlertAction actionWithTitle:@"Đặt lại vị trí hai khung"
                                             style:UIAlertActionStyleDefault
                                           handler:^(__unused UIAlertAction *action) {
        [weakSelf resetRegionFrames];
    }]];
    [menu addAction:[UIAlertAction actionWithTitle:@"Đóng menu" style:UIAlertActionStyleCancel handler:nil]];
    menu.popoverPresentationController.sourceView = self.menuButton;
    menu.popoverPresentationController.sourceRect = self.menuButton.bounds;
    self.rootView.interactiveModalView = menu.view;
    [self.rootController presentViewController:menu animated:YES completion:nil];
}

- (void)unlockFromBubble {
    [self setLocked:NO];
}

- (void)toggleScanning {
    self.scanning = !self.scanning;
    [self.scanButton setTitle:self.scanning ? @"Quét: Bật" : @"Quét: Dừng" forState:UIControlStateNormal];
    if (self.scanning) {
        self.lastRecognizedText = @"";
        [self updateOCRStatus:@"Đang khởi động quét…"];
        [self startCaptureTimer];
    } else {
        [self.captureTimer invalidate];
        self.captureTimer = nil;
        [self updateOCRStatus:@"Đã tạm dừng quét"];
    }
}

- (void)updateOCRStatus:(NSString *)status {
    self.ocrStatusText = status.length > 0 ? [status copy] : @"Đang chờ";
}

- (void)showTranslationModePicker {
    UIAlertController *picker = [UIAlertController alertControllerWithTitle:@"Chế độ dịch"
                                                                      message:@"Dịch nhanh dùng cấu hình Quick; AI ngữ cảnh và Kết hợp cần cấu hình AI trong Dịch vụ / API."
                                                               preferredStyle:UIAlertControllerStyleActionSheet];
    NSArray<NSDictionary<NSString *, id> *> *items = @[
        @{@"title": @"Dịch nhanh", @"mode": @(KGTTranslationModeQuick)},
        @{@"title": @"AI ngữ cảnh", @"mode": @(KGTTranslationModeAIContext)},
        @{@"title": @"Kết hợp", @"mode": @(KGTTranslationModeHybrid)}
    ];
    __weak typeof(self) weakSelf = self;
    for (NSDictionary *item in items) {
        [picker addAction:[UIAlertAction actionWithTitle:item[@"title"] style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
            weakSelf.translationMode = [item[@"mode"] integerValue];
            weakSelf.lastTranslationError = @"";
            [weakSelf updateOCRStatus:[NSString stringWithFormat:@"Đã chọn chế độ %@", item[@"title"]]];
        }]];
    }
    [picker addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    picker.popoverPresentationController.sourceView = self.menuButton;
    picker.popoverPresentationController.sourceRect = self.menuButton.bounds;
    self.rootView.interactiveModalView = picker.view;
    [self.rootController presentViewController:picker animated:YES completion:nil];
}

- (void)cycleGlass {
    self.glassLevel = (self.glassLevel + 1) % 3;
    [self.translationFrame setGlassLevel:self.glassLevel];
    NSArray<NSString *> *titles = @[@"Kính: 62%", @"Kính: 82%", @"Kính: 100%"];
    [self.glassButton setTitle:titles[self.glassLevel] forState:UIControlStateNormal];
}

- (void)startCaptureTimer {
    if (self.captureTimer || !self.scanning) return;
    __weak typeof(self) weakSelf = self;
    self.captureTimer = [NSTimer scheduledTimerWithTimeInterval:1.25 repeats:YES block:^(__unused NSTimer *timer) {
        [weakSelf captureAndRecognize];
    }];
    [self.captureTimer fire];
}

- (UIImage *)snapshotOfHostWindow {
    UIWindow *host = self.hostWindow;
    if (!host || host.hidden || host.bounds.size.width < 2 || host.bounds.size.height < 2) return nil;

    CGFloat scale = host.screen.scale > 0 ? host.screen.scale : UIScreen.mainScreen.scale;
    UIGraphicsBeginImageContextWithOptions(host.bounds.size, NO, scale);
    BOOL rendered = [host drawViewHierarchyInRect:host.bounds afterScreenUpdates:NO];
    UIImage *image = rendered ? UIGraphicsGetImageFromCurrentImageContext() : nil;
    UIGraphicsEndImageContext();
    return image;
}

- (UIImage *)cropImage:(UIImage *)image toHostRect:(CGRect)hostRect {
    if (!image.CGImage || image.size.width <= 0 || image.size.height <= 0) return nil;
    CGFloat scaleX = (CGFloat)CGImageGetWidth(image.CGImage) / self.hostWindow.bounds.size.width;
    CGFloat scaleY = (CGFloat)CGImageGetHeight(image.CGImage) / self.hostWindow.bounds.size.height;
    CGRect pixelRect = CGRectMake(hostRect.origin.x * scaleX,
                                  hostRect.origin.y * scaleY,
                                  hostRect.size.width * scaleX,
                                  hostRect.size.height * scaleY);
    pixelRect = CGRectIntersection(pixelRect,
        CGRectMake(0, 0, CGImageGetWidth(image.CGImage), CGImageGetHeight(image.CGImage)));
    pixelRect = CGRectIntegral(pixelRect);
    if (CGRectIsNull(pixelRect) || CGRectIsEmpty(pixelRect)) return nil;
    CGImageRef croppedImage = CGImageCreateWithImageInRect(image.CGImage, pixelRect);
    if (!croppedImage) return nil;
    UIImage *result = [UIImage imageWithCGImage:croppedImage scale:image.scale orientation:UIImageOrientationUp];
    CGImageRelease(croppedImage);
    return result;
}

- (void)captureAndRecognize {
    if (!self.scanning || self.ocrInFlight || !self.hostWindow ||
        UIApplication.sharedApplication.applicationState != UIApplicationStateActive) return;
    [self updateOCRStatus:@"Đang quét vùng đã chọn…"];

    // Snapshot the original game window, not the higher-level overlay window.
    // This prevents the translated text from being fed back into the OCR loop.
    UIImage *snapshot = [self snapshotOfHostWindow];
    if (!snapshot) {
        [self updateOCRStatus:@"Không lấy được khung hình từ cửa sổ game"];
        return;
    }

    CGRect sourceRect = CGRectMake(self.scanNormalizedRect.origin.x * self.hostWindow.bounds.size.width,
                                   self.scanNormalizedRect.origin.y * self.hostWindow.bounds.size.height,
                                   self.scanNormalizedRect.size.width * self.hostWindow.bounds.size.width,
                                   self.scanNormalizedRect.size.height * self.hostWindow.bounds.size.height);
    UIImage *crop = [self cropImage:snapshot toHostRect:sourceRect];
    if (!crop) return;

    self.ocrInFlight = YES;
    __weak typeof(self) weakSelf = self;
    [self.ocrAdapter recognizeTextInImage:crop preferredLanguages:nil completion:^(NSArray<KGTRecognizedText *> * _Nullable results, NSError * _Nullable error) {
        typeof(self) strongSelf = weakSelf;
        if (!strongSelf) return;
        strongSelf.ocrInFlight = NO;
        if (error) {
            [strongSelf updateOCRStatus:error.localizedDescription ?: @"Vision OCR gặp lỗi"];
            return;
        }

        NSArray<KGTRecognizedText *> *ordered = [(results ?: @[]) sortedArrayUsingComparator:
            ^NSComparisonResult(KGTRecognizedText *left, KGTRecognizedText *right) {
                CGFloat y1 = CGRectGetMidY(left.normalizedBoundingBox);
                CGFloat y2 = CGRectGetMidY(right.normalizedBoundingBox);
                if (fabs(y1 - y2) > 0.018) return y1 > y2 ? NSOrderedAscending : NSOrderedDescending;
                CGFloat x1 = CGRectGetMinX(left.normalizedBoundingBox);
                CGFloat x2 = CGRectGetMinX(right.normalizedBoundingBox);
                if (fabs(x1 - x2) < 0.001) return NSOrderedSame;
                return x1 < x2 ? NSOrderedAscending : NSOrderedDescending;
            }];

        NSMutableArray<NSString *> *lines = [NSMutableArray array];
        for (KGTRecognizedText *item in ordered) {
            NSString *line = [item.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
            if (line.length > 0) [lines addObject:line];
        }
        NSString *text = [lines componentsJoinedByString:@"\n"];
        if (text.length == 0) {
            strongSelf.lastRecognizedText = @"";
            [strongSelf updateOCRStatus:@"Chưa phát hiện chữ trong vùng quét"];
            return;
        }
        if ([text isEqualToString:strongSelf.lastRecognizedText]) {
            [strongSelf updateOCRStatus:@"Đang hoạt động · nội dung chưa thay đổi"];
            return;
        }
        strongSelf.lastRecognizedText = text;
        [strongSelf updateOCRStatus:@"Đã nhận chữ · đang dịch…"];
        [strongSelf translateChangedText:text];
    }];
}

- (void)translateChangedText:(NSString *)text {
    if (text.length == 0) return;
    if (self.translationInFlight) {
        self.pendingText = text;
        return;
    }

    self.translationInFlight = YES;
    __weak typeof(self) weakSelf = self;
    [self.translationService translateText:text
                             sourceLanguage:nil
                             targetLanguage:@"vi"
                                       mode:self.translationMode
                                 completion:^(NSString * _Nullable translatedText, __unused BOOL isFinal, NSError * _Nullable error) {
        typeof(self) strongSelf = weakSelf;
        if (!strongSelf) return;
        strongSelf.translationInFlight = NO;

        if ([text isEqualToString:strongSelf.lastRecognizedText]) {
            if (translatedText.length > 0) {
                [strongSelf.translationFrame setTranslation:translatedText];
                strongSelf.lastTranslationText = [translatedText copy];
                strongSelf.lastTranslationError = @"";
            } else {
                strongSelf.lastTranslationError = error.localizedDescription ?: @"Kiểm tra cấu hình dịch vụ";
                [strongSelf updateOCRStatus:@"OCR đã chạy · Dịch chưa thành công; mở Menu để xem lỗi"];
            }
        }

        NSString *pending = strongSelf.pendingText;
        strongSelf.pendingText = @"";
        if (pending.length > 0 && ![pending isEqualToString:strongSelf.lastRecognizedText]) {
            [strongSelf translateChangedText:pending];
        } else if (pending.length > 0) {
            [strongSelf translateChangedText:pending];
        }
    }];
}

- (void)detach {
    [self.captureTimer invalidate];
    self.captureTimer = nil;
    self.overlayWindow.hidden = YES;
    self.overlayWindow.rootViewController = nil;
    self.overlayWindow = nil;
    self.rootView = nil;
    self.scanFrame = nil;
    self.translationFrame = nil;
    self.toolbar = nil;
    self.rootView.interactiveToolbar = nil;
    self.rootController = nil;
    self.menuButton = nil;
    self.hostWindow = nil;
}

@end

#pragma mark - Safe bootstrap

static BOOL KGTIsEligibleHostApplication(void) {
    NSString *bundleID = NSBundle.mainBundle.bundleIdentifier ?: @"";
    if (bundleID.length == 0) return NO;
    if ([bundleID hasPrefix:@"com.apple."]) return NO;
    if ([bundleID isEqualToString:@"com.kyo.gametranslator.demo"] ||
        [bundleID isEqualToString:@"com.kyo.gametranslator"]) return NO;
    return YES;
}

static UIWindow *KGTFindForegroundGameWindow(void) {
    UIApplication *application = UIApplication.sharedApplication;
    if (@available(iOS 13.0, *)) {
        for (UIScene *scene in application.connectedScenes) {
            if (![scene isKindOfClass:UIWindowScene.class]) continue;
            UIWindowScene *windowScene = (UIWindowScene *)scene;
            if (windowScene.activationState != UISceneActivationStateForegroundActive) continue;
            for (UIWindow *window in windowScene.windows) {
                if (window.hidden || window.alpha <= 0.01 || !window.rootViewController) continue;
                if (window.windowLevel != UIWindowLevelNormal) continue;
                if (window.isKeyWindow) return window;
            }
            for (UIWindow *window in windowScene.windows) {
                if (!window.hidden && window.alpha > 0.01 && window.rootViewController &&
                    window.windowLevel == UIWindowLevelNormal) return window;
            }
        }
    }

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Wdeprecated-declarations"
    for (UIWindow *window in application.windows) {
        if (!window.hidden && window.alpha > 0.01 && window.rootViewController &&
            window.windowLevel == UIWindowLevelNormal && window.isKeyWindow) return window;
    }
#pragma clang diagnostic pop
    return nil;
}

static void KGTAttemptToAttach(void) {
    if (!KGTIsEligibleHostApplication()) return;
    UIApplication *application = UIApplication.sharedApplication;
    if (application.applicationState != UIApplicationStateActive) return;
    KGTLiveGameRuntime *runtime = [KGTLiveGameRuntime shared];
    if (runtime.overlayWindow) return;

    UIWindow *hostWindow = KGTFindForegroundGameWindow();
    if (!hostWindow) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ KGTAttemptToAttach(); });
        return;
    }
    [runtime attachToHostWindow:hostWindow];
}

void KGTStartLiveGameTranslator(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (!KGTIsEligibleHostApplication()) return;
        [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                            object:nil
                                                             queue:NSOperationQueue.mainQueue
                                                        usingBlock:^(__unused NSNotification *notification) {
            KGTAttemptToAttach();
        }];
        KGTAttemptToAttach();
    });
}
