#import "KGTTranslateViewController.h"
#import "../Core/KGTTranslationService.h"
#import "../Core/KGTTranslationProvider.h"

@interface KGTTranslateViewController () <UITextViewDelegate>
@property (nonatomic, strong) KGTTranslationService *translationService;
@property (nonatomic, strong) UITextView *inputTextView;
@property (nonatomic, strong) UITextView *outputTextView;
@property (nonatomic, strong) UITextField *targetLanguageField;
@property (nonatomic, strong) UISegmentedControl *modeControl;
@property (nonatomic, strong) UIButton *translateButton;
@property (nonatomic, strong) UILabel *statusLabel;
@end

@implementation KGTTranslateViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.title = @"Translation Studio";
    self.view.backgroundColor = [UIColor colorWithRed:0.025 green:0.045 blue:0.075 alpha:1.0];
    self.translationService = [[KGTTranslationService alloc] init];

    UIScrollView *scrollView = [[UIScrollView alloc] init];
    scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    scrollView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:scrollView];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 12.0;
    [scrollView addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [scrollView.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor],
        [scrollView.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor],
        [scrollView.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scrollView.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.leadingAnchor constant:16.0],
        [stack.trailingAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.trailingAnchor constant:-16.0],
        [stack.topAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.topAnchor constant:16.0],
        [stack.bottomAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.bottomAnchor constant:-20.0],
        [stack.widthAnchor constraintEqualToAnchor:scrollView.frameLayoutGuide.widthAnchor constant:-32.0]
    ]];

    UILabel *inputTitle = [self sectionLabel:@"SOURCE TEXT"];
    [stack addArrangedSubview:inputTitle];

    self.inputTextView = [[UITextView alloc] init];
    self.inputTextView.translatesAutoresizingMaskIntoConstraints = NO;
    self.inputTextView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.07];
    self.inputTextView.textColor = UIColor.whiteColor;
    self.inputTextView.font = [UIFont systemFontOfSize:15.0];
    self.inputTextView.layer.cornerRadius = 14.0;
    self.inputTextView.layer.borderWidth = 1.0;
    self.inputTextView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;
    self.inputTextView.text = @"";
    self.inputTextView.delegate = self;
    [stack addArrangedSubview:self.inputTextView];
    [self.inputTextView.heightAnchor constraintGreaterThanOrEqualToConstant:145.0].active = YES;

    UILabel *targetTitle = [self sectionLabel:@"TARGET LANGUAGE"];
    [stack addArrangedSubview:targetTitle];

    self.targetLanguageField = [[UITextField alloc] init];
    self.targetLanguageField.translatesAutoresizingMaskIntoConstraints = NO;
    self.targetLanguageField.placeholder = @"Language code (e.g. vi)";
    self.targetLanguageField.text = @"vi";
    self.targetLanguageField.textColor = UIColor.whiteColor;
    self.targetLanguageField.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.07];
    self.targetLanguageField.layer.cornerRadius = 10.0;
    self.targetLanguageField.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 12, 1)];
    self.targetLanguageField.leftViewMode = UITextFieldViewModeAlways;
    self.targetLanguageField.autocapitalizationType = UITextAutocapitalizationTypeNone;
    self.targetLanguageField.autocorrectionType = UITextAutocorrectionTypeNo;
    self.targetLanguageField.returnKeyType = UIReturnKeyDone;
    [stack addArrangedSubview:self.targetLanguageField];
    [self.targetLanguageField.heightAnchor constraintEqualToConstant:44.0].active = YES;

    UILabel *modeTitle = [self sectionLabel:@"TRANSLATION MODE"];
    [stack addArrangedSubview:modeTitle];

    self.modeControl = [[UISegmentedControl alloc] initWithItems:@[@"Quick", @"AI Context", @"Hybrid"]];
    self.modeControl.selectedSegmentIndex = 0;
    self.modeControl.selectedSegmentTintColor = [UIColor colorWithRed:0.20 green:0.42 blue:0.66 alpha:1.0];
    self.modeControl.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.08];
    NSDictionary *attributes = @{NSForegroundColorAttributeName: UIColor.whiteColor,
                                 NSFontAttributeName: [UIFont systemFontOfSize:11.0 weight:UIFontWeightSemibold]};
    [self.modeControl setTitleTextAttributes:attributes forState:UIControlStateNormal];
    [self.modeControl setTitleTextAttributes:attributes forState:UIControlStateSelected];
    [stack addArrangedSubview:self.modeControl];

    self.translateButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.translateButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.translateButton.backgroundColor = [UIColor colorWithRed:0.19 green:0.42 blue:0.68 alpha:0.95];
    self.translateButton.layer.cornerRadius = 12.0;
    [self.translateButton setTitle:@"Translate" forState:UIControlStateNormal];
    [self.translateButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    self.translateButton.titleLabel.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightBold];
    [self.translateButton addTarget:self action:@selector(translateNow) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:self.translateButton];
    [self.translateButton.heightAnchor constraintGreaterThanOrEqualToConstant:46.0].active = YES;

    self.statusLabel = [self sectionLabel:@"READY"];
    self.statusLabel.numberOfLines = 0;
    [stack addArrangedSubview:self.statusLabel];

    UILabel *outputTitle = [self sectionLabel:@"TRANSLATION"];
    [stack addArrangedSubview:outputTitle];

    self.outputTextView = [[UITextView alloc] init];
    self.outputTextView.translatesAutoresizingMaskIntoConstraints = NO;
    self.outputTextView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.055];
    self.outputTextView.textColor = UIColor.whiteColor;
    self.outputTextView.font = [UIFont systemFontOfSize:15.0];
    self.outputTextView.layer.cornerRadius = 14.0;
    self.outputTextView.layer.borderWidth = 1.0;
    self.outputTextView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.10].CGColor;
    self.outputTextView.editable = NO;
    self.outputTextView.text = @"Your translated text will appear here.";
    [stack addArrangedSubview:self.outputTextView];
    [self.outputTextView.heightAnchor constraintGreaterThanOrEqualToConstant:150.0].active = YES;

    UIButton *copyButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [copyButton setTitle:@"Copy translation" forState:UIControlStateNormal];
    [copyButton setTitleColor:[UIColor colorWithRed:0.58 green:0.80 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
    copyButton.titleLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightSemibold];
    [copyButton addTarget:self action:@selector(copyTranslation) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:copyButton];
}

- (UILabel *)sectionLabel:(NSString *)text {
    UILabel *label = [[UILabel alloc] init];
    label.text = text;
    label.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightBold];
    label.textColor = [UIColor colorWithWhite:1.0 alpha:0.62];
    return label;
}

- (void)translateNow {
    [self.view endEditing:YES];

    NSString *source = [self.inputTextView.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSString *target = [self.targetLanguageField.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (source.length == 0 || target.length == 0) {
        self.statusLabel.text = @"Enter source text and a target language.";
        return;
    }

    KGTTranslationMode mode = KGTTranslationModeQuick;
    if (self.modeControl.selectedSegmentIndex == 1) {
        mode = KGTTranslationModeAIContext;
    } else if (self.modeControl.selectedSegmentIndex == 2) {
        mode = KGTTranslationModeHybrid;
    }

    self.translateButton.enabled = NO;
    self.translateButton.alpha = 0.55;
    self.statusLabel.text = mode == KGTTranslationModeHybrid
        ? @"Running Quick first, then AI Context…"
        : @"Translating…";
    self.outputTextView.text = @"";

    [self.translationService translateText:source
                            sourceLanguage:nil
                            targetLanguage:target
                                      mode:mode
                                completion:^(NSString * _Nullable translatedText, BOOL isFinal, NSError * _Nullable error) {
        if (translatedText.length > 0) {
            self.outputTextView.text = translatedText;
        }

        if (error && translatedText.length > 0) {
            self.statusLabel.text = [NSString stringWithFormat:@"Kept the available translation. Refinement/status: %@", error.localizedDescription];
        } else if (error) {
            self.statusLabel.text = error.localizedDescription;
        } else if (isFinal) {
            self.statusLabel.text = @"Translation complete.";
        } else {
            self.statusLabel.text = @"Quick result ready · refining with AI Context…";
        }

        if (isFinal) {
            self.translateButton.enabled = YES;
            self.translateButton.alpha = 1.0;
        }
    }];
}

- (void)copyTranslation {
    if (self.outputTextView.text.length == 0 ||
        [self.outputTextView.text isEqualToString:@"Your translated text will appear here."]) {
        self.statusLabel.text = @"There is no translation to copy.";
        return;
    }
    UIPasteboard.generalPasteboard.string = self.outputTextView.text;
    self.statusLabel.text = @"Translation copied.";
}

- (void)textViewDidBeginEditing:(UITextView *)textView {
    (void)textView;
}

@end
