#import "KGTTranslateViewController.h"
#import "../Core/KGTTranslationService.h"
#import "../Core/KGTTranslationProvider.h"
#import <PhotosUI/PhotosUI.h>
#import "../Capture/KGTImageTranslationCoordinator.h"
#import "../Presentation/KGTOverlayCoordinator.h"
#import "KGTAPIManagerViewController.h"

@interface KGTTranslateViewController () <UITextViewDelegate, PHPickerViewControllerDelegate>
@property (nonatomic, strong) KGTTranslationService *translationService;
@property (nonatomic, strong) KGTImageTranslationCoordinator *imageTranslationCoordinator;
@property (nonatomic, strong) KGTOverlayCoordinator *overlayCoordinator;
@property (nonatomic, strong) UITextView *inputTextView;
@property (nonatomic, strong) UILabel *inputPlaceholderLabel;
@property (nonatomic, strong) UITextView *outputTextView;
@property (nonatomic, strong) UIButton *translateButton;
@property (nonatomic, strong) UIButton *ocrImageButton;
@property (nonatomic, strong) UIButton *overlayButton;
@property (nonatomic, strong) UILabel *statusLabel;
@end

@implementation KGTTranslateViewController

static NSString * const KGTTargetLanguageVietnamese = @"vi";
static NSString * const KGTTranslationPlaceholder = @"Bản dịch sẽ xuất hiện ở đây.";

- (void)viewDidLoad {
    [super viewDidLoad];

    self.title = @"Dịch nhanh";
    self.view.backgroundColor = [UIColor colorWithRed:0.025 green:0.045 blue:0.075 alpha:1.0];
    self.translationService = [[KGTTranslationService alloc] init];
    self.imageTranslationCoordinator = [[KGTImageTranslationCoordinator alloc] init];
    self.overlayCoordinator = [[KGTOverlayCoordinator alloc] init];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc]
        initWithTitle:@"Cài API"
        style:UIBarButtonItemStylePlain
        target:self
        action:@selector(openAPIManager)];

    UIScrollView *scrollView = [[UIScrollView alloc] init];
    scrollView.translatesAutoresizingMaskIntoConstraints = NO;
    scrollView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:scrollView];

    UIStackView *stack = [[UIStackView alloc] init];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 11.0;
    [scrollView addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [scrollView.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor],
        [scrollView.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor],
        [scrollView.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scrollView.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.leadingAnchor constant:16.0],
        [stack.trailingAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.trailingAnchor constant:-16.0],
        [stack.topAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.topAnchor constant:16.0],
        [stack.bottomAnchor constraintEqualToAnchor:scrollView.contentLayoutGuide.bottomAnchor constant:-22.0],
        [stack.widthAnchor constraintEqualToAnchor:scrollView.frameLayoutGuide.widthAnchor constant:-32.0]
    ]];

    UILabel *headline = [self label:@"Dán văn bản cần dịch" size:23.0 color:UIColor.whiteColor weight:UIFontWeightBold];
    [stack addArrangedSubview:headline];

    UILabel *subheadline = [self label:@"Kyo sẽ dịch thẳng sang tiếng Việt. Không cần chọn chế độ hay ngôn ngữ mỗi lần." size:13.0 color:[UIColor colorWithWhite:1.0 alpha:0.65] weight:UIFontWeightRegular];
    subheadline.numberOfLines = 0;
    [stack addArrangedSubview:subheadline];

    UILabel *inputTitle = [self sectionLabel:@"VĂN BẢN GỐC"];
    [stack addArrangedSubview:inputTitle];

    self.inputTextView = [[UITextView alloc] init];
    self.inputTextView.translatesAutoresizingMaskIntoConstraints = NO;
    self.inputTextView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.07];
    self.inputTextView.textColor = UIColor.whiteColor;
    self.inputTextView.font = [UIFont systemFontOfSize:16.0];
    self.inputTextView.layer.cornerRadius = 14.0;
    self.inputTextView.layer.borderWidth = 1.0;
    self.inputTextView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;
    self.inputTextView.textContainerInset = UIEdgeInsetsMake(13.0, 10.0, 12.0, 10.0);
    self.inputTextView.delegate = self;
    [stack addArrangedSubview:self.inputTextView];
    [self.inputTextView.heightAnchor constraintGreaterThanOrEqualToConstant:138.0].active = YES;

    self.inputPlaceholderLabel = [self label:@"Nhập hoặc dán câu thoại ở đây…" size:15.0 color:[UIColor colorWithWhite:1.0 alpha:0.38] weight:UIFontWeightRegular];
    self.inputPlaceholderLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.inputPlaceholderLabel.userInteractionEnabled = NO;
    [self.inputTextView addSubview:self.inputPlaceholderLabel];
    [NSLayoutConstraint activateConstraints:@[
        [self.inputPlaceholderLabel.leadingAnchor constraintEqualToAnchor:self.inputTextView.leadingAnchor constant:15.0],
        [self.inputPlaceholderLabel.topAnchor constraintEqualToAnchor:self.inputTextView.topAnchor constant:13.0],
        [self.inputPlaceholderLabel.trailingAnchor constraintLessThanOrEqualToAnchor:self.inputTextView.trailingAnchor constant:-12.0]
    ]];

    UILabel *targetLabel = [self label:@"ĐẦU RA:  TIẾNG VIỆT" size:11.0 color:[UIColor colorWithRed:0.55 green:0.82 blue:0.72 alpha:1.0] weight:UIFontWeightBold];
    [stack addArrangedSubview:targetLabel];

    self.translateButton = [self primaryButtonWithTitle:@"Dịch ngay"];
    [self.translateButton addTarget:self action:@selector(translateNow) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:self.translateButton];
    [self.translateButton.heightAnchor constraintEqualToConstant:48.0].active = YES;

    self.ocrImageButton = [UIButton buttonWithType:UIButtonTypeSystem];
    self.ocrImageButton.translatesAutoresizingMaskIntoConstraints = NO;
    self.ocrImageButton.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.045];
    self.ocrImageButton.layer.cornerRadius = 11.0;
    self.ocrImageButton.layer.borderWidth = 1.0;
    self.ocrImageButton.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.10].CGColor;
    [self.ocrImageButton setTitle:@"Chọn ảnh để lấy chữ (tuỳ chọn)" forState:UIControlStateNormal];
    [self.ocrImageButton setTitleColor:[UIColor colorWithRed:0.65 green:0.84 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
    self.ocrImageButton.titleLabel.font = [UIFont systemFontOfSize:12.5 weight:UIFontWeightSemibold];
    [self.ocrImageButton addTarget:self action:@selector(importImageForOCR) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:self.ocrImageButton];
    [self.ocrImageButton.heightAnchor constraintEqualToConstant:42.0].active = YES;

    self.statusLabel = [self sectionLabel:@"Sẵn sàng · Ngôn ngữ đích là Tiếng Việt"];
    self.statusLabel.numberOfLines = 0;
    [stack addArrangedSubview:self.statusLabel];

    UILabel *outputTitle = [self sectionLabel:@"BẢN DỊCH"];
    [stack addArrangedSubview:outputTitle];

    self.outputTextView = [[UITextView alloc] init];
    self.outputTextView.translatesAutoresizingMaskIntoConstraints = NO;
    self.outputTextView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.055];
    self.outputTextView.textColor = UIColor.whiteColor;
    self.outputTextView.font = [UIFont systemFontOfSize:16.0];
    self.outputTextView.layer.cornerRadius = 14.0;
    self.outputTextView.layer.borderWidth = 1.0;
    self.outputTextView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.10].CGColor;
    self.outputTextView.textContainerInset = UIEdgeInsetsMake(12.0, 10.0, 12.0, 10.0);
    self.outputTextView.editable = NO;
    self.outputTextView.text = KGTTranslationPlaceholder;
    [stack addArrangedSubview:self.outputTextView];
    [self.outputTextView.heightAnchor constraintGreaterThanOrEqualToConstant:122.0].active = YES;

    UIStackView *actionRow = [[UIStackView alloc] init];
    actionRow.axis = UILayoutConstraintAxisHorizontal;
    actionRow.spacing = 10.0;
    actionRow.distribution = UIStackViewDistributionFillEqually;
    [stack addArrangedSubview:actionRow];

    UIButton *copyButton = [self secondaryButtonWithTitle:@"Chép bản dịch"];
    [copyButton addTarget:self action:@selector(copyTranslation) forControlEvents:UIControlEventTouchUpInside];
    [actionRow addArrangedSubview:copyButton];

    self.overlayButton = [self secondaryButtonWithTitle:@"Hiển thị nổi"];
    [self.overlayButton addTarget:self action:@selector(showTranslationOverlay) forControlEvents:UIControlEventTouchUpInside];
    [actionRow addArrangedSubview:self.overlayButton];

    UILabel *footnote = [self label:@"Bản demo chỉ hiển thị bảng dịch nổi bên trong chính ứng dụng. Chưa đọc trực tiếp màn hình Blue Archive." size:11.0 color:[UIColor colorWithWhite:1.0 alpha:0.42] weight:UIFontWeightRegular];
    footnote.numberOfLines = 0;
    [stack addArrangedSubview:footnote];
}

- (UILabel *)label:(NSString *)text size:(CGFloat)size color:(UIColor *)color weight:(UIFontWeight)weight {
    UILabel *label = [[UILabel alloc] init];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.text = text;
    label.font = [UIFont systemFontOfSize:size weight:weight];
    label.textColor = color;
    label.numberOfLines = 0;
    return label;
}

- (UILabel *)sectionLabel:(NSString *)text {
    return [self label:text size:10.0 color:[UIColor colorWithWhite:1.0 alpha:0.62] weight:UIFontWeightBold];
}

- (UIButton *)primaryButtonWithTitle:(NSString *)title {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    button.backgroundColor = [UIColor colorWithRed:0.19 green:0.42 blue:0.68 alpha:0.98];
    button.layer.cornerRadius = 12.0;
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightBold];
    return button;
}

- (UIButton *)secondaryButtonWithTitle:(NSString *)title {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    button.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.065];
    button.layer.cornerRadius = 11.0;
    button.layer.borderWidth = 1.0;
    button.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.11].CGColor;
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:[UIColor colorWithRed:0.65 green:0.84 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightSemibold];
    return button;
}

- (void)openAPIManager {
    KGTAPIManagerViewController *controller = [[KGTAPIManagerViewController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    [self.navigationController pushViewController:controller animated:YES];
}

- (void)textViewDidChange:(UITextView *)textView {
    if (textView == self.inputTextView) {
        self.inputPlaceholderLabel.hidden = textView.text.length > 0;
    }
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

    NSItemProvider *itemProvider = results.firstObject.itemProvider;
    if (![itemProvider canLoadObjectOfClass:UIImage.class]) {
        self.statusLabel.text = @"Ảnh này không được hỗ trợ.";
        return;
    }

    self.ocrImageButton.enabled = NO;
    self.translateButton.enabled = NO;
    self.statusLabel.text = @"Đang đọc chữ trong ảnh…";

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
                self.statusLabel.text = error.localizedDescription ?: @"Không thể mở ảnh đã chọn.";
                self.ocrImageButton.enabled = YES;
                self.translateButton.enabled = YES;
                return;
            }

            self.statusLabel.text = @"Đang nhận diện và dịch sang tiếng Việt…";
            [self.imageTranslationCoordinator translateImage:image
                                         preferredOCRLanguages:nil
                                               sourceLanguage:nil
                                               targetLanguage:KGTTargetLanguageVietnamese
                                                         mode:KGTTranslationModeQuick
                                                   completion:^(NSString * _Nullable recognizedText,
                                                                NSString * _Nullable translatedText,
                                                                CGFloat averageOCRConfidence,
                                                                BOOL needsReview,
                                                                BOOL isFinal,
                                                                NSError * _Nullable translationError) {
                if (recognizedText.length > 0) {
                    self.inputTextView.text = recognizedText;
                    self.inputPlaceholderLabel.hidden = YES;
                }
                if (translatedText.length > 0) {
                    [self setTranslationOutput:translatedText originalText:recognizedText ?: @""];
                }

                if (translationError) {
                    self.statusLabel.text = [NSString stringWithFormat:@"Đọc chữ %.0f%% · %@",
                        averageOCRConfidence * 100.0, translationError.localizedDescription];
                } else if (isFinal) {
                    self.statusLabel.text = [NSString stringWithFormat:@"Đã hoàn tất · độ tin cậy OCR %.0f%%%@",
                        averageOCRConfidence * 100.0,
                        needsReview ? @" · Anh nên kiểm tra lại chữ nhận diện." : @""];
                } else {
                    self.statusLabel.text = @"Đã có bản dịch nhanh · đang hoàn thiện…";
                }

                if (isFinal || translationError) {
                    self.ocrImageButton.enabled = YES;
                    self.translateButton.enabled = YES;
                    self.translateButton.alpha = 1.0;
                }
            }];
        });
    }];
}

- (void)translateNow {
    [self.view endEditing:YES];

    NSString *source = [self.inputTextView.text stringByTrimmingCharactersInSet:
        NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (source.length == 0) {
        self.statusLabel.text = @"Anh hãy nhập hoặc dán văn bản trước nhé.";
        return;
    }

    self.translateButton.enabled = NO;
    self.translateButton.alpha = 0.55;
    self.statusLabel.text = @"Đang dịch sang tiếng Việt…";
    self.outputTextView.text = @"";

    [self.translationService translateText:source
                            sourceLanguage:nil
                            targetLanguage:KGTTargetLanguageVietnamese
                                      mode:KGTTranslationModeQuick
                                completion:^(NSString * _Nullable translatedText, BOOL isFinal, NSError * _Nullable error) {
        if (translatedText.length > 0) {
            [self setTranslationOutput:translatedText originalText:source];
        }

        if (error && translatedText.length > 0) {
            self.statusLabel.text = [NSString stringWithFormat:@"Giữ bản dịch hiện có · %@", error.localizedDescription];
        } else if (error) {
            self.statusLabel.text = error.localizedDescription;
            [self showAPISetupHintIfNeeded:error];
        } else if (isFinal) {
            self.statusLabel.text = @"Dịch xong · Tiếng Việt";
        } else {
            self.statusLabel.text = @"Đã có bản dịch nhanh · đang hoàn thiện…";
        }

        if (isFinal) {
            self.translateButton.enabled = YES;
            self.translateButton.alpha = 1.0;
        }
    }];
}

- (void)setTranslationOutput:(NSString *)translatedText originalText:(NSString *)originalText {
    self.outputTextView.text = translatedText.length > 0 ? translatedText : KGTTranslationPlaceholder;
    if (self.overlayCoordinator.isAttached) {
        [self.overlayCoordinator setTranslatedText:self.outputTextView.text originalText:originalText];
    }
}

- (void)showTranslationOverlay {
    NSString *translated = [self.outputTextView.text stringByTrimmingCharactersInSet:
        NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (translated.length == 0 || [translated isEqualToString:KGTTranslationPlaceholder]) {
        self.statusLabel.text = @"Chưa có bản dịch để hiển thị.";
        return;
    }

    NSError *error = nil;
    UIWindow *hostWindow = self.view.window;
    if (!hostWindow || (!self.overlayCoordinator.isAttached &&
        ![self.overlayCoordinator attachToHostWindow:hostWindow error:&error])) {
        [self showMessage:@"Không mở được bảng dịch nổi"
                  message:error.localizedDescription ?: @"Cửa sổ ứng dụng chưa sẵn sàng."];
        return;
    }

    NSString *original = [self.inputTextView.text stringByTrimmingCharactersInSet:
        NSCharacterSet.whitespaceAndNewlineCharacterSet];
    [self.overlayCoordinator setTranslatedText:translated originalText:original];
    [self.overlayCoordinator setPanelVisible:YES];
    self.statusLabel.text = @"Bảng dịch nổi đang hiển thị trong Kyo Demo Lab.";
    [self.overlayButton setTitle:@"Đã bật bảng dịch nổi" forState:UIControlStateNormal];
}

- (void)copyTranslation {
    NSString *translated = self.outputTextView.text ?: @"";
    if (translated.length == 0 || [translated isEqualToString:KGTTranslationPlaceholder]) {
        self.statusLabel.text = @"Chưa có bản dịch để chép.";
        return;
    }
    UIPasteboard.generalPasteboard.string = translated;
    self.statusLabel.text = @"Đã chép bản dịch.";
}

- (void)showAPISetupHintIfNeeded:(NSError *)error {
    NSString *message = error.localizedDescription ?: @"Chưa có kết nối dịch.";
    if ([message localizedCaseInsensitiveContainsString:@"profile"] ||
        [message localizedCaseInsensitiveContainsString:@"credential"] ||
        [message localizedCaseInsensitiveContainsString:@"keychain"]) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Chưa cài dịch vụ AI"
                                                                       message:@"Mở Cài API ở góc trên, chọn một dịch vụ, nhập API key và Model ID rồi lưu. Kyo sẽ tự tạo kết nối Dịch nhanh sang Tiếng Việt."
                                                                preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"Để sau" style:UIAlertActionStyleCancel handler:nil]];
        [alert addAction:[UIAlertAction actionWithTitle:@"Cài API" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
            [self openAPIManager];
        }]];
        [self presentViewController:alert animated:YES completion:nil];
    }
}

- (void)showMessage:(NSString *)title message:(NSString *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                   message:message
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)viewWillDisappear:(BOOL)animated {
    [super viewWillDisappear:animated];
    if (self.overlayCoordinator.isAttached) {
        [self.overlayCoordinator detach];
        [self.overlayButton setTitle:@"Hiển thị nổi" forState:UIControlStateNormal];
    }
}

@end
