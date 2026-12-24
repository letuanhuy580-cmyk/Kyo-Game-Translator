#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>
#import <UIKit/UIGestureRecognizerSubclass.h>
#import <math.h>
#import "../Capture/KGTVisionOCRAdapter.h"
#import "../Capture/KGTRecognizedText.h"
#import "../Core/KGTTranslationService.h"
#import "../Core/KGTTranslationProvider.h"
#import "../UI/KGTAPIManagerViewController.h"
#import "../UI/KGTContextPromptViewController.h"
#import "../UI/KGTGameMenuViewController.h"

#pragma mark - Editable region frames

@interface KGTResizeHandleView : UIView
@end
@implementation KGTResizeHandleView
@end

@interface KGTMoveHandleView : UIView
@end
@implementation KGTMoveHandleView
@end

static KGTMoveHandleView *KGTCreateMoveHandleView(void) {
    KGTMoveHandleView *handle = [[KGTMoveHandleView alloc] initWithFrame:CGRectMake(0, 0, 54, 18)];
    handle.backgroundColor = [UIColor colorWithRed:0.10 green:0.35 blue:0.55 alpha:0.96];
    handle.layer.cornerRadius = 9.0;
    handle.layer.borderWidth = 1.0;
    handle.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.75].CGColor;
    handle.accessibilityLabel = @"Nhấn giữ rồi kéo để di chuyển khung";
    handle.isAccessibilityElement = YES;

    UILabel *grip = [[UILabel alloc] initWithFrame:handle.bounds];
    grip.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    grip.text = @"•••";
    grip.textAlignment = NSTextAlignmentCenter;
    grip.font = [UIFont systemFontOfSize:11 weight:UIFontWeightHeavy];
    grip.textColor = UIColor.whiteColor;
    grip.userInteractionEnabled = NO;
    [handle addSubview:grip];
    return handle;
}

@interface KGTLiveRegionFrameView : UIView
@property (nonatomic, copy) NSString *caption;
@property (nonatomic) BOOL showsEditingChrome;
@property (nonatomic) BOOL showsHandles;
@property (nonatomic, strong) UIView *topLeftHandle;
@property (nonatomic, strong) UIView *topRightHandle;
@property (nonatomic, strong) UIView *bottomLeftHandle;
@property (nonatomic, strong) UIView *bottomRightHandle;
@property (nonatomic, strong) KGTMoveHandleView *moveHandle;
@end

@implementation KGTLiveRegionFrameView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = UIColor.clearColor;
        self.opaque = NO;
        self.userInteractionEnabled = YES;
        _showsEditingChrome = YES;
        _showsHandles = YES;
        _caption = @"";
        self.clipsToBounds = NO;
        self.accessibilityLabel = @"Editable translation region";
        _topLeftHandle = [self newCornerHandle];
        _topRightHandle = [self newCornerHandle];
        _bottomLeftHandle = [self newCornerHandle];
        _bottomRightHandle = [self newCornerHandle];
        _topLeftHandle.tag = 1;
        _topRightHandle.tag = 2;
        _bottomLeftHandle.tag = 3;
        _bottomRightHandle.tag = 4;
        for (UIView *handle in @[_topLeftHandle, _topRightHandle, _bottomLeftHandle, _bottomRightHandle]) {
            [self addSubview:handle];
        }
        _moveHandle = KGTCreateMoveHandleView();
        [self addSubview:_moveHandle];
    }
    return self;
}

- (UIView *)newCornerHandle {
    UIView *handle = [[KGTResizeHandleView alloc] initWithFrame:CGRectMake(0, 0, 30, 30)];
    handle.backgroundColor = [UIColor colorWithRed:0.10 green:0.48 blue:0.78 alpha:0.98];
    handle.layer.cornerRadius = 15.0;
    handle.layer.borderWidth = 2.0;
    handle.layer.borderColor = UIColor.whiteColor.CGColor;
    handle.accessibilityLabel = @"Resize frame corner";
    handle.isAccessibilityElement = YES;
    return handle;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.topLeftHandle.frame = CGRectMake(1, 1, 30, 30);
    self.topRightHandle.frame = CGRectMake(MAX(0, self.bounds.size.width - 31), 1, 30, 30);
    self.bottomLeftHandle.frame = CGRectMake(1, MAX(0, self.bounds.size.height - 31), 30, 30);
    self.bottomRightHandle.frame = CGRectMake(MAX(0, self.bounds.size.width - 31),
                                               MAX(0, self.bounds.size.height - 31), 30, 30);
    self.moveHandle.frame = CGRectMake(MAX(0, (self.bounds.size.width - 54) / 2.0), 5, 54, 18);
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    return hit == self ? nil : hit;
}

- (void)setShowsEditingChrome:(BOOL)value {
    _showsEditingChrome = value;
    for (UIView *handle in @[self.topLeftHandle, self.topRightHandle, self.bottomLeftHandle, self.bottomRightHandle]) {
        handle.hidden = !value || !self.showsHandles;
    }
    self.moveHandle.hidden = !value || !self.showsHandles;
    [self setNeedsDisplay];
}

- (void)setShowsHandles:(BOOL)value {
    _showsHandles = value;
    for (UIView *handle in @[self.topLeftHandle, self.topRightHandle, self.bottomLeftHandle, self.bottomRightHandle]) {
        handle.hidden = !self.showsEditingChrome || !value;
    }
    self.moveHandle.hidden = !self.showsEditingChrome || !value;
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
    CGPoint corners[12] = {
        CGPointMake(2, mark), CGPointMake(2, 2), CGPointMake(mark, 2),
        CGPointMake(self.bounds.size.width - mark, 2), CGPointMake(self.bounds.size.width - 2, 2), CGPointMake(self.bounds.size.width - 2, mark),
        CGPointMake(2, self.bounds.size.height - mark), CGPointMake(2, self.bounds.size.height - 2), CGPointMake(mark, self.bounds.size.height - 2),
        CGPointMake(self.bounds.size.width - mark, self.bounds.size.height - 2),
        CGPointMake(self.bounds.size.width - 2, self.bounds.size.height - 2),
        CGPointMake(self.bounds.size.width - 2, self.bounds.size.height - mark)
    };
    for (NSUInteger i = 0; i < 12; i += 3) {
        CGContextMoveToPoint(context, corners[i].x, corners[i].y);
        CGContextAddLineToPoint(context, corners[i + 1].x, corners[i + 1].y);
        CGContextAddLineToPoint(context, corners[i + 2].x, corners[i + 2].y);
    }
    CGContextStrokePath(context);

    if (self.caption.length > 0) {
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
}

@end

#pragma mark - Translation glass frame

@interface KGTLiveTranslationFrameView : UIView
@property (nonatomic, strong) UIVisualEffectView *glassView;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UILabel *sourceLabel;
@property (nonatomic, strong) UILabel *translationLabel;
@property (nonatomic, strong) UIView *topLeftHandle;
@property (nonatomic, strong) UIView *topRightHandle;
@property (nonatomic, strong) UIView *bottomLeftHandle;
@property (nonatomic, strong) UIView *bottomRightHandle;
@property (nonatomic, strong) KGTMoveHandleView *moveHandle;
@property (nonatomic) BOOL showsEditingChrome;
- (void)setOCRStatus:(NSString *)status recognizedText:(NSString *)text;
- (void)setTranslationStatus:(NSString *)status;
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

        _statusLabel = [[UILabel alloc] initWithFrame:CGRectZero];
        _statusLabel.translatesAutoresizingMaskIntoConstraints = NO;
        _statusLabel.text = @"Đang chờ bản dịch";
        _statusLabel.textColor = [UIColor colorWithWhite:1 alpha:0.68];
        _statusLabel.font = [UIFont systemFontOfSize:10 weight:UIFontWeightSemibold];
        _statusLabel.textAlignment = NSTextAlignmentLeft;
        _statusLabel.numberOfLines = 1;
        _statusLabel.lineBreakMode = NSLineBreakByTruncatingTail;
        _statusLabel.userInteractionEnabled = NO;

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

        _topLeftHandle = [[KGTResizeHandleView alloc] initWithFrame:CGRectMake(0, 0, 30, 30)];
        _topRightHandle = [[KGTResizeHandleView alloc] initWithFrame:CGRectMake(0, 0, 30, 30)];
        _bottomLeftHandle = [[KGTResizeHandleView alloc] initWithFrame:CGRectMake(0, 0, 30, 30)];
        _bottomRightHandle = [[KGTResizeHandleView alloc] initWithFrame:CGRectMake(0, 0, 30, 30)];
        _topLeftHandle.tag = 1;
        _topRightHandle.tag = 2;
        _bottomLeftHandle.tag = 3;
        _bottomRightHandle.tag = 4;
        for (UIView *handle in @[_topLeftHandle, _topRightHandle, _bottomLeftHandle, _bottomRightHandle]) {
            handle.backgroundColor = [UIColor colorWithRed:0.10 green:0.48 blue:0.78 alpha:0.98];
            handle.layer.cornerRadius = 15.0;
            handle.layer.borderWidth = 2.0;
            handle.layer.borderColor = UIColor.whiteColor.CGColor;
            handle.accessibilityLabel = @"Resize translation frame corner";
            handle.isAccessibilityElement = YES;
        }

        UIStackView *contentStack = [[UIStackView alloc] initWithArrangedSubviews:@[_statusLabel, _sourceLabel, _translationLabel]];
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
            [_statusLabel.heightAnchor constraintGreaterThanOrEqualToConstant:13],
            [_sourceLabel.heightAnchor constraintLessThanOrEqualToConstant:30]
        ]];
        _glassView.alpha = 0.86;
        self.layer.cornerRadius = 13;
        self.clipsToBounds = NO;
        [self addSubview:_topLeftHandle];
        [self addSubview:_topRightHandle];
        [self addSubview:_bottomLeftHandle];
        [self addSubview:_bottomRightHandle];
        _moveHandle = KGTCreateMoveHandleView();
        [self addSubview:_moveHandle];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.topLeftHandle.frame = CGRectMake(1, 1, 30, 30);
    self.topRightHandle.frame = CGRectMake(MAX(0, self.bounds.size.width - 31), 1, 30, 30);
    self.bottomLeftHandle.frame = CGRectMake(1, MAX(0, self.bounds.size.height - 31), 30, 30);
    self.bottomRightHandle.frame = CGRectMake(MAX(0, self.bounds.size.width - 31),
                                               MAX(0, self.bounds.size.height - 31), 30, 30);
    self.moveHandle.frame = CGRectMake(MAX(0, (self.bounds.size.width - 54) / 2.0), 5, 54, 18);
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

- (void)setTranslationStatus:(NSString *)status {
    self.statusLabel.text = status.length > 0 ? status : @"";
    NSString *normalized = status.lowercaseString ?: @"";
    if ([normalized containsString:@"thất bại"] || [normalized containsString:@"lỗi"]) {
        self.statusLabel.textColor = [UIColor colorWithRed:1.0 green:0.48 blue:0.42 alpha:1.0];
    } else if ([normalized containsString:@"cũ"] || [normalized containsString:@"đang cập nhật"]) {
        self.statusLabel.textColor = [UIColor colorWithRed:1.0 green:0.78 blue:0.35 alpha:1.0];
    } else {
        self.statusLabel.textColor = [UIColor colorWithRed:0.48 green:0.92 blue:0.72 alpha:1.0];
    }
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
    self.topRightHandle.hidden = !value;
    self.bottomLeftHandle.hidden = !value;
    self.bottomRightHandle.hidden = !value;
    self.moveHandle.hidden = !value;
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
@property (nonatomic, copy) void (^touchDiagnosticHandler)(NSString *entry);
@property (nonatomic) NSTimeInterval lastTouchDiagnosticTimestamp;
@property (nonatomic) NSUInteger touchDiagnosticCount;
- (BOOL)isInsideInteractiveModal:(nullable UIView *)view;
- (NSString *)diagnosticChainForView:(nullable UIView *)view;
- (void)recordTouchDecision:(NSString *)decision
                  candidate:(nullable UIView *)candidate
                      point:(CGPoint)point
                      event:(nullable UIEvent *)event;
@end

@implementation KGTLiveOverlayRootView

- (BOOL)isInsideInteractiveModal:(UIView *)view {
    UIView *modalRoot = self.interactiveModalView;
    return modalRoot && view && (view == modalRoot || [view isDescendantOfView:modalRoot]);
}

// Return only real Kyo interaction targets. Decorative frame interiors,
// blur surfaces and the toolbar background must not make this full-screen
// overlay participate in UIKit hit-testing.
- (UIView *)interactiveTargetAtPoint:(CGPoint)point inView:(UIView *)view event:(UIEvent *)event {
    if (!view || view.hidden || view.alpha <= 0.01 || !view.userInteractionEnabled) return nil;

    CGPoint localPoint = [view convertPoint:point fromView:self];
    if (![view pointInside:localPoint withEvent:event]) return nil;

    if ([self isInsideInteractiveModal:view]) return view;

    if ([view isKindOfClass:UIControl.class]) {
        UIControl *control = (UIControl *)view;
        return control.enabled ? view : nil;
    }

    if ([view isKindOfClass:KGTResizeHandleView.class] ||
        [view isKindOfClass:KGTMoveHandleView.class]) {
        return view;
    }

    for (UIView *child in [view.subviews reverseObjectEnumerator]) {
        UIView *target = [self interactiveTargetAtPoint:point inView:child event:event];
        if (target) return target;
    }
    return nil;
}

// UIKit asks pointInside before descending into a subview. Returning NO for
// all non-control areas prevents this full-screen overlay from entering the
// hit-test chain at all, so the game sibling below is considered immediately.
- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    if (![super pointInside:point withEvent:event]) return NO;

    UIView *target = nil;
    for (UIView *child in [self.subviews reverseObjectEnumerator]) {
        target = [self interactiveTargetAtPoint:point inView:child event:event];
        if (target) break;
    }

    BOOL acceptsTouch = target != nil;
    [self recordTouchDecision:acceptsTouch ? @"point-inside-interactive" : @"point-outside-pass-through"
                    candidate:target
                        point:point
                        event:event];
    return acceptsTouch;
}

- (NSString *)diagnosticChainForView:(UIView *)view {
    if (!view) return @"none";
    NSMutableArray<NSString *> *parts = [NSMutableArray array];
    UIView *cursor = view;
    while (cursor && parts.count < 9) {
        NSString *name = NSStringFromClass(cursor.class);
        NSMutableArray<NSString *> *recognizers = [NSMutableArray array];
        for (UIGestureRecognizer *recognizer in cursor.gestureRecognizers) {
            [recognizers addObject:[NSString stringWithFormat:@"%@:c%d,d%d,s%ld",
                NSStringFromClass(recognizer.class),
                recognizer.cancelsTouchesInView ? 1 : 0,
                recognizer.delaysTouchesBegan ? 1 : 0,
                (long)recognizer.state]];
        }
        if (recognizers.count > 0) {
            name = [NSString stringWithFormat:@"%@{%@}", name,
                [recognizers componentsJoinedByString:@","]];
        }
        [parts addObject:name];
        cursor = cursor.superview;
    }
    return [parts componentsJoinedByString:@"<"];
}

- (void)recordTouchDecision:(NSString *)decision
                  candidate:(UIView *)candidate
                      point:(CGPoint)point
                      event:(UIEvent *)event {
    if (!event || event.type != UIEventTypeTouches || !self.touchDiagnosticHandler) return;

    NSTimeInterval now = NSProcessInfo.processInfo.systemUptime;
    if (self.touchDiagnosticCount >= 40 || now - self.lastTouchDiagnosticTimestamp < 0.25) return;

    self.lastTouchDiagnosticTimestamp = now;
    self.touchDiagnosticCount += 1;
    NSString *candidateName = candidate ? NSStringFromClass(candidate.class) : @"none";
    NSString *candidateChain = [self diagnosticChainForView:candidate];
    NSString *rootChain = [self diagnosticChainForView:self];
    UIWindow *window = self.window;
    self.touchDiagnosticHandler([NSString stringWithFormat:
        @"overlay.touch.%@ candidate=%@ chain=%@ rootChain=%@ window=%@ level=%.0f key=%d x=%.0f y=%.0f",
        decision, candidateName, candidateChain, rootChain,
        window ? NSStringFromClass(window.class) : @"none",
        window ? window.windowLevel : 0.0,
        window.isKeyWindow ? 1 : 0, point.x, point.y]);
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    if (!hit || hit == self) {
        [self recordTouchDecision:@"pass-through" candidate:hit point:point event:event];
        return nil;
    }

    // A presented settings/API screen owns its entire view hierarchy. This is
    // important for UITableViewCell and other non-UIControl descendants.
    if ([self isInsideInteractiveModal:hit]) {
        [self recordTouchDecision:@"intercept-modal" candidate:hit point:point event:event];
        return hit;
    }

    // Only actual controls inside the toolbar receive touches.
    UIView *cursor = hit;
    while (cursor && cursor != self.interactiveToolbar) {
        if ([cursor isKindOfClass:UIControl.class]) {
            [self recordTouchDecision:@"intercept-control" candidate:cursor point:point event:event];
            return cursor;
        }
        cursor = cursor.superview;
    }
    if (self.interactiveToolbar && cursor == self.interactiveToolbar) {
        [self recordTouchDecision:@"pass-through-toolbar-background" candidate:hit point:point event:event];
        return nil;
    }

    // Frame interiors remain transparent; only the two resize handles are active.
    if ([hit isKindOfClass:KGTResizeHandleView.class] ||
        [hit isKindOfClass:KGTMoveHandleView.class]) {
        [self recordTouchDecision:@"intercept-frame-handle" candidate:hit point:point event:event];
        return hit;
    }

    // Re-open bubble and any standalone Kyo control.
    if ([hit isKindOfClass:UIControl.class]) {
        [self recordTouchDecision:@"intercept-control" candidate:hit point:point event:event];
        return hit;
    }

    [self recordTouchDecision:@"pass-through-overlay-view" candidate:hit point:point event:event];
    return nil;
}


    // The overlay is a subview of the game's controller view, so a touch on a Kyo
    // handle would otherwise bubble up the responder chain into the game. Stop it
    // here. Gesture recognizers on the handles receive touches independently.
    - (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
        (void)touches;
        (void)event;
    }

    - (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
        (void)touches;
        (void)event;
    }

    - (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
        (void)touches;
        (void)event;
    }

    - (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
        (void)touches;
        (void)event;
    }

@end

#pragma mark - Passive touch probe

// Observes the host window's touches without swizzling. It never recognizes,
// never cancels or delays view touches, and neither prevents nor is prevented
// by the game's own recognizers.
@interface KGTTouchProbeRecognizer : UIGestureRecognizer
@property (nonatomic, copy) void (^touchFinishedHandler)(UITouch *touch);
@end

@implementation KGTTouchProbeRecognizer

- (instancetype)init {
    self = [super initWithTarget:nil action:NULL];
    if (self) {
        self.cancelsTouchesInView = NO;
        self.delaysTouchesBegan = NO;
        self.delaysTouchesEnded = NO; // UIKit's default is YES.
    }
    return self;
}

- (BOOL)canPreventGestureRecognizer:(UIGestureRecognizer *)preventedGestureRecognizer {
    (void)preventedGestureRecognizer;
    return NO;
}

- (BOOL)canBePreventedByGestureRecognizer:(UIGestureRecognizer *)preventingGestureRecognizer {
    (void)preventingGestureRecognizer;
    return NO;
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self reportFinishedTouches:touches event:event];
}

- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [self reportFinishedTouches:touches event:event];
}

- (void)reportFinishedTouches:(NSSet<UITouch *> *)touches event:(UIEvent *)event {
    for (UITouch *touch in touches) {
        if (self.touchFinishedHandler) self.touchFinishedHandler(touch);
    }
    for (UITouch *touch in [event touchesForGestureRecognizer:self]) {
        if (touch.phase != UITouchPhaseEnded && touch.phase != UITouchPhaseCancelled) return;
    }
    self.state = UIGestureRecognizerStateFailed;
}

@end

#pragma mark - Live game runtime

@interface KGTLiveGameRuntime : NSObject <UIGestureRecognizerDelegate>
@property (nonatomic, weak) UIWindow *hostWindow;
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
@property (nonatomic, weak) KGTGameMenuViewController *menuController;
@property (nonatomic, strong) KGTVisionOCRAdapter *ocrAdapter;
@property (nonatomic, strong) KGTTranslationService *translationService;
@property (nonatomic, strong) NSTimer *captureTimer;
@property (nonatomic) CGRect scanNormalizedRect;
@property (nonatomic) CGRect translationNormalizedRect;
@property (nonatomic) BOOL locked;
@property (nonatomic) BOOL scanning;
@property (nonatomic) BOOL ocrInFlight;
@property (nonatomic) BOOL translationInFlight;
@property (nonatomic) NSUInteger translationRequestSequence;
@property (nonatomic) NSUInteger activeTranslationRequestSequence;
@property (nonatomic) NSUInteger glassLevel;
@property (nonatomic, copy) NSString *lastRecognizedText;
@property (nonatomic, copy) NSString *pendingText;
@property (nonatomic, copy) NSString *ocrStatusText;
@property (nonatomic, copy) NSString *lastTranslationText;
@property (nonatomic, copy) NSString *lastTranslationError;
@property (nonatomic, copy) NSString *lastFrameGeometryDiagnostic;
@property (nonatomic) KGTTranslationMode translationMode;
@property (nonatomic, strong) NSMutableArray<NSString *> *diagnosticEntries;
@property (nonatomic, copy) NSString *lastOCRCandidateNormalized;
@property (nonatomic) NSUInteger ocrCandidateStableCount;
@property (nonatomic) BOOL hasDispatchedEarlyDraftForCurrentStabilityWindow;
@property (nonatomic, strong) KGTTouchProbeRecognizer *touchProbe;
@property (nonatomic, strong) NSMutableArray<NSString *> *probeEntries;
- (CGRect)normalizedRectForFrame:(CGRect)frame;
- (CGRect)clampedFrame:(CGRect)frame;
- (void)recordFrameGeometryDiagnostic;
- (void)recordDiagnostic:(NSString *)event;
- (NSString *)diagnosticLogText;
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
        // Default scan box follows the bottom dialogue panel from the tested game layout.
        _scanNormalizedRect = CGRectMake(0.08, 0.70, 0.84, 0.29);
        _translationNormalizedRect = CGRectMake(0.03, 0.68, 0.66, 0.26);
        _lastRecognizedText = @"";
        _pendingText = @"";
        _ocrStatusText = @"Đang khởi tạo bộ quét";
        _lastTranslationText = @"";
        _lastTranslationError = @"";
        _translationMode = KGTTranslationModeQuick;
        _diagnosticEntries = [NSMutableArray array];
        _probeEntries = [NSMutableArray array];
        _scanning = YES;
    }
    return self;
}

- (BOOL)attachToHostWindow:(UIWindow *)hostWindow {
    if (!NSThread.isMainThread || !hostWindow || !hostWindow.rootViewController) return NO;
    if (self.rootView.superview && self.hostWindow == hostWindow) return YES;
    if (self.rootView.superview) [self detach];

    // Place Kyo inside the game's own controller hierarchy. Empty overlay areas
    // return nil from hitTest, allowing UIKit to continue to the game's sibling
    // controls in the same UIWindow instead of relying on cross-window routing.
    UIViewController *parentController = hostWindow.rootViewController;
    while (parentController.presentedViewController) {
        parentController = parentController.presentedViewController;
    }
    UIView *parentView = parentController.view;
    if (!parentView) return NO;

    self.hostWindow = hostWindow;
    KGTOverlayRootViewController *rootController = [[KGTOverlayRootViewController alloc] init];
    rootController.hostWindow = hostWindow;
    self.rootController = rootController;

    self.rootView = [[KGTLiveOverlayRootView alloc] initWithFrame:parentView.bounds];
    self.rootView.backgroundColor = UIColor.clearColor;
    self.rootView.opaque = NO;
    self.rootView.userInteractionEnabled = YES;
    self.rootView.multipleTouchEnabled = YES;
    self.rootView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    rootController.view = self.rootView;

    __weak typeof(self) weakRuntime = self;
    self.rootView.touchDiagnosticHandler = ^(NSString *entry) {
        [weakRuntime recordDiagnostic:entry];
    };
    rootController.layoutHandler = ^(__unused CGSize size) {
        KGTLiveGameRuntime *runtime = weakRuntime;
        if (!runtime || !runtime.hostWindow || !runtime.rootView) return;
        UIViewController *parent = runtime.rootController.parentViewController;
        UIView *container = parent.viewIfLoaded;
        if (!container) return;
        if (!CGRectEqualToRect(runtime.rootView.frame, container.bounds)) {
            runtime.rootView.frame = container.bounds;
        }
        [runtime updateFrameLayout];
    };

    [parentController addChildViewController:rootController];
    [parentView addSubview:rootController.view];
    [rootController didMoveToParentViewController:parentController];

    [self recordDiagnostic:[NSString stringWithFormat:
        @"overlay.attach.hierarchy window=%@ level=%.0f key=%d parent=%@ parentWindowMatch=%d rootWindowMatch=%d parentBounds=%.0fx%.0f rootFrame=%.0fx%.0f childAttached=%d",
        NSStringFromClass(hostWindow.class), hostWindow.windowLevel,
        hostWindow.isKeyWindow ? 1 : 0,
        NSStringFromClass(parentView.class),
        parentView.window == hostWindow ? 1 : 0,
        self.rootView.window == hostWindow ? 1 : 0,
        parentView.bounds.size.width, parentView.bounds.size.height,
        self.rootView.frame.size.width, self.rootView.frame.size.height,
        rootController.parentViewController == parentController ? 1 : 0]];

    [self buildOverlay];
    [self updateFrameLayout];
    [self setLocked:NO];
    [self installTouchProbeOnWindow:hostWindow];
    [self recordDiagnostic:@"overlay.attach.success routing=same-window pointInside=interactive-only probe=window-passive"];
    [self startCaptureTimer];
    return YES;
}


- (void)installTouchProbeOnWindow:(UIWindow *)window {
    [self.touchProbe.view removeGestureRecognizer:self.touchProbe];
    KGTTouchProbeRecognizer *probe = [[KGTTouchProbeRecognizer alloc] init];
    __weak typeof(self) weakSelf = self;
    probe.touchFinishedHandler = ^(UITouch *touch) {
        [weakSelf recordProbedTouch:touch];
    };
    [window addGestureRecognizer:probe];
    self.touchProbe = probe;
}

// One line per finished touch, saying which view UIKit actually routed it to.
// Kept in its own ring so gameplay taps cannot push the attach lines out.
- (void)recordProbedTouch:(UITouch *)touch {
    KGTLiveOverlayRootView *overlay = self.rootView;
    UIView *view = touch.view;
    // A full-screen Kyo screen takes the overlay off the window; skip those touches.
    if (!overlay.window || [overlay isInsideInteractiveModal:view]) return;

    NSMutableArray<NSString *> *recognized = [NSMutableArray array];
    for (UIGestureRecognizer *recognizer in touch.gestureRecognizers) {
        UIGestureRecognizerState state = recognizer.state;
        if (recognizer == self.touchProbe ||
            (state != UIGestureRecognizerStateBegan && state != UIGestureRecognizerStateChanged &&
             state != UIGestureRecognizerStateEnded)) continue;
        [recognized addObject:[NSString stringWithFormat:@"%@ (cancels=%d)",
            NSStringFromClass(recognizer.class), recognizer.cancelsTouchesInView ? 1 : 0]];
    }

    CGPoint point = [touch locationInView:overlay];
    NSString *corner = @"";
    if ([view isKindOfClass:KGTResizeHandleView.class]) {
        NSInteger tag = MIN(4, MAX(0, view.tag));
        corner = @[@"unknown", @"topLeft", @"topRight", @"bottomLeft", @"bottomRight"][tag];
    }
    [self.probeEntries addObject:[NSString stringWithFormat:
        @"probe.touch owner=%@ phase=%@ t=%.1f x=%.0f y=%.0f corner=%@ view=%@ recognized=%@",
        view && [view isDescendantOfView:overlay] ? @"kyo" : @"game",
        touch.phase == UITouchPhaseCancelled ? @"cancelled" : @"ended",
        touch.timestamp, point.x, point.y, corner,
        [overlay diagnosticChainForView:view],
        recognized.count > 0 ? [recognized componentsJoinedByString:@","] : @"none"]];
    if (self.probeEntries.count > 30) [self.probeEntries removeObjectAtIndex:0];
}

- (void)buildOverlay {
    KGTLiveRegionFrameView *scan = [[KGTLiveRegionFrameView alloc] initWithFrame:CGRectZero];
    scan.caption = @"";
    scan.accessibilityLabel = @"Vùng quét văn bản";
    scan.layer.cornerRadius = 8;
    scan.clipsToBounds = NO;
    scan.userInteractionEnabled = YES;
    scan.showsHandles = YES;
    [self.rootView addSubview:scan];
    self.scanFrame = scan;

    KGTLiveTranslationFrameView *translation = [[KGTLiveTranslationFrameView alloc] initWithFrame:CGRectZero];
    [self.rootView addSubview:translation];
    self.translationFrame = translation;

    // Scan and translated output are independent regions. Each can be moved and
    // resized without changing the position or size of the other.
    for (UIView *handle in @[scan.topLeftHandle, scan.topRightHandle, scan.bottomLeftHandle, scan.bottomRightHandle]) {
        [self installResizeGestureOnHandle:handle corner:handle.tag];
    }
    [self installMoveGestureOnHandle:scan.moveHandle];
    for (UIView *handle in @[translation.topLeftHandle, translation.topRightHandle, translation.bottomLeftHandle, translation.bottomRightHandle]) {
        [self installResizeGestureOnHandle:handle corner:handle.tag];
    }
    [self installMoveGestureOnHandle:translation.moveHandle];
    [self.rootView bringSubviewToFront:scan];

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
    if (!self.rootView || !self.scanFrame || !self.translationFrame) return;
    CGRect bounds = self.rootView.bounds;
    CGRect scanRect = CGRectMake(self.scanNormalizedRect.origin.x * bounds.size.width,
                                 self.scanNormalizedRect.origin.y * bounds.size.height,
                                 self.scanNormalizedRect.size.width * bounds.size.width,
                                 self.scanNormalizedRect.size.height * bounds.size.height);
    CGRect translationRect = CGRectMake(self.translationNormalizedRect.origin.x * bounds.size.width,
                                         self.translationNormalizedRect.origin.y * bounds.size.height,
                                         self.translationNormalizedRect.size.width * bounds.size.width,
                                         self.translationNormalizedRect.size.height * bounds.size.height);
    self.scanFrame.frame = [self clampedFrame:scanRect];
    self.translationFrame.frame = [self clampedFrame:translationRect];
    self.scanNormalizedRect = [self normalizedRectForFrame:self.scanFrame.frame];
    self.translationNormalizedRect = [self normalizedRectForFrame:self.translationFrame.frame];
    [self recordFrameGeometryDiagnostic];

    CGFloat barWidth = MIN(480.0, MAX(270.0, bounds.size.width - 20.0));
    CGFloat barHeight = 46.0;
    self.toolbar.frame = CGRectMake((bounds.size.width - barWidth) / 2.0,
                                    MAX(8.0, self.rootView.safeAreaInsets.top + 7.0),
                                    barWidth, barHeight);
    self.unlockBubble.frame = CGRectMake(MAX(12.0, bounds.size.width - 70.0),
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
    frame.size.width = MIN(bounds.size.width, MAX(88.0, frame.size.width));
    frame.size.height = MIN(bounds.size.height, MAX(52.0, frame.size.height));
    frame.origin.x = MIN(MAX(0.0, frame.origin.x), MAX(0.0, bounds.size.width - frame.size.width));
    frame.origin.y = MIN(MAX(0.0, frame.origin.y), MAX(0.0, bounds.size.height - frame.size.height));
    return frame;
}

- (void)recordFrameGeometryDiagnostic {
    if (!self.hostWindow || !self.scanFrame || !self.translationFrame || !self.rootView) return;
    CGRect rootHost = [self.rootView convertRect:self.rootView.bounds toView:self.hostWindow];
    CGRect scanHost = [self.scanFrame convertRect:self.scanFrame.bounds toView:self.hostWindow];
    CGRect translationHost = [self.translationFrame convertRect:self.translationFrame.bounds toView:self.hostWindow];
    NSString *signature = [NSString stringWithFormat:
        @"root=%.1f,%.1f,%.1f,%.1f scan=%.1f,%.1f,%.1f,%.1f translation=%.1f,%.1f,%.1f,%.1f host=%.1f,%.1f",
        rootHost.origin.x, rootHost.origin.y, rootHost.size.width, rootHost.size.height,
        scanHost.origin.x, scanHost.origin.y, scanHost.size.width, scanHost.size.height,
        translationHost.origin.x, translationHost.origin.y,
        translationHost.size.width, translationHost.size.height,
        self.hostWindow.bounds.size.width, self.hostWindow.bounds.size.height];
    if (![signature isEqualToString:self.lastFrameGeometryDiagnostic]) {
        self.lastFrameGeometryDiagnostic = signature;
        [self recordDiagnostic:[@"frame.geometry " stringByAppendingString:signature]];
    }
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
    if (frameView != self.scanFrame && frameView != self.translationFrame) return;

    if (gesture.state == UIGestureRecognizerStateBegan) {
        [self.rootView bringSubviewToFront:frameView];
        return;
    }
    if (gesture.state != UIGestureRecognizerStateChanged) return;

    CGPoint delta = [gesture translationInView:self.rootView];
    CGRect frame = frameView.frame;
    CGRect bounds = self.rootView.bounds;
    CGFloat left = CGRectGetMinX(frame), right = CGRectGetMaxX(frame);
    CGFloat top = CGRectGetMinY(frame), bottom = CGRectGetMaxY(frame);
    CGFloat minWidth = 88.0, minHeight = 52.0;

    // 1=top-left, 2=top-right, 3=bottom-left, 4=bottom-right.
    // Keep the opposite corner fixed: the handle always tracks the finger.
    switch (gesture.view.tag) {
        case 1:
            left = MIN(right - minWidth, MAX(0.0, left + delta.x));
            top = MIN(bottom - minHeight, MAX(0.0, top + delta.y));
            break;
        case 2:
            right = MAX(left + minWidth, MIN(bounds.size.width, right + delta.x));
            top = MIN(bottom - minHeight, MAX(0.0, top + delta.y));
            break;
        case 3:
            left = MIN(right - minWidth, MAX(0.0, left + delta.x));
            bottom = MAX(top + minHeight, MIN(bounds.size.height, bottom + delta.y));
            break;
        case 4:
            right = MAX(left + minWidth, MIN(bounds.size.width, right + delta.x));
            bottom = MAX(top + minHeight, MIN(bounds.size.height, bottom + delta.y));
            break;
        default:
            return;
    }

    frameView.frame = [self clampedFrame:CGRectMake(left, top, right - left, bottom - top)];
    [gesture setTranslation:CGPointZero inView:self.rootView];
    CGRect normalized = [self normalizedRectForFrame:frameView.frame];
    if (frameView == self.scanFrame) self.scanNormalizedRect = normalized;
    else self.translationNormalizedRect = normalized;

    NSString *region = frameView == self.scanFrame ? @"scan" : @"translation";
    NSString *corner = @[@"", @"topLeft", @"topRight", @"bottomLeft", @"bottomRight"][gesture.view.tag];
    [self recordDiagnostic:[NSString stringWithFormat:
        @"frame.resize region=%@ corner=%@ x=%.3f y=%.3f w=%.3f h=%.3f",
        region, corner, normalized.origin.x, normalized.origin.y,
        normalized.size.width, normalized.size.height]];
    [self recordFrameGeometryDiagnostic];
}

- (void)installMoveGestureOnHandle:(UIView *)handle {
    if (!handle) return;
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc]
        initWithTarget:self action:@selector(handleFrameMove:)];
    pan.minimumNumberOfTouches = 1;
    pan.maximumNumberOfTouches = 1;
    pan.cancelsTouchesInView = NO;
    pan.delegate = self;
    [handle addGestureRecognizer:pan];
}

- (void)handleFrameMove:(UIPanGestureRecognizer *)gesture {
    if (self.locked || !gesture.view) return;
    UIView *frameView = gesture.view.superview;
    if (frameView != self.scanFrame && frameView != self.translationFrame) return;

    if (gesture.state == UIGestureRecognizerStateBegan) {
        [self.rootView bringSubviewToFront:frameView];
        [self recordDiagnostic:[NSString stringWithFormat:@"frame.move.begin region=%@",
            frameView == self.scanFrame ? @"scan" : @"translation"]];
        return;
    }
    if (gesture.state != UIGestureRecognizerStateChanged) return;

    CGPoint delta = [gesture translationInView:self.rootView];
    if (fabs(delta.x) < 0.01 && fabs(delta.y) < 0.01) return;
    CGRect frame = frameView.frame;
    frame.origin.x += delta.x;
    frame.origin.y += delta.y;
    frameView.frame = [self clampedFrame:frame];
    [gesture setTranslation:CGPointZero inView:self.rootView];

    CGRect normalized = [self normalizedRectForFrame:frameView.frame];
    if (frameView == self.scanFrame) self.scanNormalizedRect = normalized;
    else self.translationNormalizedRect = normalized;

    [self recordDiagnostic:[NSString stringWithFormat:
        @"frame.move region=%@ x=%.3f y=%.3f w=%.3f h=%.3f",
        frameView == self.scanFrame ? @"scan" : @"translation",
        normalized.origin.x, normalized.origin.y,
        normalized.size.width, normalized.size.height]];
    [self recordFrameGeometryDiagnostic];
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
    self.scanNormalizedRect = CGRectMake(0.08, 0.70, 0.84, 0.29);
    self.translationNormalizedRect = CGRectMake(0.03, 0.68, 0.66, 0.26);
    [self updateFrameLayout];
}

- (void)dismissCurrentMenuAndPerform:(dispatch_block_t)action {
    UIViewController *presented = self.rootController.presentedViewController;
    if (presented) {
        [presented dismissViewControllerAnimated:YES completion:^{
            if (action) action();
        }];
    } else if (action) {
        action();
    }
}

- (void)openMainMenu {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self openMainMenu]; });
        return;
    }
    NSString *recognized = self.lastRecognizedText.length > 0
        ? self.lastRecognizedText : @"Chưa nhận được chữ trong vùng quét.";
    NSString *translated = self.lastTranslationText.length > 0
        ? self.lastTranslationText : @"Chưa có bản dịch.";
    NSString *modeName = self.translationMode == KGTTranslationModeAIContext
        ? @"AI ngữ cảnh" : (self.translationMode == KGTTranslationModeHybrid ? @"Kết hợp" : @"Dịch nhanh");

    KGTGameMenuViewController *menu = [[KGTGameMenuViewController alloc]
        initWithScanState:self.scanning ? @"Đang bật" : @"Đang tạm dừng"
        ocrStatus:self.ocrStatusText ?: @"Đang chờ"
        recognizedText:recognized
        translatedText:translated
        translationErrorText:self.lastTranslationError ?: @""
        translationMode:modeName
        isScanning:self.scanning];

    __weak typeof(self) weakSelf = self;
    self.menuController = menu;
    menu.openAPIHandler = ^{ [weakSelf openAPIManager]; };
    menu.openAIContextHandler = ^{ [weakSelf presentAIContextEditor]; };
    menu.diagnosticsTextHandler = ^NSString * _Nullable {
        return [weakSelf diagnosticLogText];
    };
    menu.toggleScanningHandler = ^{
        [weakSelf dismissCurrentMenuAndPerform:^{ [weakSelf toggleScanning]; }];
    };
    menu.rescanHandler = ^{
        [weakSelf dismissCurrentMenuAndPerform:^{ [weakSelf captureAndRecognize]; }];
    };
    menu.resetFramesHandler = ^{
        [weakSelf dismissCurrentMenuAndPerform:^{ [weakSelf resetRegionFrames]; }];
    };
    menu.chooseModeHandler = ^{
        [weakSelf dismissCurrentMenuAndPerform:^{ [weakSelf showTranslationModePicker]; }];
    };

    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:menu];
    navigation.modalPresentationStyle = UIModalPresentationFullScreen;
    self.rootView.interactiveModalView = navigation.view;
    [self.rootController presentViewController:navigation animated:YES completion:nil];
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

- (NSString *)currentTranslationModeName {
    return self.translationMode == KGTTranslationModeAIContext
        ? @"AI ngữ cảnh" : (self.translationMode == KGTTranslationModeHybrid ? @"Kết hợp" : @"Dịch nhanh");
}

- (void)refreshMenuDiagnostics {
    KGTGameMenuViewController *menu = self.menuController;
    if (!menu || !menu.isViewLoaded) return;
    NSString *recognized = self.lastRecognizedText.length > 0 ? self.lastRecognizedText : @"Chưa nhận được chữ trong vùng quét.";
    NSString *translated = self.lastTranslationText.length > 0 ? self.lastTranslationText : @"Chưa có bản dịch.";
    [menu updateLiveStateWithScanState:self.scanning ? @"Đang bật" : @"Đang tạm dừng"
                             ocrStatus:self.ocrStatusText ?: @"Đang chờ"
                        recognizedText:recognized
                         translatedText:translated
                   translationErrorText:self.lastTranslationError ?: @""
                       translationMode:[self currentTranslationModeName]
                           isScanning:self.scanning];
}

- (void)updateOCRStatus:(NSString *)status {
    self.ocrStatusText = status.length > 0 ? [status copy] : @"Đang chờ";
    [self refreshMenuDiagnostics];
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
            NSString *modeKey = weakSelf.translationMode == KGTTranslationModeAIContext
                ? @"ai_context" : (weakSelf.translationMode == KGTTranslationModeHybrid ? @"hybrid" : @"quick");
            [weakSelf recordDiagnostic:[NSString stringWithFormat:@"translation.mode.selected=%@", modeKey]];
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
    // The two independently positioned frames are kept out of the OCR crop.
    // No overlay visibility changes are needed, so the game UI never flashes
    // during the recurring OCR capture.
    BOOL rendered = [host drawViewHierarchyInRect:host.bounds afterScreenUpdates:YES];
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

- (NSString *)normalizedOCRComparisonKey:(NSString *)text {
    NSString *folded = [[text lowercaseString] stringByFoldingWithOptions:NSDiacriticInsensitiveSearch
                                                                    locale:[NSLocale localeWithLocaleIdentifier:@"en_US_POSIX"]];
    NSArray<NSString *> *parts = [folded componentsSeparatedByCharactersInSet:
        [[NSCharacterSet alphanumericCharacterSet] invertedSet]];
    return [parts componentsJoinedByString:@""];
}

- (void)captureAndRecognize {
    if (!self.scanning || self.ocrInFlight || !self.hostWindow ||
        UIApplication.sharedApplication.applicationState != UIApplicationStateActive) return;
    [self updateOCRStatus:@"Đang quét vùng đã chọn…"];

    // Snapshot the original game scene, excluding Kyo's in-window overlay.
    // This prevents the translated text from being fed back into the OCR loop.
    UIImage *snapshot = [self snapshotOfHostWindow];
    if (!snapshot) {
        [self recordDiagnostic:@"ocr.snapshot.failed"];
        [self updateOCRStatus:@"Không lấy được khung hình từ cửa sổ game"];
        return;
    }

    // Convert the independently placed scan frame through UIKit's hierarchy
    // into host-window coordinates; the output frame has its own geometry.
    CGRect sourceRect = [self.scanFrame convertRect:self.scanFrame.bounds toView:self.hostWindow];
    UIImage *crop = [self cropImage:snapshot toHostRect:sourceRect];
    if (!crop) return;

    self.ocrInFlight = YES;
    __weak typeof(self) weakSelf = self;
    [self.ocrAdapter recognizeTextInImage:crop preferredLanguages:nil completion:^(NSArray<KGTRecognizedText *> * _Nullable results, NSError * _Nullable error) {
        typeof(self) strongSelf = weakSelf;
        if (!strongSelf) return;
        strongSelf.ocrInFlight = NO;
        if (error) {
            [strongSelf recordDiagnostic:[NSString stringWithFormat:@"ocr.failed domain=%@ code=%ld",
                error.domain ?: @"unknown", (long)error.code]];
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
        CGFloat confidenceTotal = 0.0;
        NSUInteger acceptedLineCount = 0;
        for (KGTRecognizedText *item in ordered) {
            if (item.confidence < 0.30) continue;
            NSString *line = [item.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
            if (line.length < 2) continue;
            [lines addObject:line];
            confidenceTotal += item.confidence;
            acceptedLineCount += 1;
        }
        NSString *text = [lines componentsJoinedByString:@"\n"];
        if (text.length == 0) {
            strongSelf.lastOCRCandidateNormalized = @"";
            strongSelf.ocrCandidateStableCount = 0;
            strongSelf.lastRecognizedText = @"";
            [strongSelf recordDiagnostic:@"ocr.completed chars=0 accepted_lines=0"];
            [strongSelf updateOCRStatus:@"Chưa phát hiện chữ rõ trong vùng quét"];
            return;
        }

        NSString *comparisonKey = [strongSelf normalizedOCRComparisonKey:text];
        if (comparisonKey.length == 0) {
            strongSelf.lastOCRCandidateNormalized = @"";
            strongSelf.ocrCandidateStableCount = 0;
            [strongSelf updateOCRStatus:@"Đang chờ văn bản rõ hơn…"];
            return;
        }
        if ([comparisonKey isEqualToString:strongSelf.lastOCRCandidateNormalized]) {
            strongSelf.ocrCandidateStableCount = MIN(2, strongSelf.ocrCandidateStableCount + 1);
        } else {
            strongSelf.lastOCRCandidateNormalized = comparisonKey;
            strongSelf.ocrCandidateStableCount = 1;
        }

        CGFloat averageConfidence = acceptedLineCount > 0
            ? confidenceTotal / (CGFloat)acceptedLineCount : 0.0;
        if (strongSelf.ocrCandidateStableCount < 2) {
            [strongSelf recordDiagnostic:[NSString stringWithFormat:
                @"ocr.candidate chars=%lu lines=%lu confidence=%.2f stable=%lu/2",
                (unsigned long)text.length, (unsigned long)acceptedLineCount,
                averageConfidence, (unsigned long)strongSelf.ocrCandidateStableCount]];

            NSString *lastAcceptedKey = [strongSelf normalizedOCRComparisonKey:strongSelf.lastRecognizedText ?: @""];
            BOOL isNewCandidate = comparisonKey.length > 0 && ![comparisonKey isEqualToString:lastAcceptedKey];
            BOOL canDispatchEarlyDraft = strongSelf.ocrCandidateStableCount == 1 &&
                averageConfidence >= 0.90 && text.length >= 12 &&
                isNewCandidate && !strongSelf.translationInFlight &&
                !strongSelf.hasDispatchedEarlyDraftForCurrentStabilityWindow &&
                strongSelf.translationMode != KGTTranslationModeAIContext;

            if (canDispatchEarlyDraft) {
                strongSelf.lastRecognizedText = text;
                strongSelf.hasDispatchedEarlyDraftForCurrentStabilityWindow = YES;
                [strongSelf recordDiagnostic:[NSString stringWithFormat:
                    @"ocr.draft.accepted chars=%lu confidence=%.2f policy=first_high_confidence_candidate",
                    (unsigned long)text.length, averageConfidence]];
                [strongSelf updateOCRStatus:@"Chữ rõ · đang dịch bản nháp sớm…"];
                [strongSelf translateChangedText:text];
            } else {
                [strongSelf updateOCRStatus:@"Đã thấy chữ · đang xác nhận độ ổn định…"];
            }
            return;
        }

        NSString *lastAcceptedKey = [strongSelf normalizedOCRComparisonKey:strongSelf.lastRecognizedText ?: @""];
        if ([comparisonKey isEqualToString:lastAcceptedKey]) {
            strongSelf.hasDispatchedEarlyDraftForCurrentStabilityWindow = NO;
            [strongSelf recordDiagnostic:[NSString stringWithFormat:
                @"ocr.stable chars=%lu confidence=%.2f stable=2/2",
                (unsigned long)text.length, averageConfidence]];
            if (!strongSelf.translationInFlight && strongSelf.lastTranslationError.length == 0) {
                [strongSelf.translationFrame setTranslationStatus:@"Đã xác nhận · nội dung ổn định"];
            }
            [strongSelf updateOCRStatus:@"Đang hoạt động · nội dung chưa thay đổi"];
            return;
        }

        strongSelf.lastRecognizedText = text;
        [strongSelf recordDiagnostic:[NSString stringWithFormat:
            @"ocr.completed chars=%lu lines=%lu confidence=%.2f stable=2/2",
            (unsigned long)text.length, (unsigned long)acceptedLineCount, averageConfidence]];
        [strongSelf updateOCRStatus:@"Đã xác nhận chữ · đang dịch…"];
        [strongSelf translateChangedText:text];
    }];
}

- (void)translateChangedText:(NSString *)text {
    if (text.length == 0) return;

    if (self.translationInFlight) {
        // Keep one request alive while an AI refinement or Apple language
        // preparation is running. OCR can fluctuate briefly between frames;
        // cancelling every in-flight request starves slower providers and can
        // repeatedly tear down Apple's language-download UI. Retain only the
        // newest stable OCR text and start it after the active request finishes.
        self.pendingText = [text copy];
        NSString *modeKey = self.translationMode == KGTTranslationModeAIContext
            ? @"ai_context" : (self.translationMode == KGTTranslationModeHybrid ? @"hybrid" : @"quick");
        [self recordDiagnostic:[NSString stringWithFormat:
            @"translation.queued after=T%04lu mode=%@ chars=%lu policy=latest_after_current",
            (unsigned long)self.activeTranslationRequestSequence,
            modeKey, (unsigned long)text.length]];
        [self.translationFrame setTranslationStatus:self.lastTranslationText.length > 0
            ? @"Bản dịch cũ · đang chờ xử lý đoạn mới…"
            : @"Đang hoàn tất lượt dịch trước…"];
        return;
    }

    self.pendingText = @"";
    [self.translationFrame setTranslationStatus:self.lastTranslationText.length > 0
        ? @"Bản dịch cũ · đang cập nhật nội dung mới…"
        : @"Đang dịch…"];
    self.translationInFlight = YES;
    NSUInteger requestSequence = ++self.translationRequestSequence;
    self.activeTranslationRequestSequence = requestSequence;
    NSTimeInterval requestStartedAt = NSProcessInfo.processInfo.systemUptime;
    NSString *requestID = [NSString stringWithFormat:@"T%04lu", (unsigned long)requestSequence];
    KGTTranslationMode requestedMode = self.translationMode;
    NSString *modeKey = requestedMode == KGTTranslationModeAIContext
        ? @"ai_context" : (requestedMode == KGTTranslationModeHybrid ? @"hybrid" : @"quick");
    [self recordDiagnostic:[NSString stringWithFormat:
        @"translation.started request=%@ mode=%@ chars=%lu",
        requestID, modeKey, (unsigned long)text.length]];

    __weak typeof(self) weakSelf = self;
    [self.translationService translateText:text
                             sourceLanguage:nil
                             targetLanguage:@"vi"
                                       mode:requestedMode
                                 completion:^(NSString * _Nullable translatedText, BOOL isFinal, NSError * _Nullable error) {
        typeof(self) strongSelf = weakSelf;
        if (!strongSelf) return;

        BOOL ownsActiveSlot = strongSelf.activeTranslationRequestSequence == requestSequence;
        BOOL isCurrentText = [text isEqualToString:strongSelf.lastRecognizedText];
        NSTimeInterval elapsedMs = MAX(0.0,
            (NSProcessInfo.processInfo.systemUptime - requestStartedAt) * 1000.0);

        if (ownsActiveSlot && isCurrentText) {
            if (translatedText.length > 0) {
                [strongSelf recordDiagnostic:[NSString stringWithFormat:
                    @"translation.%@ request=%@ mode=%@ chars=%lu elapsed_ms=%.0f",
                    isFinal ? @"succeeded" : @"partial", requestID, modeKey,
                    (unsigned long)translatedText.length, elapsedMs]];
                [strongSelf.translationFrame setTranslation:translatedText];
                [strongSelf.translationFrame setTranslationStatus:isFinal
                    ? @"Đã cập nhật bản dịch"
                    : @"Bản nháp · đang hoàn thiện…"];
                strongSelf.lastTranslationText = [translatedText copy];
                strongSelf.lastTranslationError = @"";
                [strongSelf refreshMenuDiagnostics];
            } else if (isFinal) {
                NSString *engine = [error.userInfo[@"KGTTranslationEngine"] isKindOfClass:NSString.class]
                    ? error.userInfo[@"KGTTranslationEngine"] : @"unknown";
                NSString *category = [error.userInfo[@"KGTErrorCategory"] isKindOfClass:NSString.class]
                    ? error.userInfo[@"KGTErrorCategory"] : @"provider_error";
                // Keep only language identifiers in diagnostics; never include OCR text.
                NSString *sourceHint = [error.userInfo[@"KGTSourceLanguage"] isKindOfClass:NSString.class]
                    ? error.userInfo[@"KGTSourceLanguage"] : @"";
                NSString *targetHint = [error.userInfo[@"KGTTargetLanguage"] isKindOfClass:NSString.class]
                    ? error.userInfo[@"KGTTargetLanguage"] : @"";
                NSString *languagePair = (sourceHint.length > 0 && targetHint.length > 0)
                    ? [NSString stringWithFormat:@" language_pair=%@->%@", sourceHint, targetHint]
                    : @"";
                [strongSelf recordDiagnostic:[NSString stringWithFormat:
                    @"translation.failed request=%@ mode=%@ engine=%@ reason=%@ domain=%@ code=%ld%@ elapsed_ms=%.0f",
                    requestID, modeKey, engine, category, error.domain ?: @"unknown", (long)error.code,
                    languagePair, elapsedMs]];

                NSDictionary<NSString *, NSString *> *reasonLabels = @{
                    @"unsupported_pair": @"cặp ngôn ngữ chưa hỗ trợ",
                    @"model_not_ready": @"gói ngôn ngữ chưa sẵn sàng",
                    @"session_failed": @"phiên dịch gặp lỗi",
                    @"timeout": @"hết thời gian chờ",
                    @"engine_unavailable": @"bộ dịch không khả dụng",
                    @"host_unavailable": @"không thể khởi tạo bộ dịch",
                    @"network_error": @"lỗi mạng",
                    @"provider_error": @"lỗi nhà cung cấp",
                    @"service_unavailable": @"Gemini đang quá tải tạm thời",
                    @"rate_limited": @"nhà cung cấp giới hạn tần suất",
                    @"configuration_missing": @"chưa cấu hình AI ngữ cảnh",
                    @"invalid_request": @"yêu cầu dịch không hợp lệ"
                };
                NSString *reasonLabel = reasonLabels[category] ?: @"dịch thất bại";
                NSString *sourceHint = [error.userInfo[@"KGTSourceLanguage"] isKindOfClass:NSString.class]
                    ? error.userInfo[@"KGTSourceLanguage"] : @"";
                NSString *targetHint = [error.userInfo[@"KGTTargetLanguage"] isKindOfClass:NSString.class]
                    ? error.userInfo[@"KGTTargetLanguage"] : @"";
                NSString *languagePair = (sourceHint.length > 0 && targetHint.length > 0)
                    ? [NSString stringWithFormat:@" language_pair=%@->%@", sourceHint, targetHint]
                    : @"";
                strongSelf.lastTranslationError = [NSString stringWithFormat:@"%@ · %@", reasonLabel, engine];
                NSString *frameStatus = strongSelf.lastTranslationText.length > 0
                    ? [NSString stringWithFormat:@"Bản dịch cũ · bản mới lỗi: %@", reasonLabel]
                    : [NSString stringWithFormat:@"Dịch thất bại · %@", reasonLabel];
                [strongSelf.translationFrame setTranslationStatus:frameStatus];
                if (strongSelf.lastTranslationText.length == 0) {
                    [strongSelf.translationFrame setTranslation:@"Không thể dịch đoạn này."];
                }
                [strongSelf refreshMenuDiagnostics];
                [strongSelf updateOCRStatus:@"OCR đã chạy · Dịch thất bại; xem trạng thái trên khung dịch"];
            }
        } else {
            [strongSelf recordDiagnostic:[NSString stringWithFormat:
                @"translation.stale request=%@ dropped=1 owns=%d current_text=%d final=%d elapsed_ms=%.0f",
                requestID, ownsActiveSlot ? 1 : 0, isCurrentText ? 1 : 0,
                isFinal ? 1 : 0, elapsedMs]];
        }

        // Hybrid mode can emit a Quick draft (final=NO), then a refined result.
        // Only release the slot after the final callback, then launch the
        // newest stable OCR text that arrived while this request was running.
        if (isFinal && ownsActiveSlot) {
            strongSelf.translationInFlight = NO;
            strongSelf.activeTranslationRequestSequence = 0;
            NSString *queuedText = [strongSelf.pendingText copy];
            strongSelf.pendingText = @"";
            if (queuedText.length > 0 && ![queuedText isEqualToString:text] &&
                [queuedText isEqualToString:strongSelf.lastRecognizedText]) {
                [strongSelf recordDiagnostic:[NSString stringWithFormat:
                    @"translation.dequeued after=T%04lu chars=%lu policy=latest_after_current",
                    (unsigned long)requestSequence, (unsigned long)queuedText.length]];
                dispatch_async(dispatch_get_main_queue(), ^{
                    [strongSelf translateChangedText:queuedText];
                });
            }
        }
    }];
}

- (void)recordDiagnostic:(NSString *)event {
    if (event.length == 0) return;
    if (!NSThread.isMainThread) {
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{ [weakSelf recordDiagnostic:event]; });
        return;
    }
    static NSISO8601DateFormatter *formatter;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ formatter = [[NSISO8601DateFormatter alloc] init]; });
    NSString *timestamp = [formatter stringFromDate:NSDate.date] ?: @"time-unknown";
    [self.diagnosticEntries addObject:[NSString stringWithFormat:@"%@ %@", timestamp, event]];
    if (self.diagnosticEntries.count > 120) {
        [self.diagnosticEntries removeObjectsInRange:NSMakeRange(0, self.diagnosticEntries.count - 120)];
    }
}

- (NSString *)diagnosticLogText {
    NSArray<NSString *> *entries = [(self.diagnosticEntries ?: @[])
        arrayByAddingObjectsFromArray:self.probeEntries ?: @[]];
    NSString *body = entries.count > 0 ? [entries componentsJoinedByString:@"\n"] : @"No diagnostic events recorded.";
    return [NSString stringWithFormat:@"Kyo Game Translator diagnostic log\nAPI keys, OCR text and request bodies are not included. Touch log records only hit-test decision, view class and coordinates, plus gesture recognizer class and state.\n%@", body];
}

- (void)detach {
    [self.captureTimer invalidate];
    self.captureTimer = nil;
    [self.touchProbe.view removeGestureRecognizer:self.touchProbe];
    self.touchProbe = nil;
    UIViewController *childController = self.rootController;
    if (childController.parentViewController) {
        [childController willMoveToParentViewController:nil];
        [childController.view removeFromSuperview];
        [childController removeFromParentViewController];
    }
    self.rootView.interactiveToolbar = nil;
    self.rootView.interactiveModalView = nil;
    self.rootView.touchDiagnosticHandler = nil;
    self.rootView = nil;
    self.scanFrame = nil;
    self.translationFrame = nil;
    self.toolbar = nil;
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
    UIWindow *hostWindow = KGTFindForegroundGameWindow();
    if (!hostWindow) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ KGTAttemptToAttach(); });
        return;
    }
    if (runtime.rootView.superview && runtime.hostWindow == hostWindow) return;
    if (runtime.rootView.superview) [runtime detach];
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
