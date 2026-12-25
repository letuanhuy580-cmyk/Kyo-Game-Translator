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
@property (nonatomic, strong) UISegmentedControl *translationPlacementControl;
@property (nonatomic, strong) UISegmentedControl *translationAlignmentControl;
@property (nonatomic, strong) UIView *translationPreviewCanvas;
@property (nonatomic, strong) UIView *translationPreviewBubble;
@property (nonatomic, strong) UILabel *translationPreviewLabel;
@property (nonatomic, strong) UISegmentedControl *translationColorControl;
@property (nonatomic, strong) UISlider *translationFontSizeSlider;
@property (nonatomic, strong) UILabel *translationFontSizeValueLabel;
@property (nonatomic, strong) UISegmentedControl *translationEffectControl;
- (UIView *)translationLayoutCard;
- (void)updateTranslationPreviewLayout;
- (void)updateTranslationPreviewAppearance;
- (void)notifyTranslationStyleChanged;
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
        _translationPlacement = 2;
        _translationAlignment = 1;
        _translationTextColor = 0;
        _translationFontSize = 19.0;
        _translationTextEffect = 0;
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
    [content addArrangedSubview:[self translationLayoutCard]];

    UILabel *actionsTitle = [self labelWithText:@"ĐIỀU KHIỂN" size:11 weight:UIFontWeightBold color:[UIColor colorWithWhite:1 alpha:0.6]];
    [content addArrangedSubview:actionsTitle];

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

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self updateTranslationPreviewLayout];
}

- (UIView *)translationLayoutCard {
    UIView *layoutCard = [self card];
    UIStackView *stack = [[UIStackView alloc] initWithFrame:CGRectZero];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 9.0;
    [layoutCard addSubview:stack];

    UILabel *title = [self labelWithText:@"BỐ TRÍ BẢN DỊCH" size:11 weight:UIFontWeightBold
                                    color:[UIColor colorWithRed:0.48 green:0.9 blue:0.7 alpha:1]];
    UILabel *placementTitle = [self labelWithText:@"Vị trí khung dịch" size:13 weight:UIFontWeightSemibold color:UIColor.whiteColor];
    self.translationPlacementControl = [[UISegmentedControl alloc]
        initWithItems:@[@"Trái trên", @"Phải trên", @"Giữa"]];
    self.translationPlacementControl.selectedSegmentIndex = MIN(2, MAX(0, self.translationPlacement));
    self.translationPlacementControl.selectedSegmentTintColor = [UIColor colorWithRed:0.12 green:0.52 blue:0.42 alpha:1];
    [self.translationPlacementControl addTarget:self action:@selector(translationPlacementChanged:)
                                forControlEvents:UIControlEventValueChanged];

    UILabel *alignmentTitle = [self labelWithText:@"Căn chữ trong khung" size:13 weight:UIFontWeightSemibold color:UIColor.whiteColor];
    self.translationAlignmentControl = [[UISegmentedControl alloc]
        initWithItems:@[@"Trái", @"Giữa", @"Phải"]];
    self.translationAlignmentControl.selectedSegmentIndex = MIN(2, MAX(0, self.translationAlignment));
    self.translationAlignmentControl.selectedSegmentTintColor = [UIColor colorWithRed:0.12 green:0.52 blue:0.42 alpha:1];
    [self.translationAlignmentControl addTarget:self action:@selector(translationAlignmentChanged:)
                                forControlEvents:UIControlEventValueChanged];

    UILabel *appearanceTitle = [self labelWithText:@"KIỂU CHỮ BẢN DỊCH" size:11 weight:UIFontWeightBold
                                               color:[UIColor colorWithRed:0.48 green:0.9 blue:0.7 alpha:1]];
    UILabel *colorTitle = [self labelWithText:@"Màu chữ" size:13 weight:UIFontWeightSemibold color:UIColor.whiteColor];
    self.translationColorControl = [[UISegmentedControl alloc]
        initWithItems:@[@"Trắng", @"Vàng", @"Lam", @"Lục", @"Hồng"]];
    self.translationColorControl.selectedSegmentIndex = MIN(4, MAX(0, self.translationTextColor));
    self.translationColorControl.selectedSegmentTintColor = [UIColor colorWithRed:0.12 green:0.52 blue:0.42 alpha:1];
    [self.translationColorControl addTarget:self action:@selector(translationColorChanged:)
                           forControlEvents:UIControlEventValueChanged];

    UILabel *fontSizeTitle = [self labelWithText:@"Kích cỡ chữ" size:13 weight:UIFontWeightSemibold color:UIColor.whiteColor];
    self.translationFontSizeValueLabel = [self labelWithText:@"19 pt" size:12 weight:UIFontWeightMedium
                                                        color:[UIColor colorWithWhite:1 alpha:0.72]];
    self.translationFontSizeValueLabel.textAlignment = NSTextAlignmentRight;
    UIStackView *fontSizeHeader = [[UIStackView alloc] initWithArrangedSubviews:@[fontSizeTitle, self.translationFontSizeValueLabel]];
    fontSizeHeader.axis = UILayoutConstraintAxisHorizontal;
    fontSizeHeader.alignment = UIStackViewAlignmentCenter;
    fontSizeHeader.distribution = UIStackViewDistributionFill;
    self.translationFontSizeSlider = [[UISlider alloc] initWithFrame:CGRectZero];
    self.translationFontSizeSlider.minimumValue = 12.0;
    self.translationFontSizeSlider.maximumValue = 32.0;
    self.translationFontSizeSlider.value = MIN(32.0, MAX(12.0, self.translationFontSize));
    self.translationFontSizeSlider.continuous = NO;
    [self.translationFontSizeSlider addTarget:self action:@selector(translationFontSizeChanged:)
                              forControlEvents:UIControlEventValueChanged];

    UILabel *effectTitle = [self labelWithText:@"Hiệu ứng chữ" size:13 weight:UIFontWeightSemibold color:UIColor.whiteColor];
    self.translationEffectControl = [[UISegmentedControl alloc]
        initWithItems:@[@"Bóng", @"Viền", @"Glow", @"Kính", @"Tắt"]];
    self.translationEffectControl.selectedSegmentIndex = MIN(4, MAX(0, self.translationTextEffect));
    self.translationEffectControl.selectedSegmentTintColor = [UIColor colorWithRed:0.12 green:0.52 blue:0.42 alpha:1];
    [self.translationEffectControl addTarget:self action:@selector(translationEffectChanged:)
                             forControlEvents:UIControlEventValueChanged];

    UILabel *previewTitle = [self labelWithText:@"XEM TRƯỚC TRÊN MÀN HÌNH GAME" size:10 weight:UIFontWeightBold
                                            color:[UIColor colorWithWhite:1 alpha:0.62]];
    self.translationPreviewCanvas = [[UIView alloc] initWithFrame:CGRectZero];
    self.translationPreviewCanvas.translatesAutoresizingMaskIntoConstraints = NO;
    self.translationPreviewCanvas.backgroundColor = [UIColor colorWithRed:0.035 green:0.075 blue:0.09 alpha:1];
    self.translationPreviewCanvas.layer.cornerRadius = 10.0;
    self.translationPreviewCanvas.layer.borderWidth = 1.0;
    self.translationPreviewCanvas.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.13].CGColor;
    self.translationPreviewCanvas.clipsToBounds = YES;

    UIVisualEffectView *previewGlass = [[UIVisualEffectView alloc] initWithEffect:nil];
    previewGlass.backgroundColor = [UIColor colorWithRed:0.08 green:0.28 blue:0.31 alpha:0.96];
    previewGlass.layer.cornerRadius = 8.0;
    previewGlass.layer.borderWidth = 1.0;
    previewGlass.layer.borderColor = [UIColor colorWithRed:0.42 green:1.0 blue:0.72 alpha:0.45].CGColor;
    previewGlass.clipsToBounds = YES;
    self.translationPreviewBubble = previewGlass;
    [self.translationPreviewCanvas addSubview:previewGlass];

    self.translationPreviewLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.translationPreviewLabel.text = @"Bản dịch mẫu sẽ hiển thị tại đây.";
    self.translationPreviewLabel.textColor = UIColor.whiteColor;
    self.translationPreviewLabel.font = [UIFont systemFontOfSize:19 weight:UIFontWeightSemibold];
    self.translationPreviewLabel.numberOfLines = 2;
    self.translationPreviewLabel.adjustsFontSizeToFitWidth = YES;
    self.translationPreviewLabel.minimumScaleFactor = 0.55;
    self.translationPreviewLabel.lineBreakMode = NSLineBreakByWordWrapping;
    [previewGlass.contentView addSubview:self.translationPreviewLabel];

    [stack addArrangedSubview:title];
    [stack addArrangedSubview:placementTitle];
    [stack addArrangedSubview:self.translationPlacementControl];
    [stack addArrangedSubview:alignmentTitle];
    [stack addArrangedSubview:self.translationAlignmentControl];
    [stack addArrangedSubview:appearanceTitle];
    [stack addArrangedSubview:colorTitle];
    [stack addArrangedSubview:self.translationColorControl];
    [stack addArrangedSubview:fontSizeHeader];
    [stack addArrangedSubview:self.translationFontSizeSlider];
    [stack addArrangedSubview:effectTitle];
    [stack addArrangedSubview:self.translationEffectControl];
    [stack addArrangedSubview:previewTitle];
    [stack addArrangedSubview:self.translationPreviewCanvas];
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:layoutCard.leadingAnchor constant:14.0],
        [stack.trailingAnchor constraintEqualToAnchor:layoutCard.trailingAnchor constant:-14.0],
        [stack.topAnchor constraintEqualToAnchor:layoutCard.topAnchor constant:14.0],
        [stack.bottomAnchor constraintEqualToAnchor:layoutCard.bottomAnchor constant:-14.0],
        [self.translationPreviewCanvas.heightAnchor constraintEqualToConstant:116.0]
    ]];
    [self updateTranslationPreviewLayout];
    return layoutCard;
}

- (void)updateTranslationPreviewLayout {
    if (!self.translationPreviewCanvas || !self.translationPreviewBubble || !self.translationPreviewLabel) return;
    CGRect area = CGRectInset(self.translationPreviewCanvas.bounds, 8.0, 8.0);
    if (area.size.width <= 0.0 || area.size.height <= 0.0) return;

    CGFloat bubbleWidth = MIN(205.0, area.size.width * 0.64);
    CGFloat bubbleHeight = MIN(58.0, area.size.height - 2.0);
    CGFloat x = area.origin.x;
    CGFloat y = area.origin.y;
    NSInteger placement = self.translationPlacementControl.selectedSegmentIndex;
    if (placement == 1) {
        x = CGRectGetMaxX(area) - bubbleWidth;
    } else if (placement == 2) {
        x = CGRectGetMidX(area) - bubbleWidth * 0.5;
        y = CGRectGetMidY(area) - bubbleHeight * 0.5;
    }
    self.translationPreviewBubble.frame = CGRectMake(x, y, bubbleWidth, bubbleHeight);
    self.translationPreviewLabel.frame = CGRectInset(self.translationPreviewBubble.bounds, 8.0, 6.0);
    NSInteger alignment = self.translationAlignmentControl.selectedSegmentIndex;
    self.translationPreviewLabel.textAlignment = alignment == 0 ? NSTextAlignmentLeft
        : (alignment == 2 ? NSTextAlignmentRight : NSTextAlignmentCenter);
    [self updateTranslationPreviewAppearance];
}

- (UIColor *)translationColorForOption:(NSInteger)option {
    switch (option) {
        case 1: return [UIColor colorWithRed:1.0 green:0.82 blue:0.32 alpha:1.0];
        case 2: return [UIColor colorWithRed:0.38 green:0.86 blue:1.0 alpha:1.0];
        case 3: return [UIColor colorWithRed:0.39 green:0.95 blue:0.68 alpha:1.0];
        case 4: return [UIColor colorWithRed:1.0 green:0.53 blue:0.72 alpha:1.0];
        default: return UIColor.whiteColor;
    }
}

- (void)updateTranslationPreviewAppearance {
    if (!self.translationPreviewBubble || !self.translationPreviewLabel) return;
    NSInteger colorIndex = self.translationColorControl.selectedSegmentIndex;
    NSInteger effect = self.translationEffectControl.selectedSegmentIndex;
    CGFloat size = self.translationFontSizeSlider.value > 0
        ? self.translationFontSizeSlider.value : self.translationFontSize;
    UIColor *color = [self translationColorForOption:colorIndex];
    UIFont *font = [UIFont systemFontOfSize:MIN(32.0, MAX(12.0, size)) weight:UIFontWeightSemibold];
    NSMutableParagraphStyle *paragraph = [[NSMutableParagraphStyle alloc] init];
    paragraph.alignment = self.translationPreviewLabel.textAlignment;
    paragraph.lineBreakMode = NSLineBreakByWordWrapping;
    NSMutableDictionary<NSAttributedStringKey, id> *attributes = [@{
        NSFontAttributeName: font,
        NSForegroundColorAttributeName: color,
        NSParagraphStyleAttributeName: paragraph
    } mutableCopy];

    CALayer *textLayer = self.translationPreviewLabel.layer;
    textLayer.shadowOffset = CGSizeZero;
    textLayer.shadowRadius = 0.0;
    textLayer.shadowOpacity = 0.0;
    textLayer.shadowColor = UIColor.clearColor.CGColor;
    UIVisualEffectView *glass = (UIVisualEffectView *)self.translationPreviewBubble;
    glass.effect = nil;
    glass.backgroundColor = [UIColor colorWithRed:0.08 green:0.28 blue:0.31 alpha:0.96];
    glass.layer.borderWidth = 1.0;
    glass.layer.borderColor = [UIColor colorWithRed:0.42 green:1.0 blue:0.72 alpha:0.45].CGColor;

    switch (effect) {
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
            textLayer.shadowColor = color.CGColor;
            textLayer.shadowRadius = 6.0;
            textLayer.shadowOpacity = 0.95;
            break;
        case 3:
            glass.effect = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterialDark];
            glass.backgroundColor = [UIColor colorWithWhite:1 alpha:0.08];
            glass.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.34].CGColor;
            textLayer.shadowColor = [UIColor colorWithWhite:0 alpha:0.75].CGColor;
            textLayer.shadowOffset = CGSizeMake(0, 1);
            textLayer.shadowRadius = 2.0;
            textLayer.shadowOpacity = 0.75;
            break;
        default:
            break;
    }

    self.translationFontSizeValueLabel.text = [NSString stringWithFormat:@"%.0f pt", size];
    self.translationPreviewLabel.attributedText = [[NSAttributedString alloc]
        initWithString:self.translationPreviewLabel.text ?: @"" attributes:attributes];
}

- (void)notifyTranslationStyleChanged {
    self.translationTextColor = self.translationColorControl.selectedSegmentIndex;
    self.translationFontSize = self.translationFontSizeSlider.value;
    self.translationTextEffect = self.translationEffectControl.selectedSegmentIndex;
    [self updateTranslationPreviewAppearance];
    if (self.translationStyleChangedHandler) {
        self.translationStyleChangedHandler(self.translationTextColor,
            self.translationFontSize, self.translationTextEffect);
    }
}

- (void)translationColorChanged:(UISegmentedControl *)control {
    self.translationTextColor = control.selectedSegmentIndex;
    [self notifyTranslationStyleChanged];
}

- (void)translationFontSizeChanged:(UISlider *)slider {
    self.translationFontSize = slider.value;
    self.translationFontSizeValueLabel.text = [NSString stringWithFormat:@"%.0f pt", slider.value];
    [self notifyTranslationStyleChanged];
}

- (void)translationEffectChanged:(UISegmentedControl *)control {
    self.translationTextEffect = control.selectedSegmentIndex;
    [self notifyTranslationStyleChanged];
}

- (void)translationPlacementChanged:(UISegmentedControl *)control {
    self.translationPlacement = control.selectedSegmentIndex;
    [self updateTranslationPreviewLayout];
    if (self.translationLayoutChangedHandler) {
        self.translationLayoutChangedHandler(self.translationPlacement, self.translationAlignmentControl.selectedSegmentIndex);
    }
}

- (void)translationAlignmentChanged:(UISegmentedControl *)control {
    self.translationAlignment = control.selectedSegmentIndex;
    [self updateTranslationPreviewLayout];
    if (self.translationLayoutChangedHandler) {
        self.translationLayoutChangedHandler(self.translationPlacementControl.selectedSegmentIndex, self.translationAlignment);
    }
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
    self.translationPreviewLabel.text = self.translatedText.length > 0 &&
        ![self.translatedText isEqualToString:@"Chưa có bản dịch."]
        ? self.translatedText : @"Bản dịch mẫu sẽ hiển thị tại đây.";
    [self updateTranslationPreviewLayout];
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
- (void)openAPI { if (self.openAPIHandler) self.openAPIHandler(); }
- (void)openAIContext { if (self.openAIContextHandler) self.openAIContextHandler(); }
- (void)toggleScanning { if (self.toggleScanningHandler) self.toggleScanningHandler(); }
- (void)rescan { if (self.rescanHandler) self.rescanHandler(); }
- (void)resetFrames { if (self.resetFramesHandler) self.resetFramesHandler(); }
- (void)chooseMode { if (self.chooseModeHandler) self.chooseModeHandler(); }

@end
