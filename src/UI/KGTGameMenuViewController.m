#import "KGTGameMenuViewController.h"

@interface KGTGameMenuViewController ()
@property (nonatomic) BOOL isScanning;
@property (nonatomic, strong) UILabel *scanStateLabel;
@property (nonatomic, strong) UILabel *ocrStatusLabel;
@property (nonatomic, strong) UILabel *recognizedLabel;
@property (nonatomic, strong) UILabel *translatedLabel;
@property (nonatomic, strong) UILabel *errorLabel;
@property (nonatomic, strong) UILabel *modeLabel;
@property (nonatomic, strong) UIButton *scanToggleButton;
@property (nonatomic, strong) UILabel *scanToggleTitleLabel;
@end

@implementation KGTGameMenuViewController

- (instancetype)initWithScanState:(NSString *)scanState
                       ocrStatus:(NSString *)ocrStatus
                  recognizedText:(NSString *)recognizedText
                   translatedText:(NSString *)translatedText
             translationErrorText:(NSString *)translationErrorText
                 translationMode:(NSString *)translationMode
                     isScanning:(BOOL)isScanning {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _scanStateText = [scanState copy] ?: @"Đang chờ";
        _ocrStatusText = [ocrStatus copy] ?: @"Đang chờ";
        _recognizedText = [recognizedText copy] ?: @"Chưa nhận được chữ.";
        _translatedText = [translatedText copy] ?: @"Chưa có bản dịch.";
        _translationErrorText = [translationErrorText copy] ?: @"";
        _translationModeText = [translationMode copy] ?: @"Dịch nhanh";
        _isScanning = isScanning;
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"KYO GAME TRANSLATOR";
    self.view.backgroundColor = [UIColor colorWithRed:0.025 green:0.04 blue:0.07 alpha:1.0];
    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc]
        initWithTitle:@"Đóng" style:UIBarButtonItemStylePlain
        target:self action:@selector(closeMenu)];

    UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectZero];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    scroll.alwaysBounceVertical = YES;
    scroll.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    [self.view addSubview:scroll];

    UIStackView *content = [[UIStackView alloc] initWithFrame:CGRectZero];
    content.translatesAutoresizingMaskIntoConstraints = NO;
    content.axis = UILayoutConstraintAxisVertical;
    content.spacing = 14.0;
    content.layoutMargins = UIEdgeInsetsMake(18.0, 16.0, 24.0, 16.0);
    content.layoutMarginsRelativeArrangement = YES;
    [scroll addSubview:content];

    UILabel *intro = [self labelWithText:@"Theo dõi bộ quét và điều khiển Kyo ngay tại đây. Trạng thái OCR không hiển thị đè lên màn hình game." size:13 weight:UIFontWeightRegular color:[UIColor colorWithWhite:1 alpha:0.68]];
    intro.numberOfLines = 0;
    [content addArrangedSubview:intro];

    UIView *statusCard = [self card];
    UIStackView *statusStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    statusStack.translatesAutoresizingMaskIntoConstraints = NO;
    statusStack.axis = UILayoutConstraintAxisVertical;
    statusStack.spacing = 7.0;
    [statusCard addSubview:statusStack];

    UILabel *statusTitle = [self labelWithText:@"TRẠNG THÁI QUÉT" size:11 weight:UIFontWeightBold color:[UIColor colorWithRed:0.45 green:0.78 blue:1 alpha:1]];
    self.scanStateLabel = [self labelWithText:self.scanStateText size:16 weight:UIFontWeightSemibold color:UIColor.whiteColor];
    self.ocrStatusLabel = [self labelWithText:self.ocrStatusText size:13 weight:UIFontWeightRegular color:[UIColor colorWithWhite:1 alpha:0.74]];
    self.modeLabel = [self labelWithText:[NSString stringWithFormat:@"Chế độ dịch: %@", self.translationModeText] size:12 weight:UIFontWeightMedium color:[UIColor colorWithWhite:1 alpha:0.55]];
    [statusStack addArrangedSubview:statusTitle];
    [statusStack addArrangedSubview:self.scanStateLabel];
    [statusStack addArrangedSubview:self.ocrStatusLabel];
    [statusStack addArrangedSubview:self.modeLabel];
    [NSLayoutConstraint activateConstraints:@[
        [statusStack.leadingAnchor constraintEqualToAnchor:statusCard.leadingAnchor constant:14],
        [statusStack.trailingAnchor constraintEqualToAnchor:statusCard.trailingAnchor constant:-14],
        [statusStack.topAnchor constraintEqualToAnchor:statusCard.topAnchor constant:14],
        [statusStack.bottomAnchor constraintEqualToAnchor:statusCard.bottomAnchor constant:-14]
    ]];
    [content addArrangedSubview:statusCard];

    UIView *ocrCard = [self card];
    UIStackView *ocrStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    ocrStack.translatesAutoresizingMaskIntoConstraints = NO;
    ocrStack.axis = UILayoutConstraintAxisVertical;
    ocrStack.spacing = 8.0;
    UILabel *ocrTitle = [self labelWithText:@"VĂN BẢN NHẬN DIỆN GẦN NHẤT" size:11 weight:UIFontWeightBold color:[UIColor colorWithRed:0.45 green:0.78 blue:1 alpha:1]];
    self.recognizedLabel = [self labelWithText:self.recognizedText size:14 weight:UIFontWeightRegular color:UIColor.whiteColor];
    self.recognizedLabel.numberOfLines = 0;
    [ocrStack addArrangedSubview:ocrTitle];
    [ocrStack addArrangedSubview:self.recognizedLabel];
    [ocrCard addSubview:ocrStack];
    [NSLayoutConstraint activateConstraints:@[
        [ocrStack.leadingAnchor constraintEqualToAnchor:ocrCard.leadingAnchor constant:14],
        [ocrStack.trailingAnchor constraintEqualToAnchor:ocrCard.trailingAnchor constant:-14],
        [ocrStack.topAnchor constraintEqualToAnchor:ocrCard.topAnchor constant:14],
        [ocrStack.bottomAnchor constraintEqualToAnchor:ocrCard.bottomAnchor constant:-14]
    ]];
    [content addArrangedSubview:ocrCard];

    UIView *translationCard = [self card];
    UIStackView *translationStack = [[UIStackView alloc] initWithFrame:CGRectZero];
    translationStack.translatesAutoresizingMaskIntoConstraints = NO;
    translationStack.axis = UILayoutConstraintAxisVertical;
    translationStack.spacing = 8.0;
    UILabel *translationTitle = [self labelWithText:@"BẢN DỊCH GẦN NHẤT" size:11 weight:UIFontWeightBold color:[UIColor colorWithRed:0.48 green:0.9 blue:0.7 alpha:1]];
    self.translatedLabel = [self labelWithText:self.translatedText size:15 weight:UIFontWeightMedium color:UIColor.whiteColor];
    self.translatedLabel.numberOfLines = 0;
    self.errorLabel = [self labelWithText:self.translationErrorText size:12 weight:UIFontWeightRegular color:[UIColor colorWithRed:1 green:0.55 blue:0.52 alpha:1]];
    self.errorLabel.numberOfLines = 0;
    self.errorLabel.hidden = self.translationErrorText.length == 0;
    [translationStack addArrangedSubview:translationTitle];
    [translationStack addArrangedSubview:self.translatedLabel];
    [translationStack addArrangedSubview:self.errorLabel];
    [translationCard addSubview:translationStack];
    [NSLayoutConstraint activateConstraints:@[
        [translationStack.leadingAnchor constraintEqualToAnchor:translationCard.leadingAnchor constant:14],
        [translationStack.trailingAnchor constraintEqualToAnchor:translationCard.trailingAnchor constant:-14],
        [translationStack.topAnchor constraintEqualToAnchor:translationCard.topAnchor constant:14],
        [translationStack.bottomAnchor constraintEqualToAnchor:translationCard.bottomAnchor constant:-14]
    ]];
    [content addArrangedSubview:translationCard];

    UILabel *actionsTitle = [self labelWithText:@"ĐIỀU KHIỂN" size:11 weight:UIFontWeightBold color:[UIColor colorWithWhite:1 alpha:0.6]];
    [content addArrangedSubview:actionsTitle];

    [content addArrangedSubview:[self actionButton:@"Cài đặt hiển thị" subtitle:@"Xem trước vị trí bản dịch, căn chữ và kéo thả khung" selector:@selector(openDisplaySettings)]];
    [content addArrangedSubview:[self actionButton:@"Dịch vụ / API và Model" subtitle:@"Thêm nhiều API key, chọn model và cấu hình đang dùng" selector:@selector(openAPI)]];
    [content addArrangedSubview:[self actionButton:@"Ngữ cảnh AI" subtitle:@"Thiết lập thông tin game, nhân vật và cách xưng hô" selector:@selector(openAIContext)]];
    self.scanToggleButton = [self actionButton:self.isScanning ? @"Tạm dừng quét" : @"Tiếp tục quét" subtitle:@"Bật hoặc tạm dừng OCR trong vùng đã chọn" selector:@selector(toggleScanning)];
    [content addArrangedSubview:self.scanToggleButton];
    [content addArrangedSubview:[self actionButton:@"Quét lại ngay" subtitle:@"Thực hiện một lượt nhận diện ngay lập tức" selector:@selector(rescan)]];
    [content addArrangedSubview:[self actionButton:@"Đặt lại hai vùng" subtitle:@"Đưa khung quét và khung bản dịch về vị trí mặc định" selector:@selector(resetFrames)]];
    [content addArrangedSubview:[self actionButton:@"Chế độ dịch" subtitle:@"Chọn Dịch nhanh, AI ngữ cảnh hoặc Kết hợp" selector:@selector(chooseMode)]];
    [content addArrangedSubview:[self actionButton:@"Sao chép log chẩn đoán" subtitle:@"Log không chứa API key, văn bản OCR hoặc nội dung yêu cầu" selector:@selector(exportDiagnostics)]];

    [NSLayoutConstraint activateConstraints:@[
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor],
        [scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor],
        [content.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor],
        [content.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor],
        [content.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor],
        [content.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor],
        [content.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor]
    ]];
}

- (void)updateLiveStateWithScanState:(NSString *)scanState
                              ocrStatus:(NSString *)ocrStatus
                         recognizedText:(NSString *)recognizedText
                          translatedText:(NSString *)translatedText
                    translationErrorText:(NSString *)translationErrorText
                        translationMode:(NSString *)translationMode
                            isScanning:(BOOL)isScanning {
    self.scanStateText = [scanState copy] ?: @"Đang chờ";
    self.ocrStatusText = [ocrStatus copy] ?: @"Đang chờ";
    self.recognizedText = [recognizedText copy] ?: @"Chưa nhận được chữ.";
    self.translatedText = [translatedText copy] ?: @"Chưa có bản dịch.";
    self.translationErrorText = [translationErrorText copy] ?: @"";
    self.translationModeText = [translationMode copy] ?: @"Dịch nhanh";
    self.isScanning = isScanning;

    self.scanStateLabel.text = self.scanStateText;
    self.ocrStatusLabel.text = self.ocrStatusText;
    self.recognizedLabel.text = self.recognizedText;
    self.translatedLabel.text = self.translatedText;
    self.errorLabel.text = self.translationErrorText;
    self.errorLabel.hidden = self.translationErrorText.length == 0;
    self.modeLabel.text = [NSString stringWithFormat:@"Chế độ dịch: %@", self.translationModeText];
    self.scanToggleTitleLabel.text = self.isScanning ? @"Tạm dừng quét" : @"Tiếp tục quét";
}

- (UILabel *)labelWithText:(NSString *)text size:(CGFloat)size weight:(UIFontWeight)weight color:(UIColor *)color {
    UILabel *label = [[UILabel alloc] initWithFrame:CGRectZero];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.text = text;
    label.font = [UIFont systemFontOfSize:size weight:weight];
    label.textColor = color;
    label.numberOfLines = 0;
    return label;
}

- (UIView *)card {
    UIView *view = [[UIView alloc] initWithFrame:CGRectZero];
    view.translatesAutoresizingMaskIntoConstraints = NO;
    view.backgroundColor = [UIColor colorWithWhite:1 alpha:0.055];
    view.layer.cornerRadius = 14.0;
    view.layer.borderWidth = 1.0;
    view.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.09].CGColor;
    return view;
}

- (UIButton *)actionButton:(NSString *)title subtitle:(NSString *)subtitle selector:(SEL)selector {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    button.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
    button.backgroundColor = [UIColor colorWithWhite:1 alpha:0.055];
    button.layer.cornerRadius = 14.0;
    button.layer.borderWidth = 1.0;
    button.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.09].CGColor;

    UILabel *titleLabel = [self labelWithText:title size:14 weight:UIFontWeightSemibold color:UIColor.whiteColor];
    if (selector == @selector(toggleScanning)) self.scanToggleTitleLabel = titleLabel;
    UILabel *subtitleLabel = [self labelWithText:subtitle size:11.5 weight:UIFontWeightRegular color:[UIColor colorWithWhite:1 alpha:0.55]];
    subtitleLabel.numberOfLines = 2;
    UIStackView *labels = [[UIStackView alloc] initWithArrangedSubviews:@[titleLabel, subtitleLabel]];
    labels.translatesAutoresizingMaskIntoConstraints = NO;
    labels.axis = UILayoutConstraintAxisVertical;
    labels.spacing = 4.0;
    [button addSubview:labels];

    UILabel *chevron = [self labelWithText:@"›" size:25 weight:UIFontWeightLight color:[UIColor colorWithWhite:1 alpha:0.52]];
    chevron.textAlignment = NSTextAlignmentCenter;
    [button addSubview:chevron];

    [NSLayoutConstraint activateConstraints:@[
        [labels.leadingAnchor constraintEqualToAnchor:button.leadingAnchor constant:14.0],
        [labels.trailingAnchor constraintEqualToAnchor:chevron.leadingAnchor constant:-10.0],
        [labels.centerYAnchor constraintEqualToAnchor:button.centerYAnchor],
        [chevron.trailingAnchor constraintEqualToAnchor:button.trailingAnchor constant:-13.0],
        [chevron.centerYAnchor constraintEqualToAnchor:button.centerYAnchor],
        [chevron.widthAnchor constraintEqualToConstant:18.0],
        [button.heightAnchor constraintGreaterThanOrEqualToConstant:64.0]
    ]];
    button.accessibilityLabel = [NSString stringWithFormat:@"%@. %@", title, subtitle];
    [button addTarget:self action:selector forControlEvents:UIControlEventTouchUpInside];
    return button;
}

- (void)exportDiagnostics {
    NSString *log = self.diagnosticsTextHandler ? self.diagnosticsTextHandler() : nil;
    UIPasteboard.generalPasteboard.string = log.length > 0
        ? log : @"Kyo Game Translator diagnostic log\nNo diagnostic events recorded.";

    UIAlertController *alert = [UIAlertController
        alertControllerWithTitle:@"Đã sao chép log"
        message:@"Log chẩn đoán đã được sao chép. Log không chứa API key, văn bản OCR hay nội dung yêu cầu. Anh có thể dán log vào cuộc trò chuyện để em kiểm tra."
        preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

- (void)closeMenu {
    [self dismissViewControllerAnimated:YES completion:nil];
}
- (void)openDisplaySettings { if (self.openDisplaySettingsHandler) self.openDisplaySettingsHandler(); }
- (void)openAPI { if (self.openAPIHandler) self.openAPIHandler(); }
- (void)openAIContext { if (self.openAIContextHandler) self.openAIContextHandler(); }
- (void)toggleScanning { if (self.toggleScanningHandler) self.toggleScanningHandler(); }
- (void)rescan { if (self.rescanHandler) self.rescanHandler(); }
- (void)resetFrames { if (self.resetFramesHandler) self.resetFramesHandler(); }
- (void)chooseMode { if (self.chooseModeHandler) self.chooseModeHandler(); }

@end
