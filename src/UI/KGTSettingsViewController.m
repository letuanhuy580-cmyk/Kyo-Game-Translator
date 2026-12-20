#import "KGTSettingsViewController.h"
#import "KGTAPIManagerViewController.h"
#import "KGTTranslateViewController.h"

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
    status.text = @"Provider adapters can be configured. In-game capture and game compatibility remain disabled until verified.";
    status.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightRegular];
    status.textColor = [UIColor colorWithWhite:1.0 alpha:0.72];

    UILabel *sections = [[UILabel alloc] init];
    sections.translatesAutoresizingMaskIntoConstraints = NO;
    sections.numberOfLines = 0;
    sections.text = @"HOME  ·  TRANSLATE  ·  APPEARANCE\nENGINE / API MANAGER  ·  SETTINGS";
    sections.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightSemibold];
    sections.textColor = [UIColor colorWithRed:0.55 green:0.78 blue:1.0 alpha:1.0];

    UIButton *translateButton = [UIButton buttonWithType:UIButtonTypeSystem];
    translateButton.translatesAutoresizingMaskIntoConstraints = NO;
    translateButton.backgroundColor = [UIColor colorWithRed:0.19 green:0.42 blue:0.68 alpha:0.95];
    translateButton.layer.cornerRadius = 12.0;
    [translateButton setTitle:@"Open Translation Studio" forState:UIControlStateNormal];
    [translateButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    translateButton.titleLabel.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightSemibold];
    [translateButton addTarget:self action:@selector(openTranslationStudio) forControlEvents:UIControlEventTouchUpInside];

    UIButton *apiButton = [UIButton buttonWithType:UIButtonTypeSystem];
    apiButton.translatesAutoresizingMaskIntoConstraints = NO;
    apiButton.backgroundColor = [UIColor colorWithRed:0.16 green:0.32 blue:0.50 alpha:0.42];
    apiButton.layer.cornerRadius = 12.0;
    [apiButton setTitle:@"Manage API connections" forState:UIControlStateNormal];
    [apiButton setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    apiButton.titleLabel.font = [UIFont systemFontOfSize:14.0 weight:UIFontWeightSemibold];
    [apiButton addTarget:self action:@selector(openAPIManager) forControlEvents:UIControlEventTouchUpInside];

    [card.contentView addSubview:heading];
    [card.contentView addSubview:status];
    [card.contentView addSubview:sections];
    [card.contentView addSubview:translateButton];
    [card.contentView addSubview:apiButton];
    [translateButton.heightAnchor constraintGreaterThanOrEqualToConstant:44.0].active = YES;
    [apiButton.heightAnchor constraintGreaterThanOrEqualToConstant:44.0].active = YES;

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
        [translateButton.leadingAnchor constraintEqualToAnchor:heading.leadingAnchor],
        [translateButton.topAnchor constraintEqualToAnchor:sections.bottomAnchor constant:16.0],
        [apiButton.leadingAnchor constraintEqualToAnchor:heading.leadingAnchor],
        [apiButton.topAnchor constraintEqualToAnchor:translateButton.bottomAnchor constant:10.0],
        [apiButton.bottomAnchor constraintEqualToAnchor:card.contentView.bottomAnchor constant:-20.0]
    ]];
}

- (void)openTranslationStudio {
    KGTTranslateViewController *studio = [[KGTTranslateViewController alloc] init];
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:studio];
    navigation.modalPresentationStyle = UIModalPresentationFormSheet;
    [self presentViewController:navigation animated:YES completion:nil];
}

- (void)openAPIManager {
    KGTAPIManagerViewController *manager = [[KGTAPIManagerViewController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    UINavigationController *navigation = [[UINavigationController alloc] initWithRootViewController:manager];
    navigation.modalPresentationStyle = UIModalPresentationFormSheet;
    [self presentViewController:navigation animated:YES completion:nil];
}

@end
