#import "KGTFloatingPanelView.h"

@interface KGTFloatingPanelView ()
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UILabel *translationLabel;
@property (nonatomic, strong) UILabel *originalLabel;
@property (nonatomic, strong) UIButton *originalButton;
@property (nonatomic, copy) NSString *translatedText;
@property (nonatomic, copy) NSString *originalText;
@property (nonatomic) BOOL showsOriginalText;
@end

@implementation KGTFloatingPanelView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        [self buildView];
    }
    return self;
}

- (instancetype)initWithCoder:(NSCoder *)coder {
    self = [super initWithCoder:coder];
    if (self) {
        [self buildView];
    }
    return self;
}

- (void)buildView {
    self.translatesAutoresizingMaskIntoConstraints = NO;
    self.backgroundColor = [UIColor clearColor];
    self.layer.cornerRadius = 18.0;
    self.layer.borderWidth = 1.0;
    self.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.18].CGColor;
    self.clipsToBounds = YES;
    self.accessibilityLabel = @"Kyo Game Translator";

    UIBlurEffect *blur = [UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterialDark];
    UIVisualEffectView *effectView = [[UIVisualEffectView alloc] initWithEffect:blur];
    effectView.translatesAutoresizingMaskIntoConstraints = NO;
    [self addSubview:effectView];

    [NSLayoutConstraint activateConstraints:@[
        [effectView.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [effectView.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
        [effectView.topAnchor constraintEqualToAnchor:self.topAnchor],
        [effectView.bottomAnchor constraintEqualToAnchor:self.bottomAnchor]
    ]];

    UIView *content = effectView.contentView;
    UIStackView *stack = [[UIStackView alloc] init];
    stack.translatesAutoresizingMaskIntoConstraints = NO;
    stack.axis = UILayoutConstraintAxisVertical;
    stack.spacing = 8.0;
    stack.layoutMargins = UIEdgeInsetsMake(12.0, 14.0, 12.0, 14.0);
    stack.layoutMarginsRelativeArrangement = YES;
    [content addSubview:stack];

    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:content.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:content.trailingAnchor],
        [stack.topAnchor constraintEqualToAnchor:content.topAnchor],
        [stack.bottomAnchor constraintEqualToAnchor:content.bottomAnchor]
    ]];

    self.titleLabel = [[UILabel alloc] init];
    self.titleLabel.text = @"KYO TRANSLATION";
    self.titleLabel.font = [UIFont systemFontOfSize:10.0 weight:UIFontWeightBold];
    self.titleLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.62];

    self.translationLabel = [[UILabel alloc] init];
    self.translationLabel.numberOfLines = 0;
    self.translationLabel.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightMedium];
    self.translationLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.96];
    self.translationLabel.text = @"Translation will appear here.";

    self.originalLabel = [[UILabel alloc] init];
    self.originalLabel.numberOfLines = 0;
    self.originalLabel.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightRegular];
    self.originalLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.68];
    self.originalLabel.hidden = YES;

    self.originalButton = [UIButton buttonWithType:UIButtonTypeSystem];
    [self.originalButton setTitle:@"Show original" forState:UIControlStateNormal];
    [self.originalButton setTitleColor:[UIColor colorWithRed:0.55 green:0.78 blue:1.0 alpha:1.0]
                              forState:UIControlStateNormal];
    self.originalButton.titleLabel.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightSemibold];
    [self.originalButton addTarget:self
                            action:@selector(toggleOriginalText)
                  forControlEvents:UIControlEventTouchUpInside];

    [stack addArrangedSubview:self.titleLabel];
    [stack addArrangedSubview:self.translationLabel];
    [stack addArrangedSubview:self.originalLabel];
    [stack addArrangedSubview:self.originalButton];

    self.translatedText = @"Translation will appear here.";
    self.originalText = @"";
    self.showsOriginalText = NO;
}

- (void)setTranslatedText:(NSString *)translatedText originalText:(NSString *)originalText {
    self.translatedText = [translatedText copy] ?: @"";
    self.originalText = [originalText copy] ?: @"";
    [self refreshText];
}

- (void)setShowsOriginalText:(BOOL)showsOriginalText {
    _showsOriginalText = showsOriginalText;
    [self refreshText];
}

- (void)toggleOriginalText {
    self.showsOriginalText = !self.showsOriginalText;
}

- (void)refreshText {
    self.translationLabel.text = self.translatedText.length > 0 ? self.translatedText : @"";
    self.originalLabel.text = self.originalText;
    self.originalLabel.hidden = !self.showsOriginalText || self.originalText.length == 0;

    NSString *buttonTitle = self.showsOriginalText ? @"Hide original" : @"Show original";
    [self.originalButton setTitle:buttonTitle forState:UIControlStateNormal];
    self.originalButton.hidden = self.originalText.length == 0;
}

@end
