#import "KGTSettingsViewController.h"

@implementation KGTSettingsViewController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.title = @"Kyo Game Translator";
    self.view.backgroundColor = [UIColor colorWithRed:0.035 green:0.055 blue:0.09 alpha:1.0];

    UIVisualEffectView *card = [[UIVisualEffectView alloc]
        initWithEffect:[UIBlurEffect effectWithStyle:UIBlurEffectStyleSystemMaterialDark]];
    card.translatesAutoresizingMaskIntoConstraints = NO;
    card.layer.cornerRadius = 20.0;
    card.clipsToBounds = YES;
    [self.view addSubview:card];

    UILabel *heading = [[UILabel alloc] init];
    heading.translatesAutoresizingMaskIntoConstraints = NO;
    heading.text = @"Translation control center";
    heading.font = [UIFont systemFontOfSize:21.0 weight:UIFontWeightBold];
    heading.textColor = UIColor.whiteColor;

    UILabel *status = [[UILabel alloc] init];
    status.translatesAutoresizingMaskIntoConstraints = NO;
    status.numberOfLines = 0;
    status.text = @"Development scaffold\nProvider adapters and game compatibility are not configured yet.";
    status.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightRegular];
    status.textColor = [UIColor colorWithWhite:1.0 alpha:0.72];

    UILabel *sections = [[UILabel alloc] init];
    sections.translatesAutoresizingMaskIntoConstraints = NO;
    sections.numberOfLines = 0;
    sections.text = @"HOME  ·  TRANSLATE  ·  APPEARANCE\nENGINE / API MANAGER  ·  SETTINGS";
    sections.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightSemibold];
    sections.textColor = [UIColor colorWithRed:0.55 green:0.78 blue:1.0 alpha:1.0];

    [card.contentView addSubview:heading];
    [card.contentView addSubview:status];
    [card.contentView addSubview:sections];

    [NSLayoutConstraint activateConstraints:@[
        [card.leadingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.leadingAnchor constant:18.0],
        [card.trailingAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.trailingAnchor constant:-18.0],
        [card.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor constant:24.0],
        [heading.leadingAnchor constraintEqualToAnchor:card.contentView.leadingAnchor constant:18.0],
        [heading.trailingAnchor constraintEqualToAnchor:card.contentView.trailingAnchor constant:-18.0],
        [heading.topAnchor constraintEqualToAnchor:card.contentView.topAnchor constant:20.0],
        [status.leadingAnchor constraintEqualToAnchor:heading.leadingAnchor],
        [status.trailingAnchor constraintEqualToAnchor:heading.trailingAnchor],
        [status.topAnchor constraintEqualToAnchor:heading.bottomAnchor constant:12.0],
        [sections.leadingAnchor constraintEqualToAnchor:heading.leadingAnchor],
        [sections.trailingAnchor constraintEqualToAnchor:heading.trailingAnchor],
        [sections.topAnchor constraintEqualToAnchor:status.bottomAnchor constant:18.0],
        [sections.bottomAnchor constraintEqualToAnchor:card.contentView.bottomAnchor constant:-20.0]
    ]];
}

@end
