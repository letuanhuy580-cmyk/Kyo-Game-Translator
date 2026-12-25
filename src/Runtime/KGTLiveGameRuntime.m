#import <UIKit/UIKit.h>
#import <UIKit/UIGestureRecognizerSubclass.h>
#import <math.h>
#import "../Capture/KGTVisionOCRAdapter.h"
#import "../Capture/KGTRecognizedText.h"
#import "../Core/KGTTranslationService.h"
#import "../Core/KGTTranslationProvider.h"
#import "../UI/KGTAPIManagerViewController.h"
#import "../UI/KGTContextPromptViewController.h"
#import "../UI/KGTGameMenuViewController.h"

static NSString * const KGTTranslationPlacementDefaultsKey = @"KGTLiveTranslationPlacement";
static NSString * const KGTTranslationAlignmentDefaultsKey = @"KGTLiveTranslationAlignment";
static NSString * const KGTTranslationTextColorDefaultsKey = @"KGTLiveTranslationTextColor";
static NSString * const KGTTranslationFontSizeDefaultsKey = @"KGTLiveTranslationFontSize";
static NSString * const KGTTranslationTextEffectDefaultsKey = @"KGTLiveTranslationTextEffect";

static UIColor *KGTTranslationColorForOption(NSInteger option) {
    switch (option) {
        case 1: return [UIColor colorWithRed:1.0 green:0.82 blue:0.32 alpha:1.0];
        case 2: return [UIColor colorWithRed:0.38 green:0.86 blue:1.0 alpha:1.0];
        case 3: return [UIColor colorWithRed:0.39 green:0.95 blue:0.68 alpha:1.0];
        case 4: return [UIColor colorWithRed:1.0 green:0.53 blue:0.72 alpha:1.0];
        default: return UIColor.whiteColor;
    }
}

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
@property (nonatomic, strong) UIView *topLeftHandle;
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
        _caption = @"";
        self.clipsToBounds = NO;
        self.accessibilityLabel = @"Editable translation region";
        _topLeftHandle = [self newCornerHandle];
        _bottomRightHandle = [self newCornerHandle];
        [self addSubview:_topLeftHandle];
        [self addSubview:_bottomRightHandle];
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
    self.bottomRightHandle.frame = CGRectMake(MAX(0, self.bounds.size.width - 31),
                                               MAX(0, self.bounds.size.height - 31), 30, 30);
    self.moveHandle.frame = CGRectMake(MAX(38, self.bounds.size.width - 64), 5, 54, 18);
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    return hit == self ? nil : hit;
}

- (void)setShowsEditingChrome:(BOOL)value {
    _showsEditingChrome = value;
    self.topLeftHandle.hidden = !value;
    self.bottomRightHandle.hidden = !value;
    self.moveHandle.hidden = !value;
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
@property (nonatomic, strong) KGTMoveHandleView *moveHandle;
@property (nonatomic) BOOL showsEditingChrome;
@property (nonatomic, copy) NSString *currentTranslationText;
@property (nonatomic) NSInteger translationTextColorIndex;
@property (nonatomic) CGFloat translationFontSize;
@property (nonatomic) NSInteger translationTextEffect;
- (void)setOCRStatus:(NSString *)status recognizedText:(NSString *)text;
- (void)setTranslation:(NSString *)text;
- (void)setTranslationTextAlignment:(NSTextAlignment)alignment;
- (void)setTranslationTextStyleColor:(NSInteger)color fontSize:(CGFloat)fontSize effect:(NSInteger)effect;
- (void)applyTranslationTextAppearance;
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

        _topLeftHandle = [[KGTResizeHandleView alloc] initWithFrame:CGRectMake(0, 0, 30, 30)];
        _bottomRightHandle = [[KGTResizeHandleView alloc] initWithFrame:CGRectMake(0, 0, 30, 30)];
        for (UIView *handle in @[_topLeftHandle, _bottomRightHandle]) {
            handle.backgroundColor = [UIColor colorWithRed:0.10 green:0.48 blue:0.78 alpha:0.98];
            handle.layer.cornerRadius = 15.0;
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
        _moveHandle = KGTCreateMoveHandleView();
        [self addSubview:_moveHandle];
        _currentTranslationText = @"Bản dịch sẽ xuất hiện tại đây.";
        _translationTextColorIndex = 0;
        _translationFontSize = 19.0;
        _translationTextEffect = 0;
        [self applyTranslationTextAppearance];
    }
    return self;
}

- (void)layoutSubviews {
    [super layoutSubviews];
    self.topLeftHandle.frame = CGRectMake(1, 1, 30, 30);
    self.bottomRightHandle.frame = CGRectMake(MAX(0, self.bounds.size.width - 31),
                                               MAX(0, self.bounds.size.height - 31), 30, 30);
    self.moveHandle.frame = CGRectMake(MAX(38, self.bounds.size.width - 64), 5, 54, 18);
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
    self.currentTranslationText = text.length > 0 ? [text copy] : @"Chưa có bản dịch.";
    [self applyTranslationTextAppearance];
}

- (void)setTranslationTextAlignment:(NSTextAlignment)alignment {
    self.translationLabel.textAlignment = alignment;
    [self applyTranslationTextAppearance];
}

- (void)setTranslationTextStyleColor:(NSInteger)color fontSize:(CGFloat)fontSize effect:(NSInteger)effect {
    self.translationTextColorIndex = MIN(4, MAX(0, color));
    self.translationFontSize = MIN(32.0, MAX(12.0, fontSize));
    self.translationTextEffect = MIN(4, MAX(0, effect));
    [self applyTranslationTextAppearance];
}

- (void)applyTranslationTextAppearance {
    if (!self.translationLabel) return;
    UIColor *textColor = KGTTranslationColorForOption(self.translationTextColorIndex);
    UIFont *font = [UIFont systemFontOfSize:self.translationFontSize weight:UIFontWeightSemibold];
    NSMutableParagraphStyle *paragraph = [[NSMutableParagraphStyle alloc] init];
    paragraph.alignment = self.translationLabel.textAlignment;
    paragraph.lineBreakMode = NSLineBreakByWordWrapping;
    NSMutableDictionary<NSAttributedStringKey, id> *attributes = [@{
        NSFontAttributeName: font,
        NSForegroundColorAttributeName: textColor,
        NSParagraphStyleAttributeName: paragraph
    } mutableCopy];

    CALayer *textLayer = self.translationLabel.layer;
    textLayer.shadowOffset = CGSizeZero;
    textLayer.shadowRadius = 0.0;
    textLayer.shadowOpacity = 0.0;
    textLayer.shadowColor = UIColor.clearColor.CGColor;
    self.glassView.layer.borderWidth = 0.0;
    self.glassView.layer.borderColor = UIColor.clearColor.CGColor;
    switch (self.translationTextEffect) {
        case 0:
            textLayer.shadowColor = [UIColor colorWithWhite:0 alpha:0.95].CGColor;
            textLayer.shadowOffset = CGSizeMake(0, 1.5);
            textLayer.shadowRadius = 2.2;
            textLayer.shadowOpacity = 0.9;
            break;
        case 1:
            attributes[NSStrokeColorAttributeName] = UIColor.blackColor;
            attributes[NSStrokeWidthAttributeName] = @(-2.2);
            break;
        case 2:
            textLayer.shadowColor = textColor.CGColor;
            textLayer.shadowRadius = 6.0;
            textLayer.shadowOpacity = 0.95;
            break;
        case 3:
            self.glassView.layer.borderWidth = 1.0;
            self.glassView.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.32].CGColor;
            textLayer.shadowColor = [UIColor colorWithWhite:0 alpha:0.75].CGColor;
            textLayer.shadowOffset = CGSizeMake(0, 1);
            textLayer.shadowRadius = 2.0;
            textLayer.shadowOpacity = 0.75;
            break;
        default:
            break;
    }
    self.translationLabel.attributedText = [[NSAttributedString alloc]
        initWithString:self.currentTranslationText ?: @"" attributes:attributes];
}

- (void)setGlassLevel:(NSUInteger)level {
    static const CGFloat alphas[] = {0.62, 0.82, 1.0};
    self.glassView.alpha = alphas[level % 3];
}

- (void)setShowsEditingChrome:(BOOL)value {
    _showsEditingChrome = value;
    self.topLeftHandle.hidden = !value;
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
@property (nonatomic) NSUInteger activeFrameEditGestures;
@property (nonatomic) NSTimeInterval frameEditCooldownUntil;
@property (nonatomic) NSUInteger glassLevel;
@property (nonatomic) NSInteger translationPlacement;
@property (nonatomic) NSInteger translationAlignment;
@property (nonatomic) NSInteger translationTextColor;
@property (nonatomic) CGFloat translationFontSize;
@property (nonatomic) NSInteger translationTextEffect;
@property (nonatomic, copy) NSString *lastRecognizedText;
@property (nonatomic, copy) NSString *pendingText;
@property (nonatomic, copy) NSString *ocrStatusText;
@property (nonatomic, copy) NSString *lastTranslationText;
@property (nonatomic, copy) NSString *lastTranslationError;
@property (nonatomic) KGTTranslationMode translationMode;
@property (nonatomic, strong) NSMutableArray<NSString *> *diagnosticEntries;
@property (nonatomic, copy) NSString *lastOCRCandidateNormalized;
@property (nonatomic) NSUInteger ocrCandidateStableCount;
@property (nonatomic, strong) KGTTouchProbeRecognizer *touchProbe;
@property (nonatomic, strong) NSMutableArray<NSString *> *probeEntries;
- (void)recordDiagnostic:(NSString *)event;
- (NSString *)diagnosticLogText;
- (void)applyTranslationPlacement;
- (NSTextAlignment)textAlignmentForOption:(NSInteger)option;
- (void)applyTranslationLayoutPlacement:(NSInteger)placement alignment:(NSInteger)alignment;
- (void)applyTranslationTextStyleColor:(NSInteger)color fontSize:(CGFloat)fontSize effect:(NSInteger)effect;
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
        NSUserDefaults *layoutDefaults = NSUserDefaults.standardUserDefaults;
        NSNumber *savedPlacement = [layoutDefaults objectForKey:KGTTranslationPlacementDefaultsKey];
        NSNumber *savedAlignment = [layoutDefaults objectForKey:KGTTranslationAlignmentDefaultsKey];
        _translationPlacement = savedPlacement ? MIN(2, MAX(0, savedPlacement.integerValue)) : 2;
        _translationAlignment = savedAlignment ? MIN(2, MAX(0, savedAlignment.integerValue)) : 1;
        NSNumber *savedTextColor = [layoutDefaults objectForKey:KGTTranslationTextColorDefaultsKey];
        NSNumber *savedFontSize = [layoutDefaults objectForKey:KGTTranslationFontSizeDefaultsKey];
        NSNumber *savedTextEffect = [layoutDefaults objectForKey:KGTTranslationTextEffectDefaultsKey];
        _translationTextColor = savedTextColor ? MIN(4, MAX(0, savedTextColor.integerValue)) : 0;
        _translationFontSize = savedFontSize ? MIN(32.0, MAX(12.0, savedFontSize.doubleValue)) : 19.0;
        _translationTextEffect = savedTextEffect ? MIN(4, MAX(0, savedTextEffect.integerValue)) : 0;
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
    [self applyTranslationPlacement];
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
    [self.probeEntries addObject:[NSString stringWithFormat:
        @"probe.touch owner=%@ phase=%@ t=%.1f x=%.0f y=%.0f view=%@ recognized=%@",
        view && [view isDescendantOfView:overlay] ? @"kyo" : @"game",
        touch.phase == UITouchPhaseCancelled ? @"cancelled" : @"ended",
        touch.timestamp, point.x, point.y,
        [overlay diagnosticChainForView:view],
        recognized.count > 0 ? [recognized componentsJoinedByString:@","] : @"none"]];
    if (self.probeEntries.count > 30) [self.probeEntries removeObjectAtIndex:0];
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
    [self.translationFrame setTranslationTextAlignment:[self textAlignmentForOption:self.translationAlignment]];
    [self.translationFrame setTranslationTextStyleColor:self.translationTextColor
                                                fontSize:self.translationFontSize
                                                  effect:self.translationTextEffect];

    [self installResizeGestureOnHandle:scan.topLeftHandle corner:1];
    [self installResizeGestureOnHandle:scan.bottomRightHandle corner:2];
    [self installResizeGestureOnHandle:translation.topLeftHandle corner:1];
    [self installResizeGestureOnHandle:translation.bottomRightHandle corner:2];
    [self installMoveGestureOnHandle:scan.moveHandle];
    [self installMoveGestureOnHandle:translation.moveHandle];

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

- (void)applyTranslationPlacement {
    CGRect bounds = self.rootView.bounds;
    if (bounds.size.width <= 0.0 || bounds.size.height <= 0.0) return;

    CGRect rect = self.translationNormalizedRect;
    CGFloat marginX = MAX(10.0, bounds.size.width * 0.035);
    CGFloat marginY = MAX(10.0, bounds.size.height * 0.04);
    if (self.translationPlacement == 0) {
        rect.origin.x = marginX / bounds.size.width;
        rect.origin.y = marginY / bounds.size.height;
    } else if (self.translationPlacement == 1) {
        rect.origin.x = 1.0 - (marginX / bounds.size.width) - rect.size.width;
        rect.origin.y = marginY / bounds.size.height;
    } else {
        rect.origin.x = (1.0 - rect.size.width) * 0.5;
        rect.origin.y = (1.0 - rect.size.height) * 0.5;
    }
    rect.origin.x = MIN(MAX(0.0, rect.origin.x), MAX(0.0, 1.0 - rect.size.width));
    rect.origin.y = MIN(MAX(0.0, rect.origin.y), MAX(0.0, 1.0 - rect.size.height));
    self.translationNormalizedRect = rect;
    [self updateFrameLayout];
}

- (NSTextAlignment)textAlignmentForOption:(NSInteger)option {
    if (option == 0) return NSTextAlignmentLeft;
    if (option == 2) return NSTextAlignmentRight;
    return NSTextAlignmentCenter;
}

- (void)applyTranslationLayoutPlacement:(NSInteger)placement alignment:(NSInteger)alignment {
    if (!NSThread.isMainThread) {
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf applyTranslationLayoutPlacement:placement alignment:alignment];
        });
        return;
    }
    NSInteger nextPlacement = MIN(2, MAX(0, placement));
    BOOL placementChanged = self.translationPlacement != nextPlacement;
    self.translationPlacement = nextPlacement;
    self.translationAlignment = MIN(2, MAX(0, alignment));
    [NSUserDefaults.standardUserDefaults setInteger:self.translationPlacement forKey:KGTTranslationPlacementDefaultsKey];
    [NSUserDefaults.standardUserDefaults setInteger:self.translationAlignment forKey:KGTTranslationAlignmentDefaultsKey];
    [self.translationFrame setTranslationTextAlignment:[self textAlignmentForOption:self.translationAlignment]];
    // Changing text alignment must not undo a user's manual drag of the box.
    if (placementChanged) [self applyTranslationPlacement];
    [self recordDiagnostic:[NSString stringWithFormat:@"translation.layout placement=%ld alignment=%ld",
        (long)self.translationPlacement, (long)self.translationAlignment]];
}

- (void)applyTranslationTextStyleColor:(NSInteger)color fontSize:(CGFloat)fontSize effect:(NSInteger)effect {
    if (!NSThread.isMainThread) {
        __weak typeof(self) weakSelf = self;
        dispatch_async(dispatch_get_main_queue(), ^{
            [weakSelf applyTranslationTextStyleColor:color fontSize:fontSize effect:effect];
        });
        return;
    }
    self.translationTextColor = MIN(4, MAX(0, color));
    self.translationFontSize = MIN(32.0, MAX(12.0, fontSize));
    self.translationTextEffect = MIN(4, MAX(0, effect));
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setInteger:self.translationTextColor forKey:KGTTranslationTextColorDefaultsKey];
    [defaults setDouble:self.translationFontSize forKey:KGTTranslationFontSizeDefaultsKey];
    [defaults setInteger:self.translationTextEffect forKey:KGTTranslationTextEffectDefaultsKey];
    [self.translationFrame setTranslationTextStyleColor:self.translationTextColor
                                                fontSize:self.translationFontSize
                                                  effect:self.translationTextEffect];
    [self recordDiagnostic:[NSString stringWithFormat:@"translation.style color=%ld size=%.0f effect=%ld",
        (long)self.translationTextColor, self.translationFontSize, (long)self.translationTextEffect]];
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

- (void)beginFrameEditingForRegion:(NSString *)region {
    self.activeFrameEditGestures += 1;
    self.frameEditCooldownUntil = 0.0;
    self.lastOCRCandidateNormalized = @"";
    self.ocrCandidateStableCount = 0;
    [self recordDiagnostic:[NSString stringWithFormat:@"frame.edit.begin region=%@", region]];
}

- (void)endFrameEditingForRegion:(NSString *)region {
    if (self.activeFrameEditGestures > 0) self.activeFrameEditGestures -= 1;
    self.lastOCRCandidateNormalized = @"";
    self.ocrCandidateStableCount = 0;
    if (self.activeFrameEditGestures == 0) {
        // Let the final layout settle before asking Vision to sample it again.
        self.frameEditCooldownUntil = NSProcessInfo.processInfo.systemUptime + 0.85;
    }
    [self recordDiagnostic:[NSString stringWithFormat:@"frame.edit.end region=%@", region]];
}

- (void)handleCornerResize:(UIPanGestureRecognizer *)gesture {
    if (self.locked || !gesture.view.superview) return;
    UIView *frameView = gesture.view.superview;
    if (frameView != self.scanFrame && frameView != self.translationFrame) return;
    NSString *region = frameView == self.scanFrame ? @"scan" : @"translation";
    if (gesture.state == UIGestureRecognizerStateBegan) {
        [self beginFrameEditingForRegion:region];
        [self recordDiagnostic:[NSString stringWithFormat:@"frame.resize.begin region=%@", region]];
        return;
    }
    if (gesture.state == UIGestureRecognizerStateEnded ||
        gesture.state == UIGestureRecognizerStateCancelled ||
        gesture.state == UIGestureRecognizerStateFailed) {
        [self endFrameEditingForRegion:region];
        return;
    }
    if (gesture.state != UIGestureRecognizerStateChanged) return;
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

    NSString *region = frameView == self.scanFrame ? @"scan" : @"translation";
    if (gesture.state == UIGestureRecognizerStateBegan) {
        [self beginFrameEditingForRegion:region];
        [self recordDiagnostic:[NSString stringWithFormat:@"frame.move.begin region=%@", region]];
        return;
    }
    if (gesture.state == UIGestureRecognizerStateEnded ||
        gesture.state == UIGestureRecognizerStateCancelled ||
        gesture.state == UIGestureRecognizerStateFailed) {
        [self endFrameEditingForRegion:region];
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

    if (frameView == self.scanFrame) {
        self.scanNormalizedRect = [self normalizedRectForFrame:frameView.frame];
    } else {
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
    [self applyTranslationPlacement];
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
    menu.translationPlacement = self.translationPlacement;
    menu.translationAlignment = self.translationAlignment;
    menu.translationTextColor = self.translationTextColor;
    menu.translationFontSize = self.translationFontSize;
    menu.translationTextEffect = self.translationTextEffect;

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
    menu.translationLayoutChangedHandler = ^(NSInteger placement, NSInteger alignment) {
        [weakSelf applyTranslationLayoutPlacement:placement alignment:alignment];
    };
    menu.translationStyleChangedHandler = ^(NSInteger color, CGFloat fontSize, NSInteger effect) {
        [weakSelf applyTranslationTextStyleColor:color fontSize:fontSize effect:effect];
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

    BOOL wasOverlayHidden = self.rootView.hidden;
    BOOL rendered = NO;
    UIImage *image = nil;

    // Keep the controller view attached to its parent throughout capture.
    // Hide only its visual contents inside one disabled-actions transaction,
    // then restore before commit to avoid disturbing UIKit containment or
    // presenting an intermediate hidden frame.
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    @try {
        self.rootView.hidden = YES;
        rendered = [host drawViewHierarchyInRect:host.bounds afterScreenUpdates:YES];
        image = rendered ? UIGraphicsGetImageFromCurrentImageContext() : nil;
    } @finally {
        self.rootView.hidden = wasOverlayHidden;
        [CATransaction commit];
        UIGraphicsEndImageContext();
    }
    return rendered ? image : nil;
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

- (BOOL)isOverlayViewVisibleForOCR:(UIView *)view {
    if (!view || !self.hostWindow || view.window != self.hostWindow) return NO;
    UIView *cursor = view;
    while (cursor && cursor != self.hostWindow) {
        if (cursor.hidden || cursor.alpha <= 0.01) return NO;
        cursor = cursor.superview;
    }
    return cursor == self.hostWindow;
}

- (void)addOCRExclusionForView:(UIView *)view toRegions:(NSMutableArray<NSValue *> *)regions {
    if (![self isOverlayViewVisibleForOCR:view]) return;
    CGRect hostRect = [view convertRect:view.bounds toView:self.hostWindow];
    if (CGRectIsNull(hostRect) || CGRectIsEmpty(hostRect)) return;
    [regions addObject:[NSValue valueWithCGRect:CGRectInset(hostRect, -4.0, -4.0)]];
}

- (void)addOCRExclusionForLabelText:(UILabel *)label toRegions:(NSMutableArray<NSValue *> *)regions {
    if (![self isOverlayViewVisibleForOCR:label]) return;
    CGRect textRect = [label textRectForBounds:label.bounds limitedToNumberOfLines:label.numberOfLines];
    if (CGRectIsNull(textRect) || CGRectIsEmpty(textRect)) return;
    CGRect hostRect = [label convertRect:CGRectInset(textRect, -6.0, -4.0) toView:self.hostWindow];
    if (!CGRectIsNull(hostRect) && !CGRectIsEmpty(hostRect)) {
        [regions addObject:[NSValue valueWithCGRect:hostRect]];
    }
}

- (BOOL)shouldExcludeVisionTextBox:(CGRect)visionBox fromScanHostRect:(CGRect)scanHostRect {
    if (!self.hostWindow || CGRectIsEmpty(scanHostRect)) return NO;
    CGRect normalized = CGRectIntersection(visionBox, CGRectMake(0, 0, 1, 1));
    if (CGRectIsNull(normalized) || CGRectIsEmpty(normalized)) return NO;

    // Vision uses a bottom-left origin; overlay geometry is in host-window coordinates.
    CGRect detectedHostRect = CGRectMake(
        scanHostRect.origin.x + CGRectGetMinX(normalized) * scanHostRect.size.width,
        scanHostRect.origin.y + (1.0 - CGRectGetMaxY(normalized)) * scanHostRect.size.height,
        normalized.size.width * scanHostRect.size.width,
        normalized.size.height * scanHostRect.size.height);

    NSMutableArray<NSValue *> *excludedRegions = [NSMutableArray array];

    // Exclude only Kyo's scan caption and editing handles, not the scan rectangle.
    if ([self isOverlayViewVisibleForOCR:self.scanFrame]) {
        CGRect captionRect = CGRectMake(7.0, 7.0,
            MIN(148.0, MAX(86.0, self.scanFrame.bounds.size.width - 14.0)), 20.0);
        CGRect hostCaptionRect = [self.scanFrame convertRect:captionRect toView:self.hostWindow];
        [excludedRegions addObject:[NSValue valueWithCGRect:CGRectInset(hostCaptionRect, -5.0, -5.0)]];
        [self addOCRExclusionForView:self.scanFrame.topLeftHandle toRegions:excludedRegions];
        [self addOCRExclusionForView:self.scanFrame.bottomRightHandle toRegions:excludedRegions];
        [self addOCRExclusionForView:self.scanFrame.moveHandle toRegions:excludedRegions];
    }

    // Critical: filter the actual glyph area of Kyo's labels only. The glass panel
    // itself is deliberately NOT excluded because it can overlap legitimate game text.
    [self addOCRExclusionForLabelText:self.translationFrame.translationLabel toRegions:excludedRegions];
    [self addOCRExclusionForLabelText:self.translationFrame.sourceLabel toRegions:excludedRegions];
    [self addOCRExclusionForView:self.translationFrame.topLeftHandle toRegions:excludedRegions];
    [self addOCRExclusionForView:self.translationFrame.bottomRightHandle toRegions:excludedRegions];
    [self addOCRExclusionForView:self.translationFrame.moveHandle toRegions:excludedRegions];
    [self addOCRExclusionForView:self.toolbar toRegions:excludedRegions];
    [self addOCRExclusionForView:self.unlockBubble toRegions:excludedRegions];

    CGFloat detectedArea = MAX(1.0, detectedHostRect.size.width * detectedHostRect.size.height);
    for (NSValue *value in excludedRegions) {
        CGRect overlap = CGRectIntersection(detectedHostRect, value.CGRectValue);
        if (CGRectIsNull(overlap) || CGRectIsEmpty(overlap)) continue;
        CGFloat overlapArea = CGRectGetWidth(overlap) * CGRectGetHeight(overlap);
        // Require most of the detected line to be inside a Kyo-only text/control region.
        if ((overlapArea / detectedArea) >= 0.60) return YES;
    }
    return NO;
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
    if (self.activeFrameEditGestures > 0 ||
        NSProcessInfo.processInfo.systemUptime < self.frameEditCooldownUntil) {
        [self recordDiagnostic:@"ocr.capture.skipped reason=frame_editing"];
        return;
    }
    // The menu/API sheets belong to Kyo, not to the game scene. Do not OCR
    // while one is presented; normal game capture resumes after it is closed.
    if (self.rootController.presentedViewController) {
        [self recordDiagnostic:@"ocr.capture.skipped reason=kyo_menu_visible"];
        return;
    }
    [self updateOCRStatus:@"Đang quét vùng đã chọn…"];

    // Snapshot the original game scene, excluding Kyo's in-window overlay.
    // This prevents the translated text from being fed back into the OCR loop.
    UIImage *snapshot = [self snapshotOfHostWindow];
    if (!snapshot) {
        [self recordDiagnostic:@"ocr.snapshot.failed"];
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
        NSUInteger filteredOverlayLineCount = 0;
        for (KGTRecognizedText *item in ordered) {
            if ([strongSelf shouldExcludeVisionTextBox:item.normalizedBoundingBox fromScanHostRect:sourceRect]) {
                filteredOverlayLineCount += 1;
                continue;
            }
            if (item.confidence < 0.30) continue;
            NSString *line = [item.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
            if (line.length < 2) continue;
            [lines addObject:line];
            confidenceTotal += item.confidence;
            acceptedLineCount += 1;
        }
        if (filteredOverlayLineCount > 0) {
            [strongSelf recordDiagnostic:[NSString stringWithFormat:@"ocr.overlay.filtered lines=%lu",
                (unsigned long)filteredOverlayLineCount]];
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
            [strongSelf updateOCRStatus:@"Đã thấy chữ · đang xác nhận độ ổn định…"];
            return;
        }

        NSString *lastAcceptedKey = [strongSelf normalizedOCRComparisonKey:strongSelf.lastRecognizedText ?: @""];
        if ([comparisonKey isEqualToString:lastAcceptedKey]) {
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
        if (![text isEqualToString:self.pendingText]) {
            self.pendingText = text;
            [self recordDiagnostic:@"translation.queued reason=in_flight_latest_only"];
        }
        return;
    }

    self.translationInFlight = YES;
    NSString *modeKey = self.translationMode == KGTTranslationModeAIContext
        ? @"ai_context" : (self.translationMode == KGTTranslationModeHybrid ? @"hybrid" : @"quick");
    [self recordDiagnostic:[NSString stringWithFormat:@"translation.started mode=%@ chars=%lu",
        modeKey, (unsigned long)text.length]];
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
                [strongSelf recordDiagnostic:[NSString stringWithFormat:@"translation.succeeded mode=%@ chars=%lu",
                    modeKey, (unsigned long)translatedText.length]];
                [strongSelf.translationFrame setTranslation:translatedText];
                strongSelf.lastTranslationText = [translatedText copy];
                strongSelf.lastTranslationError = @"";
                [strongSelf refreshMenuDiagnostics];
            } else {
                [strongSelf recordDiagnostic:[NSString stringWithFormat:@"translation.failed mode=%@ domain=%@ code=%ld",
                    modeKey, error.domain ?: @"unknown", (long)error.code]];
                strongSelf.lastTranslationError = error.localizedDescription ?: @"Kiểm tra cấu hình dịch vụ";
                [strongSelf refreshMenuDiagnostics];
                [strongSelf updateOCRStatus:@"OCR đã chạy · Dịch chưa thành công; mở Menu để xem lỗi"];
            }
        }

        NSString *pending = strongSelf.pendingText;
        strongSelf.pendingText = @"";
        if (pending.length > 0 &&
            ![pending isEqualToString:text] &&
            [pending isEqualToString:strongSelf.lastRecognizedText]) {
            [strongSelf translateChangedText:pending];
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
