#import "KGTTranslateViewController.h"
#import "../Core/KGTTranslationService.h"
#import "../Core/KGTTranslationProvider.h"
#import <PhotosUI/PhotosUI.h>
#import "../Capture/KGTImageTranslationCoordinator.h"

@interface KGTTranslateViewController () <UITextViewDelegate, PHPickerViewControllerDelegate>
@property (nonatomic, strong) KGTTranslationService *translationService;
@property (nonatomic, strong) KGTImageTranslationCoordinator *imageTranslationCoordinator;
@property (nonatomic, strong) UITextView *inputTextView;
@property (nonatomic, strong) UITextView *outputTextView;
@property (nonatomic, strong) UITextField *targetLanguageField;
@property (nonatomic, strong) UISegmentedControl *modeControl;
@property (nonatomic, strong) UIButton *translateButton;
@property (nonatomic, strong) UIButton *ocrImageButton;
@property (nonatomic, strong) UILabel *statusLabel;
@end

@implementation KGTTranslateViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.title = @"Translation Studio";
    self.view.backgroundColor = [UIColor colorWithRed:0.025 green:0.045 blue:0.075 alpha:1.0];
    self.translationService = [[KGTTranslationService alloc] init];
    self.imageTranslationCoordinator = [[KGTImageTranslationCoordinator alloc] init];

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

    self.ocrImageButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.ocrImageButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.ocrImageButton.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.09];
    self.ocrImageButton.layer.cornerRadius = 11.0;
    self.ocrImageButton.layer.borderWidth = 1.0;
    self.ocrImageButton.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.14].CGColor;
    [self.ocrImageButton setTitle:@"Import image / screenshot for OCR" forState:UIControlStateNormal];
    [self.ocrImageButton setTitleColor:[UIColor colorWithRed:0.65 green:0.84 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
    self.ocrImageButton.titleLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightSemibold];
    [self.ocrImageButton addTarget:self action:@selector(importImageForOCR) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:self.ocrImageButton];
    [self.ocrImageButton.heightAnchor constraintGreaterThanOrEqualToConstant:44.0].active = YES;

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

- (KGTTranslationMode)selectedTranslationMode {
    if (self.modeControl.selectedSegmentIndex == 1) {
        return KGTTranslationModeAIContext;
    }
    if (self.modeControl.selectedSegmentIndex == 2) {
        return KGTTranslationModeHybrid;
    }
    return KGTTranslationModeQuick;
}

- (void)importImageForOCR {
    PHPickerConfiguration *configuration = [[PHPickerConfiguration alloc] init];
    configuration.filter = PHPickerFilter.imagesFilter;
    configuration.selectionLimit = 1;

    PHPickerViewController *picker = [[PHPickerViewController alloc] initWithConfiguration:configuration];
    picker.delegate = self;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results {
    [picker dismissViewControllerAnimated:YES completion:nil];
    if (results.count == 0) {
        return;
    }

    NSString *target = [self.targetLanguageField.text stringByTrimmingCharactersInSet:
        NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (target.length == 0) {
        self.statusLabel.text = @"Enter a target language before importing an image.";
        return;
    }

    NSItemProvider *itemProvider = results.firstObject.itemProvider;
    if (![itemProvider canLoadObjectOfClass:UIImage.class]) {
        self.statusLabel.text = @"The selected item is not a supported image.";
        return;
    }

    self.ocrImageButton.enabled = NO;
    self.translateButton.enabled = NO;
    self.statusLabel.text = @"Loading image for OCR…";

    __weak typeof(self) weakSelf = self;
    [itemProvider loadObjectOfClass:UIImage.class completionHandler:^(id<NSItemProviderReading> object,
                                                                      NSError * _Nullable error) {
        dispatch_async(dispatch_get_main_queue(), ^{
            __strong typeof(weakSelf) self = weakSelf;
            if (!self) {
                return;
            }

            UIImage *image = [object isKindOfClass:UIImage.class] ? (UIImage *)object : nil;
            if (error || !image) {
                self.statusLabel.text = error.localizedDescription ?: @"Could not load the selected image.";
                self.ocrImageButton.enabled = YES;
                self.translateButton.enabled = YES;
                return;
            }

            self.statusLabel.text = @"Recognizing text and translating…";
            [self.imageTranslationCoordinator translateImage:image
                                         preferredOCRLanguages:nil
                                               sourceLanguage:nil
                                               targetLanguage:target
                                                         mode:[self selectedTranslationMode]
                                                   completion:^(NSString * _Nullable recognizedText,
                                                                NSString * _Nullable translatedText,
                                                                CGFloat averageOCRConfidence,
                                                                BOOL needsReview,
                                                                BOOL isFinal,
                                                                NSError * _Nullable translationError) {
                if (recognizedText.length > 0) {
                    self.inputTextView.text = recognizedText;
                }
                if (translatedText.length > 0) {
                    self.outputTextView.text = translatedText;
                }

                if (translationError) {
                    self.statusLabel.text = [NSString stringWithFormat:@"OCR %.0f%% · %@",
                        averageOCRConfidence * 100.0, translationError.localizedDescription];
                } else if (isFinal) {
                    self.statusLabel.text = [NSString stringWithFormat:@"OCR %.0f%% · %@",
                        averageOCRConfidence * 100.0,
                        needsReview ? @"Review recognized text for possible corrections." : @"Image translation complete."];
                } else {
                    self.statusLabel.text = [NSString stringWithFormat:@"OCR %.0f%% · Quick result ready; refining…",
                        averageOCRConfidence * 100.0];
                }

                if (isFinal) {
                    self.ocrImageButton.enabled = YES;
                    self.translateButton.enabled = YES;
                    self.translateButton.alpha = 1.0;
                }
            }];
        });
    }];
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

    KGTTranslationMode mode = [self selectedTranslationMode];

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
