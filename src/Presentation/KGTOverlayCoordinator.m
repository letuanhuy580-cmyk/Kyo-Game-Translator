#import "KGTOverlayCoordinator.h"
#import "../UI/KGTFloatingPanelView.h"
#import "../Capture/KGTImageTranslationCoordinator.h"

@interface KGTPassthroughView : UIView
@end

@implementation KGTPassthroughView
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hitView = [super hitTest:point withEvent:event];
    // Let touches outside the panel and reopen bubble reach the game UI.
    return hitView == self ? nil : hitView;
}
@end


NSString * const KGTOverlayCoordinatorErrorDomain=@"com.kyo.gametranslator.overlay";
@interface KGTOverlayCoordinator ()
@property (nonatomic,strong,nullable) UIWindow *overlayWindow;
@property (nonatomic,strong,nullable) KGTFloatingPanelView *panelView;
@property (nonatomic,strong,nullable) UIButton *reopenButton;
@property (nonatomic,strong,nullable) NSLayoutConstraint *panelLeading;
@property (nonatomic,strong,nullable) NSLayoutConstraint *panelTop;
@property (nonatomic,strong,nullable) NSLayoutConstraint *panelWidth;
@property (nonatomic,weak,nullable) UIWindow *hostWindow;
@property (nonatomic) CGFloat startingWidth;
@property (nonatomic,strong) KGTImageTranslationCoordinator *imageTranslationCoordinator;
@end
@implementation KGTOverlayCoordinator
- (BOOL)isAttached { return self.overlayWindow!=nil && !self.overlayWindow.hidden; }
- (NSError *)errorWithCode:(KGTOverlayCoordinatorErrorCode)code message:(NSString *)message {
    return [NSError errorWithDomain:KGTOverlayCoordinatorErrorDomain code:code userInfo:@{NSLocalizedDescriptionKey:message}];
}
- (BOOL)attachToHostWindow:(UIWindow *)hostWindow error:(NSError **)error {
    if(!NSThread.isMainThread){if(error)*error=[self errorWithCode:KGTOverlayCoordinatorErrorWrongThread message:@"Overlay attachment must run on the main thread."];return NO;}
    if(!hostWindow || !hostWindow.rootViewController){if(error)*error=[self errorWithCode:KGTOverlayCoordinatorErrorMissingHostWindow message:@"A valid host window with a root view controller is required."];return NO;}
    if(self.overlayWindow){if(error)*error=[self errorWithCode:KGTOverlayCoordinatorErrorAlreadyAttached message:@"The Kyo overlay is already attached."];return NO;}
    UIWindow *overlay=nil;
    if(@available(iOS 13.0,*)){if(hostWindow.windowScene){overlay=[[UIWindow alloc] initWithWindowScene:hostWindow.windowScene];}}
    if(!overlay){overlay=[[UIWindow alloc] initWithFrame:hostWindow.bounds];}
    UIViewController *root=[[UIViewController alloc] init];
    root.view=[[KGTPassthroughView alloc] initWithFrame:hostWindow.bounds];
    root.view.backgroundColor=UIColor.clearColor; root.view.opaque=NO; root.view.userInteractionEnabled=YES;
    overlay.frame=hostWindow.bounds; overlay.rootViewController=root;
    overlay.windowLevel=hostWindow.windowLevel+1.0; overlay.backgroundColor=UIColor.clearColor;
    overlay.opaque=NO; overlay.userInteractionEnabled=YES; overlay.hidden=NO;
    self.hostWindow=hostWindow; self.overlayWindow=overlay; [self buildOverlayContentInView:root.view];
    return YES;
}
- (void)buildOverlayContentInView:(UIView *)container {
    KGTFloatingPanelView *panel=[[KGTFloatingPanelView alloc] initWithFrame:CGRectZero];
    __weak typeof(self) weakSelf=self;
    panel.hideHandler=^{[weakSelf setPanelVisible:NO];};
    [container addSubview:panel];
    UILayoutGuide *safe=container.safeAreaLayoutGuide;
    self.panelLeading=[panel.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:14];
    self.panelTop=[panel.topAnchor constraintEqualToAnchor:safe.topAnchor constant:72];
    self.panelWidth=[panel.widthAnchor constraintEqualToConstant:310];
    [NSLayoutConstraint activateConstraints:@[
        self.panelLeading,self.panelTop,self.panelWidth,
        [panel.trailingAnchor constraintLessThanOrEqualToAnchor:safe.trailingAnchor constant:-8],
        [panel.bottomAnchor constraintLessThanOrEqualToAnchor:safe.bottomAnchor constant:-8]
    ]];
    self.panelView=panel;
    UIPanGestureRecognizer *pan=[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePanelPan:)];
    pan.cancelsTouchesInView=NO; [panel.dragHandleView addGestureRecognizer:pan];
    UIPinchGestureRecognizer *pinch=[[UIPinchGestureRecognizer alloc] initWithTarget:self action:@selector(handlePanelPinch:)];
    [panel addGestureRecognizer:pinch];
    UIButton *bubble=[UIButton buttonWithType:UIButtonTypeSystem]; bubble.translatesAutoresizingMaskIntoConstraints=NO;
    bubble.hidden=YES; bubble.backgroundColor=[UIColor colorWithRed:0.12 green:0.29 blue:0.48 alpha:0.96];
    bubble.layer.cornerRadius=22; bubble.layer.borderWidth=1;
    bubble.layer.borderColor=[UIColor colorWithWhite:1 alpha:0.25].CGColor;
    [bubble setTitle:@"K" forState:UIControlStateNormal]; [bubble setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    bubble.titleLabel.font=[UIFont systemFontOfSize:17 weight:UIFontWeightBold];
    bubble.accessibilityLabel=@"Show Kyo translation panel";
    [bubble addTarget:self action:@selector(showPanelFromBubble) forControlEvents:UIControlEventTouchUpInside];
    [container addSubview:bubble];
    [NSLayoutConstraint activateConstraints:@[
        [bubble.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:14],
        [bubble.bottomAnchor constraintEqualToAnchor:safe.bottomAnchor constant:-24],
        [bubble.widthAnchor constraintEqualToConstant:44],
        [bubble.heightAnchor constraintEqualToConstant:44]
    ]];
    self.reopenButton=bubble;
}
- (void)handlePanelPan:(UIPanGestureRecognizer *)gesture {
    UIView *container=self.overlayWindow.rootViewController.view;
    CGPoint delta=[gesture translationInView:container];
    if(gesture.state==UIGestureRecognizerStateChanged || gesture.state==UIGestureRecognizerStateEnded){
        CGFloat maxX=MAX(8.0,CGRectGetWidth(container.bounds)-self.panelView.bounds.size.width-8.0);
        CGFloat maxY=MAX(8.0,CGRectGetHeight(container.bounds)-self.panelView.bounds.size.height-8.0);
        self.panelLeading.constant=MIN(maxX,MAX(8.0,self.panelLeading.constant+delta.x));
        self.panelTop.constant=MIN(maxY,MAX(8.0,self.panelTop.constant+delta.y));
        [gesture setTranslation:CGPointZero inView:container];
    }
}
- (void)handlePanelPinch:(UIPinchGestureRecognizer *)gesture {
    if(gesture.state==UIGestureRecognizerStateBegan){self.startingWidth=self.panelWidth.constant;}
    else if(gesture.state==UIGestureRecognizerStateChanged){
        CGFloat available=MAX(220.0,CGRectGetWidth(self.overlayWindow.bounds)-28.0);
        CGFloat maximum=MIN(420.0,available);
        self.panelWidth.constant=MIN(maximum,MAX(MIN(230.0,maximum),self.startingWidth*gesture.scale));
    }
}
- (void)setTranslatedText:(NSString *)translatedText originalText:(NSString *)originalText {
    if(!NSThread.isMainThread){dispatch_async(dispatch_get_main_queue(),^{[self setTranslatedText:translatedText originalText:originalText];});return;}
    [self.panelView setTranslatedText:translatedText originalText:originalText];
}
- (void)translateImage:(UIImage *)image
    preferredOCRLanguages:(NSArray<NSString *> *)preferredOCRLanguages
          sourceLanguage:(NSString *)sourceLanguage
          targetLanguage:(NSString *)targetLanguage
                    mode:(KGTTranslationMode)mode
              completion:(KGTImageTranslationUpdateHandler)completion {
    if (!NSThread.isMainThread) {
        UIImage *retainedImage = image;
        dispatch_async(dispatch_get_main_queue(), ^{
            [self translateImage:retainedImage
           preferredOCRLanguages:preferredOCRLanguages
                 sourceLanguage:sourceLanguage
                 targetLanguage:targetLanguage
                           mode:mode
                     completion:completion];
        });
        return;
    }

    if (!self.isAttached || !self.panelView) {
        NSError *error = [self errorWithCode:KGTOverlayCoordinatorErrorMissingHostWindow
                                     message:@"Attach the overlay to a verified host window before translating an image."];
        if (completion) {
            completion(nil, nil, 0.0, YES, YES, error);
        }
        return;
    }

    if (!self.imageTranslationCoordinator) {
        self.imageTranslationCoordinator = [[KGTImageTranslationCoordinator alloc] init];
    }

    [self.imageTranslationCoordinator translateImage:image
                                preferredOCRLanguages:preferredOCRLanguages
                                      sourceLanguage:sourceLanguage
                                      targetLanguage:targetLanguage
                                                mode:mode
                                          completion:^(NSString * _Nullable recognizedText,
                                                       NSString * _Nullable translatedText,
                                                       CGFloat averageOCRConfidence,
                                                       BOOL needsReview,
                                                       BOOL isFinal,
                                                       NSError * _Nullable error) {
        NSString *displayText = translatedText.length > 0 ? translatedText :
            (error.localizedDescription ?: @"");
        [self.panelView setTranslatedText:displayText originalText:recognizedText];
        [self setPanelVisible:YES];
        if (completion) {
            completion(recognizedText, translatedText, averageOCRConfidence,
                       needsReview, isFinal, error);
        }
    }];
}

- (void)setPanelVisible:(BOOL)visible {
    if(!NSThread.isMainThread){dispatch_async(dispatch_get_main_queue(),^{[self setPanelVisible:visible];});return;}
    self.panelView.hidden=!visible; self.reopenButton.hidden=visible;
}
- (void)showPanelFromBubble { [self setPanelVisible:YES]; }
- (void)detach {
    if(!NSThread.isMainThread){dispatch_async(dispatch_get_main_queue(),^{[self detach];});return;}
    self.panelView.hideHandler=nil; self.overlayWindow.hidden=YES; self.overlayWindow.rootViewController=nil;
    self.overlayWindow=nil; self.panelView=nil; self.reopenButton=nil; self.hostWindow=nil;
    self.panelLeading=nil; self.panelTop=nil; self.panelWidth=nil;
}
@end
