#import "KGTAPIManagerViewController.h"
#import "../APIManager/KGTProviderAccount.h"
#import "../APIManager/KGTProviderAccountStore.h"
#import "../APIManager/KGTConnectionProfile.h"
#import "../APIManager/KGTConnectionProfileStore.h"
#import "../APIManager/KGTCredentialVault.h"
#import "../Providers/KGTHTTPTranslationProvider.h"

static NSString * const KGTProviderOpenAI = @"openai";
static NSString * const KGTProviderGemini = @"gemini";
static NSString * const KGTProviderDeepL = @"deepl";
static NSString * const KGTProviderCustom = @"custom";
static NSString * const KGTProviderOffline = @"offline";

@interface KGTAPIManagerViewController ()
@property (nonatomic, strong) KGTProviderAccountStore *accountStore;
@property (nonatomic, strong) KGTConnectionProfileStore *profileStore;
@property (nonatomic, strong) KGTCredentialVault *credentialVault;
@property (nonatomic, copy) NSArray<NSDictionary<NSString *, NSString *> *> *providerDescriptors;
@end

@implementation KGTAPIManagerViewController

- (void)viewDidLoad {
    [super viewDidLoad];

    self.title = @"Engine / API Manager";
    self.tableView.backgroundColor = [UIColor colorWithRed:0.035 green:0.055 blue:0.09 alpha:1.0];
    self.tableView.separatorColor = [UIColor colorWithWhite:1.0 alpha:0.10];
    self.tableView.rowHeight = UITableViewAutomaticDimension;
    self.tableView.estimatedRowHeight = 62.0;

    self.accountStore = [[KGTProviderAccountStore alloc] init];
    self.profileStore = [[KGTConnectionProfileStore alloc] init];
    self.credentialVault = [[KGTCredentialVault alloc] init];

    self.providerDescriptors = @[
        @{@"identifier": KGTProviderOpenAI, @"title": @"OpenAI API"},
        @{@"identifier": KGTProviderGemini, @"title": @"Google Gemini"},
        @{@"identifier": KGTProviderDeepL, @"title": @"DeepL"},
        @{@"identifier": KGTProviderCustom, @"title": @"Custom HTTPS API"},
        @{@"identifier": KGTProviderOffline, @"title": @"Offline engine"}
    ];

    self.navigationItem.rightBarButtonItem = [[UIBarButtonItem alloc]
        initWithBarButtonSystemItem:UIBarButtonSystemItemAdd
        target:self
        action:@selector(addProviderAccount)];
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
        return @"CONNECTION PROFILES";
    }
    return self.providerDescriptors[section][@"title"].uppercaseString;
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    (void)tableView;
    if (section >= (NSInteger)self.providerDescriptors.count) {
        return @"A profile references one provider credential and one model. The same credential can be reused by multiple profiles.";
    }
    NSString *identifier = self.providerDescriptors[section][@"identifier"];
    if ([identifier isEqualToString:KGTProviderOffline]) {
        return @"Offline translation requires a real local translation model. OCR or cached text alone is not offline translation.";
    }
    return @"Credentials are stored separately in iOS Keychain. Provider metadata and model/profile settings contain no API key.";
}

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    (void)tableView;
    if (section == (NSInteger)self.providerDescriptors.count) {
        return [self.profileStore allProfiles].count;
    }
    NSString *providerIdentifier = self.providerDescriptors[section][@"identifier"];
    if ([providerIdentifier isEqualToString:KGTProviderOffline]) {
        return 1;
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
        NSString *role = profile.role == KGTConnectionProfileRoleQuick ? @"Quick" : @"AI Context";
        cell.textLabel.text = profile.profileIdentifier;
        KGTConnectionProfile *activeProfile = [self.profileStore activeProfileForRole:profile.role];
        BOOL isActive = [activeProfile.profileIdentifier isEqualToString:profile.profileIdentifier];
        cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@ · %@%@",
            role, profile.providerIdentifier, profile.modelIdentifier, isActive ? @" · ACTIVE" : @""];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }

    NSString *providerIdentifier = self.providerDescriptors[indexPath.section][@"identifier"];
    NSString *providerTitle = self.providerDescriptors[indexPath.section][@"title"];

    if ([providerIdentifier isEqualToString:KGTProviderOffline]) {
        cell.textLabel.text = @"Local model not configured";
        cell.detailTextLabel.text = @"No offline translation runtime is bundled in this build.";
        cell.textLabel.textColor = [UIColor colorWithWhite:1.0 alpha:0.72];
        cell.selectionStyle = UITableViewCellSelectionStyleNone;
        return cell;
    }

    NSArray<KGTProviderAccount *> *accounts = [self.accountStore accountsForProvider:providerIdentifier];
    if (accounts.count == 0) {
        cell.textLabel.text = [NSString stringWithFormat:@"Add %@ connection", providerTitle];
        cell.detailTextLabel.text = @"No credential stored";
        cell.textLabel.textColor = [UIColor colorWithRed:0.55 green:0.78 blue:1.0 alpha:1.0];
        cell.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
        return cell;
    }

    KGTProviderAccount *account = accounts[indexPath.row];
    cell.textLabel.text = account.displayName;
    cell.detailTextLabel.text = [NSString stringWithFormat:@"%@ · %@",
        account.modelIdentifier, account.isEnabled ? @"Enabled" : @"Disabled"];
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
        [self showMessage:@"Offline model unavailable"
                  message:@"The offline translation engine has not been installed in this development build."];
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
    UIAlertController *picker = [UIAlertController alertControllerWithTitle:@"Add provider"
                                                                     message:@"Choose the service for this credential."
                                                              preferredStyle:UIAlertControllerStyleActionSheet];
    for (NSDictionary *descriptor in self.providerDescriptors) {
        NSString *identifier = descriptor[@"identifier"];
        if ([identifier isEqualToString:KGTProviderOffline]) {
            continue;
        }
        [picker addAction:[UIAlertAction actionWithTitle:descriptor[@"title"]
                                                   style:UIAlertActionStyleDefault
                                                 handler:^(__unused UIAlertAction *action) {
            [self showAddAccountFormForProvider:identifier];
        }]];
    }
    [picker addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    picker.popoverPresentationController.barButtonItem = self.navigationItem.rightBarButtonItem;
    [self presentViewController:picker animated:YES completion:nil];
}

- (void)showAddAccountFormForProvider:(NSString *)providerIdentifier {
    [self showAccountFormForProvider:providerIdentifier existingAccount:nil];
}

- (void)showEditAccountFormForAccount:(KGTProviderAccount *)account {
    [self showAccountFormForProvider:account.providerIdentifier existingAccount:account];
}

- (void)showAccountFormForProvider:(NSString *)providerIdentifier existingAccount:(KGTProviderAccount *)existingAccount {
    NSString *providerTitle = [self titleForProvider:providerIdentifier];
    NSString *formTitle = existingAccount ? @"Edit connection" : [NSString stringWithFormat:@"Add %@", providerTitle];
    NSString *formMessage = existingAccount
        ? @"Leave the API key blank to keep the currently stored Keychain credential."
        : @"The API key is stored in Keychain. Do not paste a key into GitHub or a source file.";
    UIAlertController *form = [UIAlertController alertControllerWithTitle:formTitle
                                                                   message:formMessage
                                                            preferredStyle:UIAlertControllerStyleAlert];

    [form addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = @"Connection name (e.g. Main)";
        field.text = existingAccount.displayName;
        field.autocapitalizationType = UITextAutocapitalizationTypeWords;
        field.clearButtonMode = UITextFieldViewModeWhileEditing;
    }];
    [form addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = [providerIdentifier isEqualToString:KGTProviderDeepL]
            ? @"Model identifier (optional for DeepL)"
            : @"Model identifier";
        field.text = existingAccount.modelIdentifier;
        field.autocapitalizationType = UITextAutocapitalizationTypeNone;
        field.autocorrectionType = UITextAutocorrectionTypeNo;
        field.clearButtonMode = UITextFieldViewModeWhileEditing;
    }];
    [form addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = [providerIdentifier isEqualToString:KGTProviderCustom] ? @"HTTPS endpoint (required)" : @"Custom HTTPS endpoint (optional)";
        field.text = existingAccount.endpointURLString;
        field.keyboardType = UIKeyboardTypeURL;
        field.autocapitalizationType = UITextAutocapitalizationTypeNone;
        field.autocorrectionType = UITextAutocorrectionTypeNo;
    }];
    [form addTextFieldWithConfigurationHandler:^(UITextField *field) {
        field.placeholder = existingAccount ? @"New API key (leave blank to keep current)" : @"API key";
        field.secureTextEntry = YES;
        field.autocapitalizationType = UITextAutocapitalizationTypeNone;
        field.autocorrectionType = UITextAutocorrectionTypeNo;
    }];

    __weak typeof(self) weakSelf = self;
    [form addAction:[UIAlertAction actionWithTitle:@"Save credential"
                                             style:UIAlertActionStyleDefault
                                           handler:^(__unused UIAlertAction *action) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }

        NSString *name = [form.textFields[0].text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        NSString *model = [form.textFields[1].text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if ([providerIdentifier isEqualToString:KGTProviderDeepL] && model.length == 0) {
            model = @"default";
        }
        NSString *endpoint = [form.textFields[2].text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        NSString *key = [form.textFields[3].text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];

        if (name.length == 0 || model.length == 0 || (!existingAccount && key.length == 0)) {
            [self showMessage:@"Missing information"
                      message:@"Connection name and model are required. A new connection also needs an API key."];
            return;
        }
        if ([providerIdentifier isEqualToString:KGTProviderCustom] && endpoint.length == 0) {
            [self showMessage:@"Endpoint required" message:@"Custom API connections require an HTTPS endpoint."];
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
            [self showMessage:@"Invalid connection" message:@"The endpoint must be a valid HTTPS URL."];
            return;
        }

        NSError *error = nil;
        if (key.length > 0 && ![self.credentialVault storeCredential:key forIdentifier:credentialIdentifier error:&error]) {
            [self showMessage:@"Keychain error" message:error.localizedDescription ?: @"Unable to store the API key."];
            return;
        }

        if (![self.accountStore saveAccount:account error:&error]) {
            if (!existingAccount) {
                [self.credentialVault deleteCredentialForIdentifier:credentialIdentifier error:nil];
            }
            [self showMessage:@"Could not save connection"
                      message:error.localizedDescription ?: @"Unable to persist provider settings."];
            return;
        }

        if (existingAccount) {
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
                }
            }
        }

        [self.tableView reloadData];
        if (!existingAccount) {
            [self askForProfileRoleForAccount:account];
        }
    }]];
    [form addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:form animated:YES completion:nil];
}

- (void)askForProfileRoleForAccount:(KGTProviderAccount *)account {
    UIAlertController *choice = [UIAlertController alertControllerWithTitle:@"Create connection profile?"
                                                                    message:@"The saved credential can be reused by multiple profiles."
                                                             preferredStyle:UIAlertControllerStyleActionSheet];

    [choice addAction:[UIAlertAction actionWithTitle:@"Quick"
                                               style:UIAlertActionStyleDefault
                                             handler:^(__unused UIAlertAction *action) {
        [self createProfileForAccount:account role:KGTConnectionProfileRoleQuick suffix:@"quick"];
    }]];
    [choice addAction:[UIAlertAction actionWithTitle:@"AI Context"
                                               style:UIAlertActionStyleDefault
                                             handler:^(__unused UIAlertAction *action) {
        [self createProfileForAccount:account role:KGTConnectionProfileRoleAIContext suffix:@"ai"];
    }]];
    [choice addAction:[UIAlertAction actionWithTitle:@"Both roles"
                                               style:UIAlertActionStyleDefault
                                             handler:^(__unused UIAlertAction *action) {
        [self createProfileForAccount:account role:KGTConnectionProfileRoleQuick suffix:@"quick"];
        [self createProfileForAccount:account role:KGTConnectionProfileRoleAIContext suffix:@"ai"];
    }]];
    [choice addAction:[UIAlertAction actionWithTitle:@"Not now" style:UIAlertActionStyleCancel handler:nil]];
    choice.popoverPresentationController.barButtonItem = self.navigationItem.rightBarButtonItem;
    [self presentViewController:choice animated:YES completion:nil];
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
        [self showMessage:@"Profile error" message:error.localizedDescription ?: @"Unable to save connection profile."];
        return;
    }
    [self.tableView reloadData];
}

- (void)showActionsForAccount:(KGTProviderAccount *)account {
    UIAlertController *actions = [UIAlertController alertControllerWithTitle:account.displayName
                                                                      message:[NSString stringWithFormat:@"%@ · %@\nAPI key: stored securely (hidden)", account.providerIdentifier, account.modelIdentifier]
                                                               preferredStyle:UIAlertControllerStyleActionSheet];
    [actions addAction:[UIAlertAction actionWithTitle:@"Test connection"
                                                style:UIAlertActionStyleDefault
                                              handler:^(__unused UIAlertAction *action) {
        [self confirmConnectionTestForAccount:account];
    }]];
    [actions addAction:[UIAlertAction actionWithTitle:@"Edit connection"
                                                style:UIAlertActionStyleDefault
                                              handler:^(__unused UIAlertAction *action) {
        [self showEditAccountFormForAccount:account];
    }]];
    [actions addAction:[UIAlertAction actionWithTitle:@"Create Quick profile"
                                                style:UIAlertActionStyleDefault
                                              handler:^(__unused UIAlertAction *action) {
        [self createProfileForAccount:account role:KGTConnectionProfileRoleQuick suffix:@"quick"];
    }]];
    [actions addAction:[UIAlertAction actionWithTitle:@"Create AI Context profile"
                                                style:UIAlertActionStyleDefault
                                              handler:^(__unused UIAlertAction *action) {
        [self createProfileForAccount:account role:KGTConnectionProfileRoleAIContext suffix:@"ai"];
    }]];
    [actions addAction:[UIAlertAction actionWithTitle:@"Delete connection"
                                                style:UIAlertActionStyleDestructive
                                              handler:^(__unused UIAlertAction *action) {
        [self confirmDeleteAccount:account];
    }]];
    [actions addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    actions.popoverPresentationController.sourceView = self.view;
    actions.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1.0, 1.0);
    [self presentViewController:actions animated:YES completion:nil];
}

- (void)confirmConnectionTestForAccount:(KGTProviderAccount *)account {
    UIAlertController *confirmation = [UIAlertController
        alertControllerWithTitle:@"Test provider connection?"
        message:@"This sends the short test phrase “Hello” to the selected provider and asks for Vietnamese. It does not send game text or reveal the API key, but it may use API quota or incur a small charge."
        preferredStyle:UIAlertControllerStyleAlert];

    __weak typeof(self) weakSelf = self;
    [confirmation addAction:[UIAlertAction actionWithTitle:@"Send test request"
                                                     style:UIAlertActionStyleDefault
                                                   handler:^(__unused UIAlertAction *action) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            return;
        }

        UIAlertController *progress = [UIAlertController
            alertControllerWithTitle:@"Testing connection"
            message:@"Sending a short request to the provider…"
            preferredStyle:UIAlertControllerStyleAlert];

        [self presentViewController:progress animated:YES completion:^{
            KGTHTTPTranslationProvider *provider = [[KGTHTTPTranslationProvider alloc]
                initWithAccount:account
                credentialVault:self.credentialVault];

            [provider translateText:@"Hello"
                    sourceLanguage:@"en"
                    targetLanguage:@"vi"
                              mode:KGTTranslationModeQuick
                        completion:^(NSString * _Nullable translatedText, NSError * _Nullable error) {
                dispatch_async(dispatch_get_main_queue(), ^{
                    __strong typeof(weakSelf) strongSelf = weakSelf;
                    if (!strongSelf) {
                        return;
                    }

                    void (^showResult)(void) = ^{
                        if (error) {
                            [strongSelf showMessage:@"Connection test failed"
                                           message:error.localizedDescription ?: @"The provider request could not be completed."];
                        } else {
                            [strongSelf showMessage:@"Connection successful"
                                           message:[NSString stringWithFormat:@"The provider returned: %@", translatedText ?: @"(empty response)"]];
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
    [confirmation addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:confirmation animated:YES completion:nil];
}

- (void)confirmDeleteAccount:(KGTProviderAccount *)account {
    UIAlertController *confirmation = [UIAlertController
        alertControllerWithTitle:@"Delete provider connection?"
        message:@"Profiles using this credential will also be removed. The API key will be deleted from Keychain."
        preferredStyle:UIAlertControllerStyleAlert];

    [confirmation addAction:[UIAlertAction actionWithTitle:@"Delete"
                                                     style:UIAlertActionStyleDestructive
                                                   handler:^(__unused UIAlertAction *action) {
        NSError *error = nil;
        if (![self.credentialVault deleteCredentialForIdentifier:account.credentialIdentifier error:&error]) {
            [self showMessage:@"Keychain error" message:error.localizedDescription ?: @"Unable to delete credential."];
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
    [confirmation addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:confirmation animated:YES completion:nil];
}

- (void)showActionsForProfile:(KGTConnectionProfile *)profile {
    UIAlertController *actions = [UIAlertController alertControllerWithTitle:@"Connection profile"
                                                                      message:[NSString stringWithFormat:@"%@ · %@", profile.providerIdentifier, profile.modelIdentifier]
                                                               preferredStyle:UIAlertControllerStyleActionSheet];
    KGTConnectionProfile *activeProfile = [self.profileStore activeProfileForRole:profile.role];
    if (![activeProfile.profileIdentifier isEqualToString:profile.profileIdentifier] && profile.isEnabled) {
        [actions addAction:[UIAlertAction actionWithTitle:@"Set as active for this role"
                                                    style:UIAlertActionStyleDefault
                                                  handler:^(__unused UIAlertAction *action) {
            NSError *error = nil;
            if (![self.profileStore setActiveProfileIdentifier:profile.profileIdentifier
                                                        forRole:profile.role
                                                          error:&error]) {
                [self showMessage:@"Could not select profile" message:error.localizedDescription ?: @"Profile selection failed."];
                return;
            }
            [self.tableView reloadData];
        }]];
    }
    NSString *toggleTitle = profile.isEnabled ? @"Disable profile" : @"Enable profile";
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
    [actions addAction:[UIAlertAction actionWithTitle:@"Delete profile"
                                                style:UIAlertActionStyleDestructive
                                              handler:^(__unused UIAlertAction *action) {
        [self.profileStore deleteProfileWithIdentifier:profile.profileIdentifier error:nil];
        [self.tableView reloadData];
    }]];
    [actions addAction:[UIAlertAction actionWithTitle:@"Cancel" style:UIAlertActionStyleCancel handler:nil]];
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
    [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:alert animated:YES completion:nil];
}

@end
