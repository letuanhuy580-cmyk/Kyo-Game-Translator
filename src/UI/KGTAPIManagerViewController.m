#import "KGTAPIManagerViewController.h"
#import "../APIManager/KGTProviderAccount.h"
#import "../APIManager/KGTProviderAccountStore.h"
#import "../APIManager/KGTConnectionProfile.h"
#import "../APIManager/KGTConnectionProfileStore.h"
#import "../APIManager/KGTCredentialVault.h"
#import "../Providers/KGTHTTPTranslationProvider.h"
#import <SafariServices/SafariServices.h>

static NSString * const KGTProviderOpenAI = @"openai";
static NSString * const KGTProviderGemini = @"gemini";
static NSString * const KGTProviderDeepL = @"deepl";
static NSString * const KGTProviderCustom = @"custom";
static NSString * const KGTProviderOffline = @"offline";
static NSString * const KGTOfflineModelIdentifier = @"apple-translation-local";

static BOOL KGTProviderSupportsAIContext(NSString *providerIdentifier) {
    NSString *provider = providerIdentifier.lowercaseString ?: @"";
    return [provider isEqualToString:KGTProviderOpenAI] ||
           [provider isEqualToString:KGTProviderGemini] ||
           [provider isEqualToString:KGTProviderCustom];
}

@interface KGTAPIManagerViewController () <SFSafariViewControllerDelegate>
@property (nonatomic, strong) KGTProviderAccountStore *accountStore;
@property (nonatomic, strong) KGTConnectionProfileStore *profileStore;
@property (nonatomic, strong) KGTCredentialVault *credentialVault;
@property (nonatomic, copy) NSArray<NSDictionary<NSString *, NSString *> *> *providerDescriptors;
@property (nonatomic, copy) NSString *pendingProviderIdentifier;
- (void)activateOfflineTranslation;
- (void)createProfileForAccount:(KGTProviderAccount *)account role:(KGTConnectionProfileRole)role suffix:(NSString *)suffix;
- (void)ensureAIContextProfileForAccount:(KGTProviderAccount *)account;
- (void)confirmConnectionTestForAccount:(KGTProviderAccount *)account mode:(KGTTranslationMode)mode;
@end

@implementation KGTAPIManagerViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.title = @"Cài dịch vụ AI";
    self.tableView.backgroundColor = [UIColor colorWithRed:0.035 green:0.055 blue:0.09 alpha:1.0];
    self.tableView.separatorColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = 62.0;

    self.accountStore = [[KGTProviderAccountStore alloc] init];
    self.profileStore = [[KGTConnectionProfileStore alloc] init];
    self.credentialVault = [[KGTCredentialVault alloc] init];

    self.providerDescriptors = @[
        @{@"identifier": KGTProviderOpenAI, @"title": @"OpenAI"},
        @{@"identifier": KGTProviderGemini, @"title": @"Google Gemini"},
        @{@"identifier": KGTProviderDeepL, @"title": @"DeepL"},
        @{@"identifier": KGTProviderCustom, @"title": @"API tuỳ chỉnh"},
        @{@"identifier": KGTProviderOffline, @"title": @"Dịch ngoại tuyến · Apple"}
    ];

    UIView *header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, CGRectGetWidth(self.tableView.bounds), 116.0)];
    UILabel *guide = [[UILabel alloc] initWithFrame:CGRectMake(16.0, 12.0, MAX(0.0, CGRectGetWidth(header.bounds) - 32.0), 96.0)];
    guide.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    guide.numberOfLines = 0;
    guide.font = [UIFont systemFontOfSize:12.5];
    guide.textColor = [UIColor colorWithWhite:1.0 alpha:0.78];
    guide.text = @"QUẢN LÝ CÁC KẾT NỐI AI\n• Có thể lưu nhiều API key và nhiều Model ID cho cùng một dịch vụ.\n• Nhấn “Thêm API” để tạo kết nối mới; mỗi kết nối được lưu riêng.\n• Chọn kết nối đang dùng trong phần Cấu hình nâng cao.\n• API key được lưu trong Keychain, không hiển thị lại.";
    [header addSubview:guide];
    self.tableView.tableHeaderView = header;

    self.navigationItem.leftBarButtonItem = [[UIBarButtonItem alloc]
        initWithTitle:@"Đóng"
        style:UIBarButtonItemStylePlain
        target:self
        action:@selector(closeManager)];
    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc]
        initWithTitle:@"Thêm API"
        style:UIBarButtonItemStylePlain
        target:self
        action:@selector(addProviderAccount)];
}


- (void)closeManager {
    UINavigationController *navigation = self.navigationController;
    if (navigation.viewControllers.count > 1) {
        [navigation popViewControllerAnimated:YES];
        return;
    }
    if (navigation.presentingViewController || self.presentingViewController) {
        [navigation dismissViewControllerAnimated:YES completion:nil];
        return;
    }
    [navigation popViewControllerAnimated:YES];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.tableView reloadData];
}

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView {
    (void)tableView;
    return self.providerDescriptors.count + 1;
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    (void)tableView;
    if (section == (NSInteger)self.providerDescriptors.count) {
        return @"CẤU HÌNH NÂNG CAO";
    }
    return self.providerDescriptors[section][@"title"].uppercaseString;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    (void)tableView;
    if (section >= (NSInteger)self.providerDescriptors.count) {
        return @"Dịch nhanh tự chọn cấu hình khi lưu API. AI ngữ cảnh cần profile riêng dùng OpenAI, Gemini hoặc API tuỳ chỉnh có API key; Apple Translation ngoại tuyến và DeepL không phải engine AI.";
    }
    NSString *identifier = self.providerDescriptors[section][@"identifier"];
    if ([identifier isEqualToString:KGTProviderOffline]) {
        return @"Dịch cục bộ bằng Apple Translation · iOS 18+ · hệ thống có thể yêu cầu tải gói ngôn ngữ.";
    }
    if ([identifier isEqualToString:KGTProviderDeepL]) {
        return @"DeepL không cần Model ID trong bản này. API key được lưu riêng trong iOS Keychain.";
    }
    return @"Cần API key và Model ID do chính nhà cung cấp cung cấp. API có thể có hạn mức hoặc phí riêng.";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    (void)tableView;
    if (section == (NSInteger)self.providerDescriptors.count) {
        return [self.profileStore allProfiles].count;
    }
    NSString *providerIdentifier = self.providerDescriptors[section][@"identifier"];
    if ([providerIdentifier isEqualToString:KGTProviderOffline]) {
        return MAX([self.accountStore accountsForProvider:providerIdentifier].count, 1);
    }
    NSArray *accounts = [self.accountStore accountsForProvider:providerIdentifier];
    return MAX(accounts.count, 1);
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    static NSString * const reuseIdentifier = @"KGTAPIManagerCell";
    UITableViewCell *cell = [tableView dequeueReusableCellWithIdentifier:reuseIdentifier];
    if (!cell) {
        cell = [[UITableViewCell alloc] initWithStyle:UITableViewCellStyleSubtitle reuseIdentifier:reuseIdentifier];
    }

    cell.backgroundColor = [UIColor colorWithWhite:1.0 alpha:0.035];
    cell.textLabel.textColor = UIColor.whiteColor;
    cell.detailTextLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.58];
    cell.textLabel.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightSemibold];
    cell.detailTextLabel.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightRegular];
    cell.accessoryType = UITableViewCellAccessoryNone;
    cell.selectionStyle = UITableViewCellSelectionStyleDefault;

    if (indexPath.section == (NSInteger)self.providerDescriptors.count) {
        NSArray<KGTConnectionProfile *> *profiles = [self.profileStore allProfiles];
        KGTConnectionProfile *profile = profiles[indexPath.row];
        NSString *role = profile.role == KGTConnectionProfileRoleQuick ? @"Dịch nhanh" : @"AI ngữ cảnh";
        KGTConnectionProfile *activeProfile = [self.profileStore activeProfileForRole:profile.role];
        BOOL isActive = [activeProfile.profileIdentifier isEqualToString:profile.profileIdentifier];
        cell.textLabel.text = profile.profileIdentifier;
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@ · %@%@",
            role, profile.providerIdentifier, profile.modelIdentifier, isActive ? @" · ĐANG DÙNG" : @""];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }

    NSString *providerIdentifier = self.providerDescriptors[indexPath.section][@"identifier"];
    NSString *providerTitle = self.providerDescriptors[indexPath.section][@"title"];

    if ([providerIdentifier isEqualToString:KGTProviderOffline]) {
        NSArray<KGTProviderAccount *> *offlineAccounts = [self.accountStore accountsForProvider:providerIdentifier];
        if (offlineAccounts.count == 0) {
            cell.textLabel.text = @"Bật Dịch ngoại tuyến miễn phí";
            cell.detailTextLabel.text = @"Apple Translation · xử lý trên thiết bị · không cần API key";
            cell.textLabel.textColor = [UIColor colorWithRed:0.45 green:0.88 blue:0.72 alpha:1.0];
        } else {
            KGTProviderAccount *offlineAccount = offlineAccounts[indexPath.row];
            KGTConnectionProfile *activeQuick = [self.profileStore activeProfileForRole:KGTConnectionProfileRoleQuick];
            BOOL isActive = [activeQuick.credentialIdentifier isEqualToString:offlineAccount.credentialIdentifier];
            cell.textLabel.text = offlineAccount.displayName;
            cell.detailTextLabel.text = [NSString stringWithFormat:@"Apple Translation · %@",
                isActive ? @"ĐANG DÙNG · cục bộ" : @"đã bật · cục bộ"];
        }
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }

    NSArray<KGTProviderAccount *> *accounts = [self.accountStore accountsForProvider:providerIdentifier];
    if (accounts.count == 0) {
        cell.textLabel.text = [NSString stringWithFormat:@"Thêm %@ ", providerTitle];
        cell.detailTextLabel.text = @"Chưa có API key · chạm để xem hướng dẫn";
        cell.textLabel.textColor = [UIColor colorWithRed:0.55 green:0.78 blue:1.0 alpha:1.0];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }

    KGTProviderAccount *account = accounts[indexPath.row];
    cell.textLabel.text = account.displayName;
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@",
        account.modelIdentifier, account.isEnabled ? @"Đã bật" : @"Đã tắt"];
    cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
    return cell;
}

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];

    if (indexPath.section == (NSInteger)self.providerDescriptors.count) {
        NSArray<KGTConnectionProfile *> *profiles = [self.profileStore allProfiles];
        if (indexPath.row < (NSInteger)profiles.count) {
            [self showActionsForProfile:profiles[indexPath.row]];
        }
        return;
    }

    NSString *providerIdentifier = self.providerDescriptors[indexPath.section][@"identifier"];
    if ([providerIdentifier isEqualToString:KGTProviderOffline]) {
        NSArray<KGTProviderAccount *> *offlineAccounts = [self.accountStore accountsForProvider:providerIdentifier];
        if (offlineAccounts.count == 0 || indexPath.row >= (NSInteger)offlineAccounts.count) {
            [self activateOfflineTranslation];
        } else {
            [self showActionsForAccount:offlineAccounts[indexPath.row]];
        }
        return;
    }

    NSArray<KGTProviderAccount *> *accounts = [self.accountStore accountsForProvider:providerIdentifier];
    if (accounts.count == 0) {
        [self showAddAccountFormForProvider:providerIdentifier];
    } else if (indexPath.row < (NSInteger)accounts.count) {
        [self showActionsForAccount:accounts[indexPath.row]];
    }
}

- (void)addProviderAccount {
    UIAlertController *picker = [UIAlertController alertControllerWithTitle:@"Chọn dịch vụ dịch"
                                                                     message:@"Chọn dịch vụ API hoặc dịch miễn phí ngay trên thiết bị."
                                                              preferredStyle:UIAlertControllerStyleActionSheet];
    for (NSDictionary *descriptor in self.providerDescriptors) {
        NSString *identifier = descriptor[@"identifier"];
        [picker addAction:[UIAlertAction actionWithTitle:descriptor[@"title"]
                                                   style:UIAlertActionStyleDefault
                                                 handler:^(__unused UIAlertAction *action) {
            if ([identifier isEqualToString:KGTProviderOffline]) {
                [self activateOfflineTranslation];
            } else {
                [self showAddAccountFormForProvider:identifier];
            }
        }]];
    }
    [picker addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    picker.popoverPresentationController.barButtonItem = self.navigationItem.rightBarButtonItem;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)showAddAccountFormForProvider:(NSString *)providerIdentifier {
    NSString *providerTitle = [self titleForProvider:providerIdentifier];
    NSString *urlString = nil;
    NSString *instructions = nil;

    if ([providerIdentifier isEqualToString:KGTProviderOpenAI]) {
        urlString = @"https://platform.openai.com/api-keys";
        instructions = @"Mở trang OpenAI để tạo API key. Quay lại Kyo và nhập key; sau khi lưu, mở tuỳ chọn kết nối để chọn Model.";
    } else if ([providerIdentifier isEqualToString:KGTProviderGemini]) {
        urlString = @"https://aistudio.google.com/app/apikey";
        instructions = @"Mở Google AI Studio, tạo hoặc sao chép API key. Quay lại Kyo và nhập key; sau khi lưu, mở tuỳ chọn kết nối để chọn Model.";
    } else if ([providerIdentifier isEqualToString:KGTProviderDeepL]) {
        urlString = @"https://developers.deepl.com/docs/getting-started/quickstart";
        instructions = @"Mở hướng dẫn DeepL để lấy API key. Bản Kyo này dùng endpoint DeepL API Free mặc định và không cần Model ID.";
    } else {
        instructions = @"Cần URL HTTPS của API tương thích, Model ID và API key. Chỉ dùng endpoint của nhà cung cấp mà anh tin cậy.";
    }

    UIAlertController *guide = [UIAlertController alertControllerWithTitle:[NSString stringWithFormat:@"Thiết lập %@", providerTitle]
                                                                   message:[NSString stringWithFormat:@"%@\n\nLưu ý: API key là bí mật, chỉ nhập trong Kyo. API có thể có hạn mức hoặc phí riêng. Nếu dịch vụ yêu cầu điều kiện tuổi hoặc thanh toán, nhờ phụ huynh/người giám hộ quản lý tài khoản và chi phí.", instructions]
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [guide addAction:[UIAlertAction actionWithTitle:@"Để sau" style:UIAlertActionStyleCancel handler:nil]];
    [guide addAction:[UIAlertAction actionWithTitle:@"Tiếp tục nhập key" style:UIAlertActionStyleDefault handler:^(__unused UIAlertAction *action) {
        [self showAccountFormForProvider:providerIdentifier existingAccount:nil];
    }]];
    if (urlString.length > 0) {
        [guide addAction:[UIAlertAction actionWithTitle:@"Mở trang chính thức"
                                                  style:UIAlertActionStyleDefault
                                                handler:^(__unused UIAlertAction *action) {
            self.pendingProviderIdentifier = providerIdentifier;
            SFSafariViewController *browser = [[SFSafariViewController alloc] initWithURL:[NSURL URLWithString:urlString]];
            browser.delegate = self;
            [self presentViewController:browser animated:YES completion:nil];
        }]];
    }
    [self presentViewController:guide animated:YES completion:nil];
}

- (void)safariViewControllerDidFinish:(SFSafariViewController *)controller {
    NSString *providerIdentifier = self.pendingProviderIdentifier;
    self.pendingProviderIdentifier = nil;
    [self dismissViewControllerAnimated:YES completion:^{
        if (providerIdentifier.length > 0) {
            [self showAccountFormForProvider:providerIdentifier existingAccount:nil];
        }
    }];
}

- (void)showAccountFormForProvider:(NSString *)providerIdentifier existingAccount:(KGTProviderAccount *)existingAccount {
    NSString *providerTitle = [self titleForProvider:providerIdentifier];
    BOOL isDeepL = [providerIdentifier isEqualToString:KGTProviderDeepL];
    BOOL isCustom = [providerIdentifier isEqualToString:KGTProviderCustom];

    NSString *formTitle = existingAccount ? @"Sửa kết nối" : [NSString stringWithFormat:@"Thêm %@", providerTitle];
    NSString *formMessage = isDeepL
        ? @"Nhập API key DeepL. Kyo tự dùng cấu hình mặc định, không cần Model ID."
        : (isCustom
            ? @"Nhập tên, Model ID, URL HTTPS và API key của dịch vụ tương thích."
            : @"Nhập API key và tên kết nối. Kyo tự gán Model mặc định; anh có thể chọn model trong phần tuỳ chọn kết nối sau khi lưu.");

    UIAlertController *form = [UIAlertController alertControllerWithTitle:formTitle
                                                                   message:formMessage
                                                            preferredStyle:UIAlertControllerStyleAlert];

    NSUInteger nameIndex = 0;
    NSUInteger modelIndex = NSNotFound;
    NSUInteger endpointIndex = NSNotFound;
    NSUInteger keyIndex = NSNotFound;

    [form addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = @"Tên kết nối";
        field.text = existingAccount ? existingAccount.displayName : @"Kết nối chính";
        field.autocapitalizationType = UITextAutocapitalizationTypeWords;
        field.clearButtonMode = UITextFieldViewModeWhileEditing;
    }];

    // Built-in providers use a selectable model catalogue instead of asking
    // people to type a model identifier by hand. Custom endpoints keep manual IDs.
    if (isCustom) {
        modelIndex = form.textFields.count;
        [form addTextFieldWithConfigurationHandler:^(UITextField *field) {
            field.placeholder = @"Model ID của API tuỳ chỉnh";
            field.text = existingAccount.modelIdentifier;
            field.autocapitalizationType = UITextAutocapitalizationTypeNone;
            field.autocorrectionType = UITextAutocorrectionTypeNo;
            field.clearButtonMode = UITextFieldViewModeWhileEditing;
        }];
    }

    if (isCustom) {
        endpointIndex = form.textFields.count;
        [form addTextFieldWithConfigurationHandler:^(UITextField *field) {
            field.placeholder = @"URL HTTPS của API";
            field.text = existingAccount.endpointURLString;
            field.keyboardType = UIKeyboardTypeURL;
            field.autocapitalizationType = UITextAutocapitalizationTypeNone;
            field.autocorrectionType = UITextAutocorrectionTypeNo;
        }];
    }

    keyIndex = form.textFields.count;
    [form addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = existingAccount ? @"API key mới (để trống để giữ key cũ)" : @"Dán API key vào đây";
        field.text = nil;
        field.secureTextEntry = YES;
        field.autocapitalizationType = UITextAutocapitalizationTypeNone;
        field.autocorrectionType = UITextAutocorrectionTypeNo;
        field.clearButtonMode = UITextFieldViewModeWhileEditing;
    }];

    __weak typeof(self) weakSelf = self;
    [form addAction:[UIAlertAction actionWithTitle:@"Lưu kết nối"
                                             style:UIAlertActionStyleDefault
                                           handler:^(__unused UIAlertAction *action) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }

        NSString *name = [form.textFields[nameIndex].text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (name.length == 0) {
            name = @"Kết nối chính";
        }

        NSString *model = isDeepL ? @"default" :
            (isCustom
                ? [form.textFields[modelIndex].text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet]
                : (existingAccount.modelIdentifier.length > 0
                    ? existingAccount.modelIdentifier
                    : [self defaultModelIdentifierForProvider:providerIdentifier]));
        NSString *endpoint = isCustom ?
            [form.textFields[endpointIndex].text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet] : @"";
        NSString *key = [form.textFields[keyIndex].text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];

        if ((isCustom && model.length == 0) || (!existingAccount && key.length == 0)) {
            [self showMessage:@"Thiếu thông tin"
                      message:isDeepL ? @"Anh cần nhập API key DeepL." :
                          (isCustom ? @"Anh cần nhập Model ID và API key." : @"Anh cần nhập API key.")];
            return;
        }
        if (isCustom && endpoint.length == 0) {
            [self showMessage:@"Thiếu URL API" message:@"API tuỳ chỉnh cần URL HTTPS."];
            return;
        }

        NSString *credentialIdentifier = existingAccount ? existingAccount.credentialIdentifier : NSUUID.UUID.UUIDString;
        NSString *accountIdentifier = existingAccount ? existingAccount.accountIdentifier :
            [NSString stringWithFormat:@"%@-%@", providerIdentifier, NSUUID.UUID.UUIDString];

        KGTProviderAccount *account = [[KGTProviderAccount alloc]
            initWithAccountIdentifier:accountIdentifier
            providerIdentifier:providerIdentifier
            displayName:name
            credentialIdentifier:credentialIdentifier
            modelIdentifier:model
            endpointURLString:endpoint.length > 0 ? endpoint : nil
            enabled:existingAccount ? existingAccount.isEnabled : YES];

        if (!account) {
            [self showMessage:@"Kết nối không hợp lệ" message:@"URL API phải là địa chỉ HTTPS hợp lệ."];
            return;
        }

        NSError *error = nil;
        if (key.length > 0 && ![self.credentialVault storeCredential:key forIdentifier:credentialIdentifier error:&error]) {
            [self showMessage:@"Lỗi lưu API key" message:error.localizedDescription ?: @"Không thể lưu API key vào Keychain."];
            return;
        }

        if (![self.accountStore saveAccount:account error:&error]) {
            if (!existingAccount) {
                [self.credentialVault deleteCredentialForIdentifier:credentialIdentifier error:nil];
            }
            [self showMessage:@"Không lưu được kết nối"
                      message:error.localizedDescription ?: @"Không thể lưu cấu hình dịch vụ."];
            return;
        }

        if (existingAccount) {
            BOOL hasEnabledQuickProfile = NO;
            for (KGTConnectionProfile *profile in [self.profileStore allProfiles]) {
                if ([profile.credentialIdentifier isEqualToString:credentialIdentifier]) {
                    KGTConnectionProfile *updatedProfile = [[KGTConnectionProfile alloc]
                        initWithProfileIdentifier:profile.profileIdentifier
                        providerIdentifier:providerIdentifier
                        credentialIdentifier:credentialIdentifier
                        modelIdentifier:model
                        role:profile.role
                        enabled:profile.isEnabled];
                    [self.profileStore saveProfile:updatedProfile error:nil];
                    if (profile.role == KGTConnectionProfileRoleQuick && profile.isEnabled) {
                        hasEnabledQuickProfile = YES;
                    }
                }
            }

            // Older saved accounts may have no Quick profile at all. Recreate
            // one when editing an account so it can be used by Dịch nhanh.
            if (!hasEnabledQuickProfile) {
                [self createProfileForAccount:account role:KGTConnectionProfileRoleQuick suffix:@"quick"];
            }
        } else {
            [self createProfileForAccount:account role:KGTConnectionProfileRoleQuick suffix:@"quick"];
        }

        // Auto-create an AI Context profile for a newly saved AI-capable API
        // only when there is no usable active AI profile. Preserve an existing
        // valid selection when multiple providers are configured.
        if (KGTProviderSupportsAIContext(providerIdentifier)) {
            [self ensureAIContextProfileForAccount:account];
        }

        [self.tableView reloadData];
        if (!existingAccount) {
            [self showMessage:@"Đã lưu kết nối"
                      message:@"Kyo đã tự tạo và chọn cấu hình Dịch nhanh → Tiếng Việt. Quay lại màn hình trước rồi bấm Dịch ngay. Anh có thể kiểm tra kết nối trước khi dùng."];
        } else {
            [self showMessage:@"Đã cập nhật" message:@"Thông tin kết nối đã được lưu."];
        }
    }]];
    [form addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:form animated:YES completion:nil];
}

- (void)activateOfflineTranslation {
    NSArray<KGTProviderAccount *> *existing = [self.accountStore accountsForProvider:KGTProviderOffline];
    KGTProviderAccount *account = nil;
    for (KGTProviderAccount *candidate in existing) {
        if (candidate.isEnabled) {
            account = candidate;
            break;
        }
    }

    if (!account) {
        NSString *identifier = NSUUID.UUID.UUIDString;
        account = [[KGTProviderAccount alloc]
            initWithAccountIdentifier:[NSString stringWithFormat:@"offline-%@", identifier]
            providerIdentifier:KGTProviderOffline
            displayName:@"Apple Translation · Cục bộ"
            credentialIdentifier:[NSString stringWithFormat:@"offline-local-%@", identifier]
            modelIdentifier:KGTOfflineModelIdentifier
            endpointURLString:nil
            enabled:YES];
        NSError *error = nil;
        if (!account || ![self.accountStore saveAccount:account error:&error]) {
            [self showMessage:@"Không bật được dịch ngoại tuyến"
                      message:error.localizedDescription ?: @"Không thể lưu cấu hình dịch cục bộ."];
            return;
        }
    }

    KGTConnectionProfile *quickProfile = nil;
    for (KGTConnectionProfile *profile in [self.profileStore allProfiles]) {
        if (profile.role == KGTConnectionProfileRoleQuick && profile.isEnabled &&
            [profile.credentialIdentifier isEqualToString:account.credentialIdentifier] &&
            [profile.providerIdentifier isEqualToString:KGTProviderOffline] &&
            [profile.modelIdentifier isEqualToString:KGTOfflineModelIdentifier]) {
            quickProfile = profile;
            break;
        }
    }

    if (quickProfile) {
        NSError *error = nil;
        if (![self.profileStore setActiveProfileIdentifier:quickProfile.profileIdentifier
                                                    forRole:KGTConnectionProfileRoleQuick
                                                      error:&error]) {
            [self showMessage:@"Không kích hoạt được Dịch nhanh"
                      message:error.localizedDescription ?: @"Không thể chọn cấu hình ngoại tuyến."];
            return;
        }
    } else {
        [self createProfileForAccount:account role:KGTConnectionProfileRoleQuick suffix:@"quick"];
    }

    [self.tableView reloadData];
    [self showMessage:@"Đã bật Dịch ngoại tuyến miễn phí"
              message:@"Kyo dùng Apple Translation để xử lý ngay trên thiết bị, không cần API key và không gửi văn bản game tới dịch vụ API. Cần iOS 18 trở lên và cặp ngôn ngữ được Apple hỗ trợ. Hệ thống có thể yêu cầu tải gói ngôn ngữ trước khi dịch; cặp không hỗ trợ sẽ báo rõ, không tự chuyển sang API."];
}

- (void)ensureAIContextProfileForAccount:(KGTProviderAccount *)account {
    if (!account || !account.isEnabled || !KGTProviderSupportsAIContext(account.providerIdentifier)) return;

    KGTConnectionProfile *active = [self.profileStore activeProfileForRole:KGTConnectionProfileRoleAIContext];
    KGTProviderAccount *activeAccount = active
        ? [self.accountStore accountForCredentialIdentifier:active.credentialIdentifier]
        : nil;
    BOOL activeProfileIsUsable = active && active.isEnabled && activeAccount && activeAccount.isEnabled &&
        [active.providerIdentifier isEqualToString:activeAccount.providerIdentifier] &&
        [active.modelIdentifier isEqualToString:activeAccount.modelIdentifier] &&
        KGTProviderSupportsAIContext(activeAccount.providerIdentifier);
    if (activeProfileIsUsable) return;

    [self createProfileForAccount:account
                             role:KGTConnectionProfileRoleAIContext
                           suffix:@"ai"];
}

- (void)createProfileForAccount:(KGTProviderAccount *)account
                           role:(KGTConnectionProfileRole)role
                         suffix:(NSString *)suffix {
    NSString *identifier = [NSString stringWithFormat:@"%@-%@-%@",
        account.providerIdentifier, suffix, NSUUID.UUID.UUIDString];
    KGTConnectionProfile *profile = [[KGTConnectionProfile alloc]
        initWithProfileIdentifier:identifier
        providerIdentifier:account.providerIdentifier
        credentialIdentifier:account.credentialIdentifier
        modelIdentifier:account.modelIdentifier
        role:role
        enabled:YES];

    NSError *error = nil;
    if (![self.profileStore saveProfile:profile error:&error]) {
        [self showMessage:@"Lỗi cấu hình" message:error.localizedDescription ?: @"Không thể lưu cấu hình kết nối."];
        return;
    }
    [self.profileStore setActiveProfileIdentifier:identifier forRole:role error:nil];
    [self.tableView reloadData];
}

- (NSString *)defaultModelIdentifierForProvider:(NSString *)providerIdentifier {
    if ([providerIdentifier isEqualToString:KGTProviderOpenAI]) return @"gpt-6-luna";
    if ([providerIdentifier isEqualToString:KGTProviderGemini]) return @"gemini-3.8-flash";
    if ([providerIdentifier isEqualToString:KGTProviderDeepL]) return @"default";
    if ([providerIdentifier isEqualToString:KGTProviderOffline]) return KGTOfflineModelIdentifier;
    return @"";
}

- (NSArray<NSDictionary<NSString *, NSString *> *> *)modelOptionsForProvider:(NSString *)providerIdentifier {
    if ([providerIdentifier isEqualToString:KGTProviderOpenAI]) {
        return @[
            @{@"identifier": @"gpt-6-luna", @"title": @"GPT-6 Luna · tiết kiệm"},
            @{@"identifier": @"gpt-6.1-terra", @"title": @"GPT-6.1 Terra · cân bằng"},
            @{@"identifier": @"gpt-6.2-sol", @"title": @"GPT-6.2 Sol · mạnh"},
            @{@"identifier": @"gpt-6.3-astra", @"title": @"GPT-6.3 Astra · cao cấp"}
        ];
    }
    if ([providerIdentifier isEqualToString:KGTProviderGemini]) {
        return @[
            @{@"identifier": @"gemini-3.5-flash-lite", @"title": @"Gemini 3.5 Flash-Lite · tiết kiệm"},
            @{@"identifier": @"gemini-3.8-flash", @"title": @"Gemini 3.8 Flash · khuyên dùng"},
            @{@"identifier": @"gemini-3.1-pro-preview", @"title": @"Gemini 3.1 Pro Preview · nâng cao"}
        ];
    }
    return @[];
}

- (void)updateAccount:(KGTProviderAccount *)account modelIdentifier:(NSString *)modelIdentifier {
    NSString *normalized = [modelIdentifier stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (normalized.length == 0) {
        [self showMessage:@"Model không hợp lệ" message:@"Model ID không được để trống."];
        return;
    }

    KGTProviderAccount *updatedAccount = [[KGTProviderAccount alloc]
        initWithAccountIdentifier:account.accountIdentifier
        providerIdentifier:account.providerIdentifier
        displayName:account.displayName
        credentialIdentifier:account.credentialIdentifier
        modelIdentifier:normalized
        endpointURLString:account.endpointURLString
        enabled:account.isEnabled];
    NSError *error = nil;
    if (!updatedAccount || ![self.accountStore saveAccount:updatedAccount error:&error]) {
        [self showMessage:@"Không đổi được Model" message:error.localizedDescription ?: @"Không thể lưu Model ID mới."];
        return;
    }

    for (KGTConnectionProfile *profile in [self.profileStore allProfiles]) {
        if (![profile.credentialIdentifier isEqualToString:account.credentialIdentifier]) continue;
        KGTConnectionProfile *updatedProfile = [[KGTConnectionProfile alloc]
            initWithProfileIdentifier:profile.profileIdentifier
            providerIdentifier:profile.providerIdentifier
            credentialIdentifier:profile.credentialIdentifier
            modelIdentifier:normalized
            role:profile.role
            enabled:profile.isEnabled];
        [self.profileStore saveProfile:updatedProfile error:nil];
    }

    [self.tableView reloadData];
    [self showMessage:@"Đã đổi Model" message:[NSString stringWithFormat:@"Kyo sẽ dùng %@ cho kết nối %@.", normalized, account.displayName]];
}

- (void)showModelPickerForAccount:(KGTProviderAccount *)account {
    NSArray<NSDictionary<NSString *, NSString *> *> *options =
        [self modelOptionsForProvider:account.providerIdentifier];
    UIAlertController *picker = [UIAlertController
        alertControllerWithTitle:@"Chọn Model"
        message:@"Chọn một model gợi ý hoặc nhập Model ID khác. Danh sách là lựa chọn nhanh; quyền truy cập vẫn phụ thuộc tài khoản API."
        preferredStyle:UIAlertControllerStyleActionSheet];

    for (NSDictionary<NSString *, NSString *> *option in options) {
        NSString *identifier = option[@"identifier"];
        NSString *title = option[@"title"];
        NSString *actionTitle = [identifier isEqualToString:account.modelIdentifier]
            ? [NSString stringWithFormat:@"✓ %@", title] : title;
        [picker addAction:[UIAlertAction actionWithTitle:actionTitle
                                                   style:UIAlertActionStyleDefault
                                                 handler:^(__unused UIAlertAction *action) {
            [self updateAccount:account modelIdentifier:identifier];
        }]];
    }

    [picker addAction:[UIAlertAction actionWithTitle:@"Nhập Model ID khác"
                                               style:UIAlertActionStyleDefault
                                             handler:^(__unused UIAlertAction *action) {
        UIAlertController *custom = [UIAlertController
            alertControllerWithTitle:@"Model ID tuỳ chỉnh"
            message:@"Dán Model ID chính xác từ trang quản lý API của nhà cung cấp."
            preferredStyle:UIAlertControllerStyleAlert];
        [custom addTextFieldWithConfigurationHandler:^(UITextField *field) {
            field.text = account.modelIdentifier;
            field.placeholder = @"Model ID";
            field.autocapitalizationType = UITextAutocapitalizationTypeNone;
            field.autocorrectionType = UITextAutocorrectionTypeNo;
            field.clearButtonMode = UITextFieldViewModeWhileEditing;
        }];
        [custom addAction:[UIAlertAction actionWithTitle:@"Lưu"
                                                   style:UIAlertActionStyleDefault
                                                 handler:^(__unused UIAlertAction *saveAction) {
            [self updateAccount:account modelIdentifier:custom.textFields.firstObject.text ?: @""];
        }]];
        [custom addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
        [self presentViewController:custom animated:YES completion:nil];
    }]];
    [picker addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];
    picker.popoverPresentationController.sourceView = self.view;
    picker.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1.0, 1.0);
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)showActionsForAccount:(KGTProviderAccount *)account {
    BOOL isOffline = [account.providerIdentifier isEqualToString:KGTProviderOffline];
    NSString *accountSummary = isOffline
        ? @"Apple Translation · chạy cục bộ · không cần API key"
        : [NSString stringWithFormat:@"%@ · %@\nAPI key: đã lưu an toàn (được ẩn)", account.providerIdentifier, account.modelIdentifier];
    UIAlertController *actions = [UIAlertController alertControllerWithTitle:account.displayName
                                                                      message:accountSummary
                                                               preferredStyle:UIAlertControllerStyleActionSheet];
    [actions addAction:[UIAlertAction actionWithTitle:@"Kiểm tra kết nối nhanh"
                                                style:UIAlertActionStyleDefault
                                              handler:^(__unused UIAlertAction *action) {
        [self confirmConnectionTestForAccount:account mode:KGTTranslationModeQuick];
    }]];
    if ([account.providerIdentifier isEqualToString:KGTProviderOpenAI] ||
        [account.providerIdentifier isEqualToString:KGTProviderGemini]) {
        [actions addAction:[UIAlertAction actionWithTitle:@"Chọn Model"
                                                    style:UIAlertActionStyleDefault
                                                  handler:^(__unused UIAlertAction *action) {
            [self showModelPickerForAccount:account];
        }]];
    }
    if (![account.providerIdentifier isEqualToString:KGTProviderOffline]) {
        [actions addAction:[UIAlertAction actionWithTitle:@"Sửa kết nối"
                                                    style:UIAlertActionStyleDefault
                                                  handler:^(__unused UIAlertAction *action) {
            [self showAccountFormForProvider:account.providerIdentifier existingAccount:account];
        }]];
    }
    if (KGTProviderSupportsAIContext(account.providerIdentifier)) {
        [actions addAction:[UIAlertAction actionWithTitle:@"Kiểm tra AI ngữ cảnh"
                                                    style:UIAlertActionStyleDefault
                                                  handler:^(__unused UIAlertAction *action) {
            [self confirmConnectionTestForAccount:account mode:KGTTranslationModeAIContext];
        }]];
        [actions addAction:[UIAlertAction actionWithTitle:@"Tạo cấu hình AI ngữ cảnh"
                                                    style:UIAlertActionStyleDefault
                                                  handler:^(__unused UIAlertAction *action) {
            [self createProfileForAccount:account role:KGTConnectionProfileRoleAIContext suffix:@"ai"];
        }]];
    } else {
        UIAlertAction *unsupportedAI = [UIAlertAction
            actionWithTitle:@"Không hỗ trợ AI ngữ cảnh (cần OpenAI/Gemini/API tuỳ chỉnh)"
            style:UIAlertActionStyleDefault handler:nil];
        unsupportedAI.enabled = NO;
        [actions addAction:unsupportedAI];
    }
    [actions addAction:[UIAlertAction actionWithTitle:@"Xoá kết nối"
                                                style:UIAlertActionStyleDestructive
                                              handler:^(__unused UIAlertAction *action) {
        [self confirmDeleteAccount:account];
    }]];
    [actions addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];
    actions.popoverPresentationController.sourceView = self.view;
    actions.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1.0, 1.0);
    [self presentViewController:actions animated:YES completion:nil];
}

- (void)confirmConnectionTestForAccount:(KGTProviderAccount *)account mode:(KGTTranslationMode)mode {
    BOOL isOffline = [account.providerIdentifier isEqualToString:KGTProviderOffline];
    BOOL isAIContext = mode == KGTTranslationModeAIContext;
    NSString *testMessage = isOffline
        ? @"Kyo sẽ dịch câu thử bằng Apple Translation ngay trên thiết bị. Không gửi nội dung lên API và không cần API key. Cặp ngôn ngữ cần được Apple hỗ trợ."
        : (isAIContext
            ? @"Kyo sẽ gửi câu thử “Hello” bằng đúng chế độ AI ngữ cảnh tới nhà cung cấp. Đây là request API thật và có thể dùng hạn mức hoặc phát sinh phí theo gói API."
            : @"Kyo sẽ gửi câu thử “Hello” bằng chế độ Dịch nhanh tới nhà cung cấp. Đây là request API thật và có thể dùng hạn mức hoặc phát sinh phí theo gói API.");
    UIAlertController *confirmation = [UIAlertController
        alertControllerWithTitle:isAIContext ? @"Kiểm tra AI ngữ cảnh?" : @"Kiểm tra kết nối?"
        message:testMessage
        preferredStyle:UIAlertControllerStyleAlert];

    __weak typeof(self) weakSelf = self;
    [confirmation addAction:[UIAlertAction actionWithTitle:@"Gửi yêu cầu thử"
                                                     style:UIAlertActionStyleDefault
                                                   handler:^(__unused UIAlertAction *action) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) return;

        NSString *progressMessage = isOffline
            ? @"Đang dịch thử bằng Apple Translation trên thiết bị…"
            : (isAIContext
                ? @"Đang gửi yêu cầu AI ngữ cảnh tới nhà cung cấp…"
                : @"Đang gửi yêu cầu Dịch nhanh tới nhà cung cấp…");
        UIAlertController *progress = [UIAlertController
            alertControllerWithTitle:@"Đang kiểm tra"
            message:progressMessage
            preferredStyle:UIAlertControllerStyleAlert];

        [self presentViewController:progress animated:YES completion:^{
            KGTHTTPTranslationProvider *provider = [[KGTHTTPTranslationProvider alloc]
                initWithAccount:account
                credentialVault:self.credentialVault];

            [provider translateText:@"Hello"
                    sourceLanguage:@"en"
                    targetLanguage:@"vi"
                              mode:mode
                        completion:^(NSString * _Nullable translatedText, NSError * _Nullable error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    __strong typeof(weakSelf) strongSelf = weakSelf;
                    if (!strongSelf) return;

                    void (^showResult)(void) = ^{
                        if (error) {
                            [strongSelf showMessage:isAIContext ? @"Kiểm tra AI thất bại" : @"Kiểm tra thất bại"
                                           message:error.localizedDescription ?: @"Không thể hoàn tất yêu cầu tới nhà cung cấp."];
                        } else {
                            [strongSelf showMessage:isAIContext ? @"AI kết nối thành công" : @"Kết nối thành công"
                                           message:[NSString stringWithFormat:@"Kết quả: %@", translatedText ?: @"(không có nội dung)"]];
                        }
                    };

                    if (progress.presentingViewController) {
                        [progress dismissViewControllerAnimated:YES completion:showResult];
                    } else {
                        showResult();
                    }
                });
            }];
        }];
    }]];
    [confirmation addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:confirmation animated:YES completion:nil];
}
- (void)confirmDeleteAccount:(KGTProviderAccount *)account {
    BOOL isOffline = [account.providerIdentifier isEqualToString:KGTProviderOffline];
    NSString *deleteMessage = isOffline
        ? @"Các cấu hình Dịch nhanh/AI ngữ cảnh dùng bộ dịch cục bộ này cũng sẽ bị xoá."
        : @"Các cấu hình dùng API key này cũng sẽ bị xoá. API key sẽ được xoá khỏi Keychain.";
    UIAlertController *confirmation = [UIAlertController
        alertControllerWithTitle:@"Xoá kết nối?"
        message:deleteMessage
        preferredStyle:UIAlertControllerStyleAlert];

    [confirmation addAction:[UIAlertAction actionWithTitle:@"Xoá"
                                                     style:UIAlertActionStyleDestructive
                                                   handler:^(__unused UIAlertAction *action) {
        NSError *error = nil;
        if (![account.providerIdentifier isEqualToString:KGTProviderOffline] &&
            ![self.credentialVault deleteCredentialForIdentifier:account.credentialIdentifier error:&error]) {
            [self showMessage:@"Lỗi Keychain" message:error.localizedDescription ?: @"Không thể xoá API key."];
            return;
        }

        for (KGTConnectionProfile *profile in [self.profileStore allProfiles]) {
            if ([profile.credentialIdentifier isEqualToString:account.credentialIdentifier]) {
                [self.profileStore deleteProfileWithIdentifier:profile.profileIdentifier error:nil];
            }
        }
        [self.accountStore deleteAccountWithIdentifier:account.accountIdentifier error:nil];
        [self.tableView reloadData];
    }]];
    [confirmation addAction:[UIAlertAction actionWithTitle:@"Huỷ" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:confirmation animated:YES completion:nil];
}

- (void)showActionsForProfile:(KGTConnectionProfile *)profile {
    NSString *role = profile.role == KGTConnectionProfileRoleQuick ? @"Dịch nhanh" : @"AI ngữ cảnh";
    UIAlertController *actions = [UIAlertController alertControllerWithTitle:role
                                                                      message:[NSString stringWithFormat:@"%@ · %@", profile.providerIdentifier, profile.modelIdentifier]
                                                               preferredStyle:UIAlertControllerStyleActionSheet];
    KGTConnectionProfile *activeProfile = [self.profileStore activeProfileForRole:profile.role];
    if (![activeProfile.profileIdentifier isEqualToString:profile.profileIdentifier] && profile.isEnabled) {
        [actions addAction:[UIAlertAction actionWithTitle:@"Đặt làm cấu hình đang dùng"
                                                    style:UIAlertActionStyleDefault
                                                  handler:^(__unused UIAlertAction *action) {
            NSError *error = nil;
            if (![self.profileStore setActiveProfileIdentifier:profile.profileIdentifier
                                                        forRole:profile.role
                                                          error:&error]) {
                [self showMessage:@"Không chọn được cấu hình" message:error.localizedDescription ?: @"Không thể chọn cấu hình."];
                return;
            }
            [self.tableView reloadData];
        }]];
    }
    NSString *toggleTitle = profile.isEnabled ? @"Tắt cấu hình" : @"Bật cấu hình";
    [actions addAction:[UIAlertAction actionWithTitle:toggleTitle
                                                style:UIAlertActionStyleDefault
                                              handler:^(__unused UIAlertAction *action) {
        KGTConnectionProfile *updated = [[KGTConnectionProfile alloc]
            initWithProfileIdentifier:profile.profileIdentifier
            providerIdentifier:profile.providerIdentifier
            credentialIdentifier:profile.credentialIdentifier
            modelIdentifier:profile.modelIdentifier
            role:profile.role
            enabled:!profile.isEnabled];
        [self.profileStore saveProfile:updated error:nil];
        [self.tableView reloadData];
    }]];
    [actions addAction:[UIAlertAction actionWithTitle:@"Xoá cấu hình"
                                                style:UIAlertActionStyleDestructive
                                              handler:^(__unused UIAlertAction *action) {
        [self.profileStore deleteProfileWithIdentifier:profile.profileIdentifier error:nil];
        [self.tableView reloadData];
    }]];
    [actions addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleCancel handler:nil]];
    actions.popoverPresentationController.sourceView = self.view;
    actions.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1.0, 1.0);
    [self presentViewController:actions animated:YES completion:nil];
}

- (NSString *)titleForProvider:(NSString *)providerIdentifier {
    for (NSDictionary *descriptor in self.providerDescriptors) {
        if ([descriptor[@"identifier"] isEqualToString:providerIdentifier]) {
            return descriptor[@"title"];
        }
    }
    return providerIdentifier;
}

- (void)showMessage:(NSString *)title message:(NSString *)message {
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
                                                                   message:message
                                                            preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Đóng" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
