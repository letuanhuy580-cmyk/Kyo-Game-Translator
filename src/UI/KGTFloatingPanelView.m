#import "KGTFloatingPanelView.h"

@interface KGTFloatingPanelView ()
@property (nonatomic, strong) UILabel *translationLabel;
@property (nonatomic, strong) UILabel *originalLabel;
@property (nonatomic, strong) UIButton *originalButton;
@property (nonatomic, strong) UIButton *collapseButton;
@property (nonatomic, strong, readwrite) UIView *dragHandleView;
@property (nonatomic, copy) NSString *translatedText;
@property (nonatomic, copy) NSString *originalText;
@property (nonatomic) BOOL showsOriginalText;
@property (nonatomic) BOOL collapsed;
@end

@implementation KGTFloatingPanelView
- (instancetype)initWithFrame:(CGRect)frame {
    self=[super initWithFrame:frame]; if(self){[self buildView];} return self;
}
- (instancetype)initWithCoder:(NSCoder *)coder {
    self=[super initWithCoder:coder]; if(self){[self buildView];} return self;
}
- (void)buildView {
    self.translatesAutoresizingMaskIntoConstraints=NO;
    self.backgroundColor=UIColor.clearColor;
    self.layer.cornerRadius=18.0; self.layer.borderWidth=1.0;
    self.layer.borderColor=[UIColor colorWithWhite:1 alpha:0.18].CGColor;
    self.clipsToBounds=YES; self.accessibilityLabel=@"Kyo Game Translator";
    UIVisualEffectView *effect=[[UIVisualEffectView alloc] initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterialDark]];
    effect.translatesAutoresizingMaskIntoConstraints=NO; [self addSubview:effect];
    [NSLayoutConstraint activateConstraints:@[
        [effect.leadingAnchor constraintEqualToAnchor:self.leadingAnchor],
        [effect.trailingAnchor constraintEqualToAnchor:self.trailingAnchor],
        [effect.topAnchor constraintEqualToAnchor:self.topAnchor],
        [effect.bottomAnchor constraintEqualToAnchor:self.bottomAnchor]
    ]];
    UIView *content=effect.contentView;
    UIStackView *stack=[[UIStackView alloc] init]; stack.translatesAutoresizingMaskIntoConstraints=NO;
    stack.axis=UILayoutConstraintAxisVertical; stack.spacing=8.0;
    stack.layoutMargins=UIEdgeInsetsMake(11,13,11,13); stack.layoutMarginsRelativeArrangement=YES;
    [content addSubview:stack];
    [NSLayoutConstraint activateConstraints:@[
        [stack.leadingAnchor constraintEqualToAnchor:content.leadingAnchor],
        [stack.trailingAnchor constraintEqualToAnchor:content.trailingAnchor],
        [stack.topAnchor constraintEqualToAnchor:content.topAnchor],
        [stack.bottomAnchor constraintEqualToAnchor:content.bottomAnchor]
    ]];
    UIView *header=[[UIView alloc] init]; header.translatesAutoresizingMaskIntoConstraints=NO;
    self.dragHandleView=header; header.accessibilityLabel=@"Drag Kyo translation panel";
    UILabel *title=[[UILabel alloc] init]; title.translatesAutoresizingMaskIntoConstraints=NO;
    title.text=@"KYO TRANSLATION"; title.font=[UIFont systemFontOfSize:10 weight:UIFontWeightBold];
    title.textColor=[UIColor colorWithWhite:1 alpha:0.66];
    self.collapseButton=[UIButton buttonWithType:UIButtonTypeSystem]; self.collapseButton.translatesAutoresizingMaskIntoConstraints=NO;
    [self.collapseButton setTitle:@"−" forState:UIControlStateNormal];
    self.collapseButton.titleLabel.font=[UIFont systemFontOfSize:19 weight:UIFontWeightSemibold];
    [self.collapseButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    [self.collapseButton addTarget:self action:@selector(toggleCollapsed) forControlEvents:UIControlEventTouchUpInside];
    self.collapseButton.accessibilityLabel=@"Collapse or expand translation panel";
    UIButton *hide=[UIButton buttonWithType:UIButtonTypeSystem]; hide.translatesAutoresizingMaskIntoConstraints=NO;
    [hide setTitle:@"×" forState:UIControlStateNormal]; hide.titleLabel.font=[UIFont systemFontOfSize:19 weight:UIFontWeightSemibold];
    [hide setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    [hide addTarget:self action:@selector(requestHide) forControlEvents:UIControlEventTouchUpInside];
    hide.accessibilityLabel=@"Hide translation panel";
    [header addSubview:title]; [header addSubview:self.collapseButton]; [header addSubview:hide];
    [NSLayoutConstraint activateConstraints:@[
        [header.heightAnchor constraintEqualToConstant:30],
        [title.leadingAnchor constraintEqualToAnchor:header.leadingAnchor],
        [title.centerYAnchor constraintEqualToAnchor:header.centerYAnchor],
        [self.collapseButton.trailingAnchor constraintEqualToAnchor:hide.leadingAnchor constant:-4],
        [self.collapseButton.centerYAnchor constraintEqualToAnchor:header.centerYAnchor],
        [self.collapseButton.widthAnchor constraintEqualToConstant:30],
        [self.collapseButton.heightAnchor constraintEqualToConstant:30],
        [hide.trailingAnchor constraintEqualToAnchor:header.trailingAnchor],
        [hide.centerYAnchor constraintEqualToAnchor:header.centerYAnchor],
        [hide.widthAnchor constraintEqualToConstant:30],
        [hide.heightAnchor constraintEqualToConstant:30]
    ]];
    self.translationLabel=[[UILabel alloc] init]; self.translationLabel.numberOfLines=0;
    self.translationLabel.font=[UIFont systemFontOfSize:15 weight:UIFontWeightMedium];
    self.translationLabel.textColor=[UIColor colorWithWhite:1 alpha:0.96];
    self.translationLabel.text=@"Translation will appear here.";
    self.originalLabel=[[UILabel alloc] init]; self.originalLabel.numberOfLines=0;
    self.originalLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightRegular];
    self.originalLabel.textColor=[UIColor colorWithWhite:1 alpha:0.68]; self.originalLabel.hidden=YES;
    self.originalButton=[UIButton buttonWithType:UIButtonTypeSystem];
    [self.originalButton setTitle:@"Show original" forState:UIControlStateNormal];
    [self.originalButton setTitleColor:[UIColor colorWithRed:0.55 green:0.78 blue:1 alpha:1] forState:UIControlStateNormal];
    self.originalButton.titleLabel.font=[UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [self.originalButton addTarget:self action:@selector(toggleOriginalText) forControlEvents:UIControlEventTouchUpInside];
    [stack addArrangedSubview:header]; [stack addArrangedSubview:self.translationLabel];
    [stack addArrangedSubview:self.originalLabel]; [stack addArrangedSubview:self.originalButton];
    self.translatedText=@"Translation will appear here."; self.originalText=@""; self.showsOriginalText=NO; self.collapsed=NO;
}
- (void)setTranslatedText:(NSString *)translatedText originalText:(NSString *)originalText {
    self.translatedText=[translatedText copy] ?: @""; self.originalText=[originalText copy] ?: @""; [self refreshText];
}
- (void)setShowsOriginalText:(BOOL)value { _showsOriginalText=value; [self refreshText]; }
- (void)setCollapsed:(BOOL)value {
    _collapsed=value; self.translationLabel.hidden=value;
    self.originalLabel.hidden=value || !self.showsOriginalText || self.originalText.length==0;
    self.originalButton.hidden=value || self.originalText.length==0;
    [self.collapseButton setTitle:value ? @"+" : @"−" forState:UIControlStateNormal];
    [self setNeedsLayout];
}
- (void)toggleCollapsed { self.collapsed=!self.collapsed; }
- (void)requestHide { if(self.hideHandler){self.hideHandler();} }
- (void)toggleOriginalText { self.showsOriginalText=!self.showsOriginalText; }
- (void)refreshText {
    self.translationLabel.text=self.translatedText;
    self.originalLabel.text=self.originalText;
    self.originalLabel.hidden=self.collapsed || !self.showsOriginalText || self.originalText.length==0;
    self.originalButton.hidden=self.collapsed || self.originalText.length==0;
    [self.originalButton setTitle:self.showsOriginalText ? @"Hide original" : @"Show original" forState:UIControlStateNormal];
}
@end
