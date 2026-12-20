#import "KGTNonJailbreakCaptureViewController.h"
#import <objc/runtime.h>
#import <ReplayKit/ReplayKit.h>
#import <AVKit/AVKit.h>
#import <AVFoundation/AVFoundation.h>
#import <CoreFoundation/CoreFoundation.h>
#import "../Core/KGTTranslationService.h"
#import "../Core/KGTTranslationProvider.h"
#import "../Presentation/KGTTranslationPiPController.h"
#import "../../NonJailbreak/Shared/KGTBroadcastShared.h"
#import "KGTAPIManagerViewController.h"

@interface KGTNonJailbreakCaptureViewController ()
@property (nonatomic, strong) KGTTranslationService *translationService;
@property (nonatomic, strong) KGTTranslationPiPController *pipController;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UILabel *sourceLabel;
@property (nonatomic, strong) UILabel *translationLabel;
@property (nonatomic, strong) UIView *pipPreviewView;
@property (nonatomic, strong) RPSystemBroadcastPickerView *broadcastPicker;
@property (nonatomic, strong) UISlider *scanXSlider;
@property (nonatomic, strong) UISlider *scanYSlider;
@property (nonatomic, strong) UISlider *scanWidthSlider;
@property (nonatomic, strong) UISlider *scanHeightSlider;
@property (nonatomic, strong) UISwitch *autoReadSwitch;
@property (nonatomic, strong) AVSpeechSynthesizer *speechSynthesizer;
@property (nonatomic, copy) NSString *lastRequestedSourceText;
@property (nonatomic, copy) NSString *lastTranslation;
@property (nonatomic) CGRect scanRegion;
- (void)readLatestBroadcastOCR;
@end

static void KGTBroadcastOCRDidUpdate(CFNotificationCenterRef center,
                                     void *observer,
                                     CFStringRef name,
                                     const void *object,
                                     CFDictionaryRef userInfo) {
    (void)center; (void)name; (void)object; (void)userInfo;
    KGTNonJailbreakCaptureViewController *controller =
        (__bridge KGTNonJailbreakCaptureViewController *)observer;
    dispatch_async(dispatch_get_main_queue(), ^{
        [controller readLatestBroadcastOCR];
    });
}
@implementation KGTNonJailbreakCaptureViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Kyo · Quét game";
    self.view.backgroundColor = [UIColor colorWithRed:0.018 green:0.032 blue:0.060 alpha:1.0];
    self.translationService = [[KGTTranslationService alloc] init];
    self.pipController = [[KGTTranslationPiPController alloc] init];
    self.speechSynthesizer = [[AVSpeechSynthesizer alloc] init];
    self.lastRequestedSourceText = @"";
    self.lastTranslation = @"";
    [self restoreScanRegion];

    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc]
        initWithTitle:@"Cài API" style:UIBarButtonItemStylePlain
        target:self action:@selector(openAPIManager)];

    UIScrollView *scroll = [[UIScrollView alloc] init];
    scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:scroll];
    UIStackView *stack = [[UIStackView alloc] init];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 13.0;
    [scroll addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [scroll.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor],
        [scroll.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor],
        [scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor],
        [scroll.bottomAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.bottomAnchor],
        [stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:18],
        [stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-18],
        [stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:18],
        [stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-24],
        [stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-36]
    ]];

    [stack addArrangedSubview:[self label:@"DỊCH TRỰC TIẾP KHI CHƠI" size:10 color:[UIColor colorWithRed:0.52 green:0.78 blue:1 alpha:1] weight:UIFontWeightBold]];
    UILabel *title = [self label:@"Quét màn hình game" size:26 color:UIColor.whiteColor weight:UIFontWeightBold];
    [stack addArrangedSubview:title];
    UILabel *intro = [self label:@"Kyo nhận khung hình qua phiên phát màn hình do anh chủ động bật, chỉ OCR vùng chọn rồi dịch chữ mới sang tiếng Việt." size:13 color:[UIColor colorWithWhite:1 alpha:0.68] weight:UIFontWeightRegular];
    [stack addArrangedSubview:intro];

    UIView *broadcastCard = [self card];
    UIStackView *broadcastStack = [[UIStackView alloc] init];
    broadcastStack.translatesAutoresizingMaskIntoConstraints = NO;
    broadcastStack.axis = UILayoutConstraintAxisHorizontal;
    broadcastStack.alignment = UIStackViewAlignmentCenter;
    broadcastStack.spacing = 12;
    UILabel *broadcastCopy = [self label:@"Bắt đầu quét màn hình\nChọn Kyo Screen Reader trong bảng phát của iOS." size:14 color:UIColor.whiteColor weight:UIFontWeightSemibold];
    broadcastCopy.numberOfLines = 0;
    [broadcastStack addArrangedSubview:broadcastCopy];
    self.broadcastPicker = [[RPSystemBroadcastPickerView alloc] initWithFrame:CGRectMake(0, 0, 58, 58)];
    self.broadcastPicker.preferredExtension = @"com.kyo.gametranslator.demo.broadcast";
    self.broadcastPicker.showsMicrophoneButton = NO;
    self.broadcastPicker.backgroundColor = [UIColor colorWithRed:0.20 green:0.46 blue:0.75 alpha:1.0];
    self.broadcastPicker.layer.cornerRadius = 14;
    [broadcastStack addArrangedSubview:self.broadcastPicker];
    [broadcastCard addSubview:broadcastStack];
    [NSLayoutConstraint activateConstraints:@[
        [broadcastStack.leadingAnchor constraintEqualToAnchor:broadcastCard.leadingAnchor constant:14],
        [broadcastStack.trailingAnchor constraintEqualToAnchor:broadcastCard.trailingAnchor constant:-14],
        [broadcastStack.topAnchor constraintEqualToAnchor:broadcastCard.topAnchor constant:14],
        [broadcastStack.bottomAnchor constraintEqualToAnchor:broadcastCard.bottomAnchor constant:-14],
        [self.broadcastPicker.widthAnchor constraintEqualToConstant:58],
        [self.broadcastPicker.heightAnchor constraintEqualToConstant:58]
    ]];
    [stack addArrangedSubview:broadcastCard];

    [stack addArrangedSubview:[self section:@"VÙNG QUÉT OCR"]];
    UILabel *regionHint = [self label:@"Điều chỉnh tỉ lệ vùng chữ trước khi bắt đầu phát. Tọa độ tính theo màn hình (0–100%). Mặc định ưu tiên vùng hội thoại phía dưới." size:12 color:[UIColor colorWithWhite:1 alpha:0.60] weight:UIFontWeightRegular];
    [stack addArrangedSubview:regionHint];
    self.scanXSlider = [self addSliderToStack:stack title:@"Vị trí ngang" value:self.scanRegion.origin.x minimum:0 maximum:0.75];
    self.scanYSlider = [self addSliderToStack:stack title:@"Vị trí dọc" value:self.scanRegion.origin.y minimum:0 maximum:0.85];
    self.scanWidthSlider = [self addSliderToStack:stack title:@"Chiều rộng" value:self.scanRegion.size.width minimum:0.20 maximum:1.0];
    self.scanHeightSlider = [self addSliderToStack:stack title:@"Chiều cao" value:self.scanRegion.size.height minimum:0.10 maximum:0.80];
    [self.scanXSlider addTarget:self action:@selector(scanRegionChanged) forControlEvents:UIControlEventValueChanged];
    [self.scanYSlider addTarget:self action:@selector(scanRegionChanged) forControlEvents:UIControlEventValueChanged];
    [self.scanWidthSlider addTarget:self action:@selector(scanRegionChanged) forControlEvents:UIControlEventValueChanged];
    [self.scanHeightSlider addTarget:self action:@selector(scanRegionChanged) forControlEvents:UIControlEventValueChanged];

    [stack addArrangedSubview:[self section:@"BẢN DỊCH TIẾNG VIỆT"]];
    self.sourceLabel = [self label:@"Chưa nhận được văn bản từ game." size:12 color:[UIColor colorWithWhite:1 alpha:0.50] weight:UIFontWeightRegular];
    self.sourceLabel.numberOfLines = 0;
    [stack addArrangedSubview:self.sourceLabel];
    self.translationLabel = [self label:@"Bản dịch sẽ xuất hiện tại đây." size:18 color:UIColor.whiteColor weight:UIFontWeightSemibold];
    self.translationLabel.numberOfLines = 0;
    self.translationLabel.backgroundColor = [UIColor colorWithRed:0.08 green:0.14 blue:0.23 alpha:0.92];
    self.translationLabel.layer.cornerRadius = 16;
    self.translationLabel.layer.masksToBounds = YES;
    self.translationLabel.layoutMargins = UIEdgeInsetsMake(14, 14, 14, 14);
    [stack addArrangedSubview:self.translationLabel];

    UIStackView *speechRow = [[UIStackView alloc] init];
    speechRow.axis = UILayoutConstraintAxisHorizontal;
    speechRow.alignment = UIStackViewAlignmentCenter;
    speechRow.distribution = UIStackViewDistributionEqualSpacing;
    [speechRow addArrangedSubview:[self label:@"Tự đọc bản dịch" size:13 color:UIColor.whiteColor weight:UIFontWeightSemibold]];
    self.autoReadSwitch = [[UISwitch alloc] init];
    [speechRow addArrangedSubview:self.autoReadSwitch];
    [stack addArrangedSubview:speechRow];

    [stack addArrangedSubview:[self section:@"CỬA SỔ DỊCH NỔI"]];
    self.pipPreviewView = [self card];
    self.pipPreviewView.translatesAutoresizingMaskIntoConstraints = NO;
    [self.pipPreviewView.heightAnchor constraintEqualToConstant:142].active = YES;
    [stack addArrangedSubview:self.pipPreviewView];
    [self.pipController attachPreviewToView:self.pipPreviewView];

    UIButton *pipButton = [self primaryButton:@"Mở cửa sổ dịch nổi (PiP)"];
    [pipButton addTarget:self action:@selector(startPiP) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:pipButton];

    self.statusLabel = [self label:@"Sẵn sàng · Chưa bắt đầu phát màn hình." size:11 color:[UIColor colorWithWhite:1 alpha:0.60] weight:UIFontWeightRegular];
    self.statusLabel.numberOfLines = 0;
    [stack addArrangedSubview:self.statusLabel];

    CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
        (__bridge const void *)self, KGTBroadcastOCRDidUpdate,
        KGTBroadcastDarwinNotificationName, NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
    [self scanRegionChanged];
    [self readLatestBroadcastOCR];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self.pipController attachPreviewToView:self.pipPreviewView];
}

- (void)dealloc {
    CFNotificationCenterRemoveObserver(CFNotificationCenterGetDarwinNotifyCenter(),
        (__bridge const void *)self, KGTBroadcastDarwinNotificationName, NULL);
}

- (UILabel *)label:(NSString *)text size:(CGFloat)size color:(UIColor *)color weight:(UIFontWeight)weight {
    UILabel *label = [[UILabel alloc] init];
    label.translatesAutoresizingMaskIntoConstraints = NO;
    label.text = text;
    label.textColor = color;
    label.font = [UIFont systemFontOfSize:size weight:weight];
    label.numberOfLines = 0;
    return label;
}

- (UILabel *)section:(NSString *)text {
    return [self label:text size:10 color:[UIColor colorWithWhite:1 alpha:0.55] weight:UIFontWeightBold];
}

- (UIView *)card {
    UIView *view = [[UIView alloc] init];
    view.translatesAutoresizingMaskIntoConstraints = NO;
    view.backgroundColor = [UIColor colorWithRed:0.07 green:0.12 blue:0.20 alpha:0.92];
    view.layer.cornerRadius = 16;
    view.layer.borderWidth = 1;
    view.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.13].CGColor;
    return view;
}

- (UIButton *)primaryButton:(NSString *)title {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    button.translatesAutoresizingMaskIntoConstraints = NO;
    button.backgroundColor = [UIColor colorWithRed:0.20 green:0.45 blue:0.74 alpha:1];
    button.layer.cornerRadius = 13;
    [button setTitle:title forState:UIControlStateNormal];
    [button setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    button.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightBold];
    [button.heightAnchor constraintEqualToConstant:48].active = YES;
    return button;
}

- (UISlider *)addSliderToStack:(UIStackView *)stack
                         title:(NSString *)title
                         value:(float)value
                       minimum:(float)minimum
                       maximum:(float)maximum {
    UILabel *label = [self label:[NSString stringWithFormat:@"%@ · %.0f%%", title, value * 100.0]
                            size:11 color:[UIColor colorWithWhite:1 alpha:0.72] weight:UIFontWeightMedium];
    [stack addArrangedSubview:label];
    UISlider *slider = [[UISlider alloc] init];
    slider.translatesAutoresizingMaskIntoConstraints = NO;
    slider.minimumValue = minimum;
    slider.maximumValue = maximum;
    slider.value = value;
    [stack addArrangedSubview:slider];
    objc_setAssociatedObject(slider, "kgt_region_label", label, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
    objc_setAssociatedObject(slider, "kgt_region_title", title, OBJC_ASSOCIATION_COPY_NONATOMIC);
    return slider;
}

- (void)restoreScanRegion {
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:KGTBroadcastAppGroupIdentifier];
    NSDictionary *saved = [defaults dictionaryForKey:KGTBroadcastScanRegionDefaultsKey];
    if (saved) {
        CGFloat savedHeight = [saved[@"height"] doubleValue];
        CGFloat visionY = [saved[@"y"] doubleValue];
        self.scanRegion = CGRectMake([saved[@"x"] doubleValue],
                                     1.0 - visionY - savedHeight,
                                     [saved[@"width"] doubleValue], savedHeight);
    } else {
        self.scanRegion = CGRectMake(0.05, 0.55, 0.90, 0.40);
    }
}

- (void)scanRegionChanged {
    CGFloat width = MIN(self.scanWidthSlider.value, 1.0 - self.scanXSlider.value);
    CGFloat height = MIN(self.scanHeightSlider.value, 1.0 - self.scanYSlider.value);
    self.scanWidthSlider.value = width;\n    self.scanHeightSlider.value = height;\n    self.scanRegion = CGRectMake(self.scanXSlider.value, self.scanYSlider.value, width, height);

    NSArray<UISlider *> *sliders = @[self.scanXSlider, self.scanYSlider, self.scanWidthSlider, self.scanHeightSlider];
    NSArray<NSString *> *titles = @[@"Vị trí ngang", @"Vị trí dọc từ mép trên", @"Chiều rộng", @"Chiều cao"];
    for (NSUInteger index = 0; index < sliders.count; index++) {
        UILabel *label = objc_getAssociatedObject(sliders[index], "kgt_region_label");
        label.text = [NSString stringWithFormat:@"%@ · %.0f%%", titles[index], sliders[index].value * 100.0];
    }

    NSDictionary *region = @{@"x": @(self.scanRegion.origin.x),
                             @"y": @(1.0 - self.scanRegion.origin.y - self.scanRegion.size.height),
                             @"width": @(self.scanRegion.size.width),
                             @"height": @(self.scanRegion.size.height)};
    NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:KGTBroadcastAppGroupIdentifier];
    [defaults setObject:region forKey:KGTBroadcastScanRegionDefaultsKey];
    [defaults synchronize];
}

- (void)readLatestBroadcastOCR {
    NSURL *containerURL = KGTBroadcastSharedContainerURL();
    if (!containerURL) {
        self.statusLabel.text = @"Không mở được App Group. Bản ký cài đặt cần entitlement group.com.kyo.gametranslator cho cả app và extension.";
        return;
    }
    NSURL *fileURL = [containerURL URLByAppendingPathComponent:KGTBroadcastLatestOCRFileName];
    NSData *data = [NSData dataWithContentsOfURL:fileURL];
    if (!data) return;
    NSDictionary *payload = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingMutableContainers error:nil];
    if (![payload isKindOfClass:NSDictionary.class]) return;

    NSString *state = [payload[@"state"] isKindOfClass:NSString.class] ? payload[@"state"] : @"";
    NSString *source = [payload[@"sourceText"] isKindOfClass:NSString.class] ? payload[@"sourceText"] : @"";
    if ([state isEqualToString:@"started"]) {
        self.statusLabel.text = @"Đang nhận màn hình · chờ chữ trong vùng quét…";
    } else if ([state isEqualToString:@"paused"]) {
        self.statusLabel.text = @"Phát màn hình đang tạm dừng.";
    } else if ([state isEqualToString:@"stopped"]) {
        self.statusLabel.text = @"Đã dừng phát màn hình.";
    } else if ([state isEqualToString:@"error"]) {
        self.statusLabel.text = payload[@"error"] ?: @"Lỗi khi nhận diện màn hình.";
    }

    if (source.length == 0 || [source isEqualToString:self.lastRequestedSourceText]) return;
    self.lastRequestedSourceText = source;
    self.sourceLabel.text = [NSString stringWithFormat:@"Văn bản OCR:\n%@", source];
    self.statusLabel.text = @"Đã nhận chữ · đang dịch sang tiếng Việt…";

    __weak typeof(self) weakSelf = self;
    [self.translationService translateText:source
                            sourceLanguage:nil
                            targetLanguage:@"vi"
                                      mode:KGTTranslationModeQuick
                                completion:^(NSString * _Nullable translatedText, BOOL isFinal, NSError * _Nullable error) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) return;
        if (translatedText.length > 0) {
            self.lastTranslation = translatedText;
            self.translationLabel.text = translatedText;
            [self.pipController updateTranslationText:translatedText];
            if (isFinal && self.autoReadSwitch.isOn) {
                AVSpeechUtterance *utterance = [[AVSpeechUtterance alloc] initWithString:translatedText];
                utterance.voice = [AVSpeechSynthesisVoice voiceWithLanguage:@"vi-VN"];
                utterance.rate = AVSpeechUtteranceDefaultSpeechRate;
                [self.speechSynthesizer speakUtterance:utterance];
            }
            NSUserDefaults *defaults = [[NSUserDefaults alloc] initWithSuiteName:KGTBroadcastAppGroupIdentifier];
            [defaults setObject:translatedText forKey:@"KGTBroadcastLastTranslation"];
            [defaults synchronize];
        }
        if (error && translatedText.length == 0) {
            self.statusLabel.text = [NSString stringWithFormat:@"Chưa dịch được: %@", error.localizedDescription];
        } else if (isFinal) {
            self.statusLabel.text = @"Đã cập nhật bản dịch · Tiếng Việt.";
        } else {
            self.statusLabel.text = @"Đã có bản dịch nhanh · đang hoàn thiện…";
        }
    }];
}

- (void)startPiP {
    NSError *error = nil;
    if (![self.pipController startPictureInPictureWithError:&error]) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Chưa mở được cửa sổ nổi"
            message:error.localizedDescription ?: @"PiP chưa sẵn sàng." preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }
    self.statusLabel.text = @"PiP đang khởi động. Sau khi cửa sổ dịch xuất hiện, anh có thể chuyển sang game.";
}

- (void)openAPIManager {
    KGTAPIManagerViewController *controller =
        [[KGTAPIManagerViewController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    [self.navigationController pushViewController:controller animated:YES];
}

@end
