#import "KGTDemoHostHomeViewController.h"
#import "../src/UI/KGTTranslateViewController.h"
#import "../src/UI/KGTAPIManagerViewController.h"
#import "../src/Presentation/KGTOverlayCoordinator.h"

@interface KGTDemoHostHomeViewController ()
@property (nonatomic, strong) KGTOverlayCoordinator *overlayCoordinator;
@property (nonatomic, strong) UIButton *overlayButton;
@end

@implementation KGTDemoHostHomeViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.title = @"Kyo Demo Lab";
    self.view.backgroundColor = [UIColor colorWithRed:0.025 green:0.045 blue:0.075 alpha:1.0];
    self.overlayCoordinator = [[KGTOverlayCoordinator alloc] init];

    UIScrollView *scrollView = [[UIScrollView alloc] init];
    scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:scrollView];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 14.0;
    [scrollView addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [scrollView.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor],
        [scrollView.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor],
        [scrollView.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scrollView.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.leadingAnchor constant:20.0],
        [stack.trailingAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.trailingAnchor constant:-20.0],
        [stack.topAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.topAnchor constant:22.0],
        [stack.bottomAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.bottomAnchor constant:-28.0],
        [stack.widthAnchor constraintEqualToAnchor:scrollView.frameLayoutGuide.widthAnchor constant:-40.0]
    ]];

    UILabel *eyebrow = [self label:@"STANDALONE TEST ENVIRONMENT" size:10.0 color:[UIColor colorWithRed:0.46 green:0.73 blue:1.0 alpha:1.0] weight:UIFontWeightBold];
    [stack addArrangedSubview:eyebrow];

    UILabel *headline = [self label:@"Kyo Game Translator" size:28.0 color:UIColor.whiteColor weight:UIFontWeightBold];
    headline.numberOfLines = 0;
    [stack addArrangedSubview:headline];

    UILabel *intro = [self label:@"A separate app for checking the translation engine and interface before any game-specific integration." size:14.0 color:[UIColor colorWithWhite:1.0 alpha:0.70] weight:UIFontWeightRegular];
    intro.numberOfLines = 0;
    [stack addArrangedSubview:intro];

    UIView *safetyCard = [self card];
    UIStackView *safetyStack = [[UIStackView alloc] init];
    safetyStack.translatesAutoresizingMaskIntoConstraints = NO;
    safetyStack.axis = UILayoutConstraintAxisVertical;
    safetyStack.spacing = 6.0;
    UILabel *safetyTitle = [self label:@"SAFE SANDBOX" size:12.0 color:[UIColor colorWithRed:0.55 green:0.86 blue:0.72 alpha:1.0] weight:UIFontWeightBold];
    UILabel *safetyBody = [self label:@"This app runs by itself. It does not inject into Blue Archive, inspect another process, or change game files." size:13.0 color:[UIColor colorWithWhite:1.0 alpha:0.78] weight:UIFontWeightRegular];
    safetyBody.numberOfLines = 0;
    [safetyStack addArrangedSubview:safetyTitle];
    [safetyStack addArrangedSubview:safetyBody];
    [safetyCard addSubview:safetyStack];
    [NSLayoutConstraint activateConstraints:@[
        [safetyStack.leadingAnchor constraintEqualToAnchor:safetyCard.leadingAnchor constant:15.0],
        [safetyStack.trailingAnchor constraintEqualToAnchor:safetyCard.trailingAnchor constant:-15.0],
        [safetyStack.topAnchor constraintEqualToAnchor:safetyCard.topAnchor constant:14.0],
        [safetyStack.bottomAnchor constraintEqualToAnchor:safetyCard.bottomAnchor constant:-14.0]
    ]];
    [stack addArrangedSubview:safetyCard];

    [stack addArrangedSubview:[self sectionTitle:@"TEST MODULES"]];
    [stack addArrangedSubview:[self actionButtonWithTitle:@"Translation Studio" subtitle:@"Manual text translation and image OCR" action:@selector(openTranslationStudio)]];
    [stack addArrangedSubview:[self actionButtonWithTitle:@"Engine / API Manager" subtitle:@"Configure provider credentials and connection profiles" action:@selector(openAPIManager)]];

    self.overlayButton = [self actionButtonWithTitle:@"Floating Panel Preview" subtitle:@"Show a draggable glass panel inside this demo app" action:@selector(toggleOverlayPreview)];
    [stack addArrangedSubview:self.overlayButton];

    [stack addArrangedSubview:[self sectionTitle:@"CURRENT LIMITS"]];
    UILabel *limits = [self label:@"• OCR works on an image you explicitly select.\n• Translation needs a provider credential you configure.\n• No live game-screen capture or dialogue replacement is enabled.\n• Offline translation is not bundled in this build." size:13.0 color:[UIColor colorWithWhite:1.0 alpha:0.62] weight:UIFontWeightRegular];
    limits.numberOfLines = 0;
    [stack addArrangedSubview:limits];

    UILabel *footer = [self label:@"KGT Demo Host · 0.1.0-dev" size:10.0 color:[UIColor colorWithWhite:1.0 alpha:0.38] weight:UIFontWeightMedium];
    [stack addArrangedSubview:footer];
}

- (UILabel *)label:(NSString *)text size:(CGFloat)size color:(UIColor *)color weight:(UIFontWeight)weight {
    UILabel *label = [[UILabel alloc] init];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.text = text;
    label.font = [UIFont systemFontOfSize:size weight:weight];
    label.textColor = color;
    return label;
}

- (UILabel *)sectionTitle:(NSString *)text {
    UILabel *label = [self label:text size:10.0 color:[UIColor colorWithWhite:1.0 alpha:0.52] weight:UIFontWeightBold];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    return label;
}

- (UIView *)card {
    UIView *view = [[UIView alloc] init];
    view.translatesAutoresizingMaskIntoConstraints = NO;
    view.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.055];
    view.layer.cornerRadius = 16.0;
    view.layer.borderWidth = 1.0;
    view.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.10].CGColor;
    return view;
}

- (UIButton *)actionButtonWithTitle:(NSString *)title
                           subtitle:(NSString *)subtitle
                             action:(SEL)action {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    button.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    button.contentEdgeInsets = UIEdgeInsetsMake(14.0, 16.0, 14.0, 16.0);
    button.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.055];
    button.layer.cornerRadius = 15.0;
    button.layer.borderWidth = 1.0;
    button.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;
    button.titleLabel.numberOfLines = 0;
    button.titleLabel.textAlignment = NSTextAlignmentLeft;
    button.titleLabel.lineBreakMode = NSLineBreakByWordWrapping;
    NSString *combined = [NSString stringWithFormat:@"%@\n%@", title, subtitle];
    NSMutableAttributedString *attributed = [[NSMutableAttributedString alloc] initWithString:combined];
    [attributed addAttributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:15.0 weight:UIFontWeightSemibold],
        NSForegroundColorAttributeName: UIColor.whiteColor
    } range:NSMakeRange(0, title.length)];
    [attributed addAttributes:@{
        NSFontAttributeName: [UIFont systemFontOfSize:12.0 weight:UIFontWeightRegular],
        NSForegroundColorAttributeName: [UIColor colorWithWhite:1.0 alpha:0.60]
    } range:NSMakeRange(title.length + 1, subtitle.length)];
    [button setAttributedTitle:attributed forState:UIControlStateNormal];
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside];
    [button.heightAnchor constraintGreaterThanOrEqualToConstant:64.0].active = YES;
    return button;
}

- (void)openTranslationStudio {
    KGTTranslateViewController *controller = [[KGTTranslateViewController alloc] init];
    [self.navigationController pushViewController:controller animated:YES];
}

- (void)openAPIManager {
    KGTAPIManagerViewController *controller = [[KGTAPIManagerViewController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    [self.navigationController pushViewController:controller animated:YES];
}

- (void)toggleOverlayPreview {
    if (self.overlayCoordinator.isAttached) {
        [self.overlayCoordinator detach];
        [self.overlayButton setTitle:@"Floating Panel Preview\nShow a draggable glass panel inside this demo app" forState:UIControlState.normal];
        return;
    }

    NSError *error = nil;
    UIWindow *hostWindow = self.view.window;
    if (!hostWindow || ![self.overlayCoordinator attachToHostWindow:hostWindow error:&error]) {
        [self showMessage:@"Overlay preview unavailable"
                  message:error.localizedDescription ?: @"The demo window is not ready yet."];
        return;
    }

    [self.overlayCoordinator setTranslatedText:@"Sensei, the translation panel is running in the demo sandbox."
                                    originalText:@"先生、翻訳パネルはデモ環境で動作しています。"];
    [self.overlayCoordinator setPanelVisible:YES];
    [self.overlayButton setTitle:@"Hide Floating Panel Preview\nTap again to close the in-app panel" forState:UIControlState.normal];
}

- (void)showMessage:(NSString *)title message:(NSString *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                   message:message
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    if (self.overlayCoordinator.isAttached) {
        [self.overlayCoordinator detach];
    }
}

@end
