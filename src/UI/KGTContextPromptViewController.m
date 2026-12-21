#import "KGTContextPromptViewController.h"

@interface KGTContextPromptViewController () <UITextViewDelegate>
@property (nonatomic, strong) UITextView *contextTextView;
@property (nonatomic, strong) UILabel *placeholderLabel;
@end

@implementation KGTContextPromptViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.title = @"Ngữ cảnh AI";
    self.view.backgroundColor = [UIColor colorWithRed:0.035 green:0.055 blue:0.09 alpha:1.0];

    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc]
        initWithTitle:@"Đóng" style:UIBarButtonItemStylePlain
        target:self action:@selector(closeEditor)];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc]
        initWithTitle:@"Lưu" style:UIBarButtonItemStyleDone
        target:self action:@selector(saveContext)];

    UILabel *descriptionLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    descriptionLabel.translatesAutoresizingMaskIntoConstraints = NO;
    descriptionLabel.numberOfLines = 0;
    descriptionLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.82];
    descriptionLabel.font = [UIFont systemFontOfSize:14.0];
    descriptionLabel.text = @"Mô tả bối cảnh game để AI hiểu nhân vật, quan hệ, thuật ngữ, cách xưng hô và tình huống. Phần này chỉ áp dụng cho chế độ AI ngữ cảnh hoặc Kết hợp; Dịch nhanh không gửi nội dung này.";

    self.contextTextView = [[UITextView alloc] initWithFrame:CGRectZero];
    self.contextTextView.translatesAutoresizingMaskIntoConstraints = NO;
    self.contextTextView.delegate = self;
    self.contextTextView.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.075];
    self.contextTextView.textColor = UIColor.whiteColor;
    self.contextTextView.tintColor = [UIColor colorWithRed:0.30 green:0.75 blue:1.0 alpha:1.0];
    self.contextTextView.font = [UIFont systemFontOfSize:16.0];
    self.contextTextView.layer.cornerRadius = 14.0;
    self.contextTextView.layer.borderWidth = 1.0;
    self.contextTextView.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.12].CGColor;
    self.contextTextView.textContainerInset = UIEdgeInsetsMake(14.0, 12.0, 14.0, 12.0);
    self.contextTextView.keyboardDismissMode = UIScrollViewKeyboardDismissModeInteractive;
    self.contextTextView.accessibilityLabel = @"Ngữ cảnh bổ sung cho AI";

    NSString *saved = [[NSUserDefaults standardUserDefaults] stringForKey:@"KGTGameAIContextPrompt"];
    self.contextTextView.text = saved ?: @"";

    self.placeholderLabel = [[UILabel alloc] initWithFrame:CGRectZero];
    self.placeholderLabel.translatesAutoresizingMaskIntoConstraints = NO;
    self.placeholderLabel.text = @"Ví dụ: Đây là game Blue Archive. Sensei là người hướng dẫn của các học sinh. Giữ nguyên tên riêng và dùng cách xưng hô nhất quán…";
    self.placeholderLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.36];
    self.placeholderLabel.font = [UIFont systemFontOfSize:14.0];
    self.placeholderLabel.numberOfLines = 0;
    self.placeholderLabel.userInteractionEnabled = NO;
    self.placeholderLabel.hidden = self.contextTextView.text.length > 0;

    [self.view addSubview:descriptionLabel];
    [self.view addSubview:self.contextTextView];
    [self.contextTextView addSubview:self.placeholderLabel];

    UILayoutGuide *safe = self.view.safeAreaLayoutGuide;
    [NSLayoutConstraint activateConstraints:@[
        [descriptionLabel.topAnchor constraintEqualToAnchor:safe.topAnchor constant:20.0],
        [descriptionLabel.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:18.0],
        [descriptionLabel.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-18.0],
        [self.contextTextView.topAnchor constraintEqualToAnchor:descriptionLabel.bottomAnchor constant:16.0],
        [self.contextTextView.leadingAnchor constraintEqualToAnchor:safe.leadingAnchor constant:14.0],
        [self.contextTextView.trailingAnchor constraintEqualToAnchor:safe.trailingAnchor constant:-14.0],
        [self.contextTextView.heightAnchor constraintGreaterThanOrEqualToConstant:220.0],
        [self.contextTextView.bottomAnchor constraintLessThanOrEqualToAnchor:safe.bottomAnchor constant:-14.0],
        [self.placeholderLabel.topAnchor constraintEqualToAnchor:self.contextTextView.topAnchor constant:14.0],
        [self.placeholderLabel.leadingAnchor constraintEqualToAnchor:self.contextTextView.leadingAnchor constant:16.0],
        [self.placeholderLabel.trailingAnchor constraintEqualToAnchor:self.contextTextView.trailingAnchor constant:-16.0]
    ]];
}

- (void)textViewDidChange:(UITextView *)textView {
    self.placeholderLabel.hidden = textView.text.length > 0;
}

- (void)closeEditor {
    [self dismissViewControllerAnimated:YES completion:nil];
}

- (void)saveContext {
    NSString *value = [self.contextTextView.text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    if (value.length > 0) {
        [defaults setObject:value forKey:@"KGTGameAIContextPrompt"];
    } else {
        [defaults removeObjectForKey:@"KGTGameAIContextPrompt"];
    }
    [defaults synchronize];
    [self dismissViewControllerAnimated:YES completion:nil];
}

@end
