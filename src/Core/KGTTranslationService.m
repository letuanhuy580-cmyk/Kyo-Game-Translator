#import "KGTTranslationService.h"
#import "KGTTranslationPipeline.h"
#import "../APIManager/KGTProviderAccountStore.h"
#import "../APIManager/KGTConnectionProfileStore.h"
#import "../APIManager/KGTProviderAccount.h"
#import "../APIManager/KGTConnectionProfile.h"
#import "../APIManager/KGTCredentialVault.h"
#import "../Providers/KGTHTTPTranslationProvider.h"

NSString * const KGTTranslationServiceErrorDomain = @"com.kyo.gametranslator.service";
static NSString * const KGTOfflineProviderIdentifier = @"offline";
static NSString * const KGTOfflineModelIdentifier = @"apple-translation-local";

@interface KGTTranslationService ()
@property (nonatomic, strong) KGTProviderAccountStore *accountStore;
@property (nonatomic, strong) KGTConnectionProfileStore *profileStore;
@property (nonatomic, strong) KGTCredentialVault *credentialVault;
@property (nonatomic, strong) NSMutableSet<KGTHTTPTranslationProvider *> *activeProviders;
@end

@implementation KGTTranslationService

- (instancetype)init {
    self = [super init];
    if (self) {
        _accountStore = [[KGTProviderAccountStore alloc] init];
        _profileStore = [[KGTConnectionProfileStore alloc] init];
        _credentialVault = [[KGTCredentialVault alloc] init];
        _activeProviders = [NSMutableSet set];
    }
    return self;
}

- (void)registerProvider:(KGTHTTPTranslationProvider *)provider {
    if (!provider) return;
    @synchronized (self) {
        [self.activeProviders addObject:provider];
    }
}

- (void)unregisterProvider:(KGTHTTPTranslationProvider *)provider {
    if (!provider) return;
    @synchronized (self) {
        [self.activeProviders removeObject:provider];
    }
}

- (NSUInteger)cancelPendingTranslations {
    NSArray<KGTHTTPTranslationProvider *> *providers = nil;
    @synchronized (self) {
        providers = self.activeProviders.allObjects;
    }
    for (KGTHTTPTranslationProvider *provider in providers) {
        [provider cancelActiveRequest];
    }
    return providers.count;
}

- (void)deliverText:(NSString *)text
               final:(BOOL)isFinal
               error:(NSError *)error
          completion:(KGTTranslationUpdateHandler)completion {
    if (!completion) {
        return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        completion(text, isFinal, error);
    });
}

- (void)runProvider:(id<KGTTranslationProviding>)provider
               text:(NSString *)text
     sourceLanguage:(NSString *)sourceLanguage
     targetLanguage:(NSString *)targetLanguage
               mode:(KGTTranslationMode)mode
         completion:(void (^)(NSString * _Nullable translatedText, NSError * _Nullable error))completion {
    KGTTranslationPipeline *pipeline = [[KGTTranslationPipeline alloc] initWithProvider:provider];
    [pipeline translateText:text
             sourceLanguage:sourceLanguage
             targetLanguage:targetLanguage
                       mode:mode
                 completion:completion];
}

- (NSError *)serviceError:(NSInteger)code message:(NSString *)message {
    return [self serviceError:code category:nil engine:nil message:message];
}

- (NSError *)serviceError:(NSInteger)code
                 category:(NSString *)category
                   engine:(NSString *)engine
                  message:(NSString *)message {
    NSMutableDictionary *info = [NSMutableDictionary dictionary];
    info[NSLocalizedDescriptionKey] = message ?: @"Translation service configuration error.";
    if (category.length > 0) info[@"KGTErrorCategory"] = category;
    if (engine.length > 0) info[@"KGTTranslationEngine"] = engine;
    return [NSError errorWithDomain:KGTTranslationServiceErrorDomain code:code userInfo:info];
}

- (NSError *)annotatedTranslationError:(NSError *)error engine:(NSString *)engine {
    if (!error) return nil;
    NSMutableDictionary *info = [error.userInfo mutableCopy] ?: [NSMutableDictionary dictionary];
    NSString *safeEngine = engine.length > 0 ? engine : @"unknown";
    info[@"KGTTranslationEngine"] = safeEngine;

    if (![info[@"KGTErrorCategory"] isKindOfClass:NSString.class]) {
        NSString *category = @"provider_error";
        if ([error.domain isEqualToString:NSURLErrorDomain]) {
            category = error.code == NSURLErrorTimedOut ? @"timeout" : @"network_error";
        } else if ([safeEngine isEqualToString:@"apple_translation"]) {
            category = @"session_failed";
        }
        info[@"KGTErrorCategory"] = category;
    }
    return [NSError errorWithDomain:error.domain code:error.code userInfo:info];
}

- (KGTConnectionProfile *)ensureActiveQuickProfileWithOfflineFallback:(NSError **)error {
    // Restore any valid enabled Quick profile before provisioning a local one.
    for (KGTConnectionProfile *candidate in [self.profileStore profilesForRole:KGTConnectionProfileRoleQuick]) {
        KGTProviderAccount *candidateAccount =
            [self.accountStore accountForCredentialIdentifier:candidate.credentialIdentifier];
        if (candidateAccount && candidateAccount.isEnabled &&
            [candidateAccount.providerIdentifier isEqualToString:candidate.providerIdentifier] &&
            [candidateAccount.modelIdentifier isEqualToString:candidate.modelIdentifier]) {
            [self.profileStore setActiveProfileIdentifier:candidate.profileIdentifier
                                                   forRole:KGTConnectionProfileRoleQuick
                                                     error:nil];
            return [self.profileStore activeProfileForRole:KGTConnectionProfileRoleQuick] ?: candidate;
        }
    }

    // If the user already saved an API account but never got a Quick
    // profile, restore that intended connection before choosing the free local
    // provider. The credential is checked in Keychain and is never logged.
    for (KGTProviderAccount *candidate in [self.accountStore allAccounts]) {
        if (!candidate.isEnabled ||
            [candidate.providerIdentifier isEqualToString:KGTOfflineProviderIdentifier]) {
            continue;
        }
        NSString *savedCredential =
            [self.credentialVault credentialForIdentifier:candidate.credentialIdentifier error:nil];
        if (savedCredential.length == 0) continue;

        NSString *profileIdentifier = [NSString stringWithFormat:@"quick-restored-%@", NSUUID.UUID.UUIDString];
        KGTConnectionProfile *restoredProfile = [[KGTConnectionProfile alloc]
            initWithProfileIdentifier:profileIdentifier
            providerIdentifier:candidate.providerIdentifier
            credentialIdentifier:candidate.credentialIdentifier
            modelIdentifier:candidate.modelIdentifier
            role:KGTConnectionProfileRoleQuick
            enabled:YES];
        NSError *restoreError = nil;
        if ([self.profileStore saveProfile:restoredProfile error:&restoreError] &&
            [self.profileStore setActiveProfileIdentifier:profileIdentifier
                                                   forRole:KGTConnectionProfileRoleQuick
                                                     error:&restoreError]) {
            return [self.profileStore activeProfileForRole:KGTConnectionProfileRoleQuick] ?: restoredProfile;
        }
        if (error && !*error) {
            *error = [self serviceError:9 message:restoreError.localizedDescription ?:
                @"Không thể khôi phục cấu hình Dịch nhanh cho kết nối đã lưu."];
        }
        return nil;
    }

    KGTProviderAccount *offlineAccount = nil;
    for (KGTProviderAccount *candidate in [self.accountStore accountsForProvider:KGTOfflineProviderIdentifier]) {
        if (candidate.isEnabled) {
            offlineAccount = candidate;
            break;
        }
    }

    if (!offlineAccount) {
        NSString *identifier = NSUUID.UUID.UUIDString;
        offlineAccount = [[KGTProviderAccount alloc]
            initWithAccountIdentifier:[NSString stringWithFormat:@"offline-%@", identifier]
            providerIdentifier:KGTOfflineProviderIdentifier
            displayName:@"Apple Translation · Cục bộ"
            credentialIdentifier:[NSString stringWithFormat:@"offline-local-%@", identifier]
            modelIdentifier:KGTOfflineModelIdentifier
            endpointURLString:nil
            enabled:YES];
        NSError *storeError = nil;
        if (!offlineAccount || ![self.accountStore saveAccount:offlineAccount error:&storeError]) {
            if (error) {
                *error = [self serviceError:7 message:storeError.localizedDescription ?:
                    @"Không thể tạo cấu hình dịch ngoại tuyến trên thiết bị."];
            }
            return nil;
        }
    }

    for (KGTConnectionProfile *candidate in [self.profileStore allProfiles]) {
        if (candidate.role == KGTConnectionProfileRoleQuick && candidate.isEnabled &&
            [candidate.credentialIdentifier isEqualToString:offlineAccount.credentialIdentifier] &&
            [candidate.providerIdentifier isEqualToString:KGTOfflineProviderIdentifier] &&
            [candidate.modelIdentifier isEqualToString:KGTOfflineModelIdentifier]) {
            [self.profileStore setActiveProfileIdentifier:candidate.profileIdentifier
                                                   forRole:KGTConnectionProfileRoleQuick
                                                     error:nil];
            return [self.profileStore activeProfileForRole:KGTConnectionProfileRoleQuick] ?: candidate;
        }
    }

    NSString *profileIdentifier = [NSString stringWithFormat:@"offline-quick-%@", NSUUID.UUID.UUIDString];
    KGTConnectionProfile *offlineProfile = [[KGTConnectionProfile alloc]
        initWithProfileIdentifier:profileIdentifier
        providerIdentifier:KGTOfflineProviderIdentifier
        credentialIdentifier:offlineAccount.credentialIdentifier
        modelIdentifier:KGTOfflineModelIdentifier
        role:KGTConnectionProfileRoleQuick
        enabled:YES];
    NSError *profileError = nil;
    if (![self.profileStore saveProfile:offlineProfile error:&profileError] ||
        ![self.profileStore setActiveProfileIdentifier:profileIdentifier
                                                forRole:KGTConnectionProfileRoleQuick
                                                  error:&profileError]) {
        if (error) {
            *error = [self serviceError:8 message:profileError.localizedDescription ?:
                @"Không thể kích hoạt cấu hình dịch ngoại tuyến."];
        }
        return nil;
    }
    return [self.profileStore activeProfileForRole:KGTConnectionProfileRoleQuick];
}

- (KGTHTTPTranslationProvider *)providerForRole:(KGTConnectionProfileRole)role error:(NSError **)error {
    KGTConnectionProfile *profile = [self.profileStore activeProfileForRole:role];

    if (role == KGTConnectionProfileRoleAIContext) {
        // An AI profile may be absent when an API account was created by an
        // older build. Resolve only online providers with a readable Keychain
        // credential; never route AI Context through Apple Translation/DeepL.
        BOOL (^accountSupportsAI)(KGTProviderAccount *) = ^BOOL(KGTProviderAccount *candidate) {
            if (!candidate || !candidate.isEnabled || candidate.modelIdentifier.length == 0) return NO;
            NSString *provider = candidate.providerIdentifier.lowercaseString ?: @"";
            return [provider isEqualToString:@"openai"] ||
                   [provider isEqualToString:@"gemini"] ||
                   [provider isEqualToString:@"custom"];
        };
        BOOL (^accountHasCredential)(KGTProviderAccount *) = ^BOOL(KGTProviderAccount *candidate) {
            if (!candidate.credentialIdentifier.length) return NO;
            NSString *credential = [self.credentialVault
                credentialForIdentifier:candidate.credentialIdentifier error:nil];
            return credential.length > 0;
        };
        BOOL (^profileMatchesAccount)(KGTConnectionProfile *, KGTProviderAccount *) =
            ^BOOL(KGTConnectionProfile *candidateProfile, KGTProviderAccount *candidateAccount) {
                return candidateProfile && candidateProfile.isEnabled &&
                    accountSupportsAI(candidateAccount) &&
                    [candidateProfile.providerIdentifier isEqualToString:candidateAccount.providerIdentifier] &&
                    [candidateProfile.modelIdentifier isEqualToString:candidateAccount.modelIdentifier] &&
                    [candidateProfile.credentialIdentifier isEqualToString:candidateAccount.credentialIdentifier] &&
                    accountHasCredential(candidateAccount);
            };

        // 1. Keep the explicitly selected AI profile when it is still usable.
        KGTProviderAccount *activeAIAccount = profile
            ? [self.accountStore accountForCredentialIdentifier:profile.credentialIdentifier]
            : nil;
        if (!profileMatchesAccount(profile, activeAIAccount)) {
            profile = nil;
        }

        // 2. Reuse the active Quick profile only when it points to a valid
        // AI-capable API account. Apple Translation and DeepL are excluded.
        if (!profile) {
            KGTConnectionProfile *quickProfile =
                [self.profileStore activeProfileForRole:KGTConnectionProfileRoleQuick];
            KGTProviderAccount *quickAccount = quickProfile
                ? [self.accountStore accountForCredentialIdentifier:quickProfile.credentialIdentifier]
                : nil;
            if (profileMatchesAccount(quickProfile, quickAccount)) {
                profile = quickProfile;
            }
        }

        // 3. Recover another saved AI profile if the active selection is stale.
        if (!profile) {
            for (KGTConnectionProfile *candidateProfile in
                 [self.profileStore profilesForRole:KGTConnectionProfileRoleAIContext]) {
                KGTProviderAccount *candidateAccount =
                    [self.accountStore accountForCredentialIdentifier:candidateProfile.credentialIdentifier];
                if (!profileMatchesAccount(candidateProfile, candidateAccount)) continue;
                NSError *activationError = nil;
                if ([self.profileStore setActiveProfileIdentifier:candidateProfile.profileIdentifier
                                                            forRole:KGTConnectionProfileRoleAIContext
                                                              error:&activationError]) {
                    profile = [self.profileStore activeProfileForRole:KGTConnectionProfileRoleAIContext] ?: candidateProfile;
                    break;
                }
            }
        }

        // 4. Auto-create an AI profile for a previously saved OpenAI/Gemini/
        // custom account. This repairs accounts created before AI profiles
        // were introduced, without changing the user's active Quick engine.
        if (!profile) {
            for (KGTProviderAccount *candidateAccount in [self.accountStore allAccounts]) {
                if (!accountSupportsAI(candidateAccount) || !accountHasCredential(candidateAccount)) continue;

                KGTConnectionProfile *candidateProfile = nil;
                for (KGTConnectionProfile *savedProfile in
                     [self.profileStore profilesForRole:KGTConnectionProfileRoleAIContext]) {
                    if ([savedProfile.credentialIdentifier isEqualToString:candidateAccount.credentialIdentifier] &&
                        [savedProfile.providerIdentifier isEqualToString:candidateAccount.providerIdentifier] &&
                        [savedProfile.modelIdentifier isEqualToString:candidateAccount.modelIdentifier]) {
                        candidateProfile = savedProfile;
                        break;
                    }
                }

                if (!candidateProfile) {
                    NSString *identifier = [NSString stringWithFormat:@"ai-auto-%@", candidateAccount.accountIdentifier];
                    candidateProfile = [[KGTConnectionProfile alloc]
                        initWithProfileIdentifier:identifier
                        providerIdentifier:candidateAccount.providerIdentifier
                        credentialIdentifier:candidateAccount.credentialIdentifier
                        modelIdentifier:candidateAccount.modelIdentifier
                        role:KGTConnectionProfileRoleAIContext
                        enabled:YES];
                    NSError *saveError = nil;
                    if (![self.profileStore saveProfile:candidateProfile error:&saveError]) continue;
                }

                NSError *activationError = nil;
                if ([self.profileStore setActiveProfileIdentifier:candidateProfile.profileIdentifier
                                                            forRole:KGTConnectionProfileRoleAIContext
                                                              error:&activationError]) {
                    profile = [self.profileStore activeProfileForRole:KGTConnectionProfileRoleAIContext] ?: candidateProfile;
                    break;
                }
            }
        }

        if (!profile) {
            if (error) {
                *error = [self serviceError:10
                    category:@"configuration_missing"
                    engine:@"ai_context_configuration"
                    message:@"Không tìm thấy kết nối AI đã bật kèm API key trong dữ liệu của tiến trình game. Hãy thêm hoặc mở kết nối OpenAI, Gemini hay API tuỳ chỉnh từ menu trong game, sau đó tạo/chọn cấu hình AI ngữ cảnh. Apple Translation và DeepL không thay thế được engine AI."];
            }
            return nil;
        }
    } else if (!profile) {
        profile = [self ensureActiveQuickProfileWithOfflineFallback:error];
    }

    if (!profile) {
        if (error && !*error) {
            *error = [self serviceError:1 message:
                @"No active Quick profile is selected. A local fallback could not be created."];
        }
        return nil;
    }

    KGTProviderAccount *account = [self.accountStore accountForCredentialIdentifier:profile.credentialIdentifier];
    if (!account || !account.isEnabled ||
        ![account.providerIdentifier isEqualToString:profile.providerIdentifier]) {
        if (error) {
            *error = [self serviceError:2 message:@"The selected profile has no matching enabled provider account."];
        }
        return nil;
    }

    if (![account.modelIdentifier isEqualToString:profile.modelIdentifier]) {
        if (error) {
            *error = [self serviceError:3 message:@"The profile model no longer matches the provider account."];
        }
        return nil;
    }

    return [[KGTHTTPTranslationProvider alloc] initWithAccount:account
                                               credentialVault:self.credentialVault];
}
- (void)translateText:(NSString *)text
      sourceLanguage:(NSString *)sourceLanguage
      targetLanguage:(NSString *)targetLanguage
                mode:(KGTTranslationMode)mode
          completion:(KGTTranslationUpdateHandler)completion {
    NSString *normalizedText = [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSString *normalizedTarget = [targetLanguage stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];

    if (normalizedText.length == 0 || normalizedTarget.length == 0) {
        [self deliverText:nil final:YES
                    error:[self serviceError:4 message:@"Source text and target language are required."]
               completion:completion];
        return;
    }

    if (normalizedText.length > 20000) {
        [self deliverText:nil final:YES
                    error:[self serviceError:5 message:@"Text exceeds the 20,000-character request limit."]
               completion:completion];
        return;
    }

    if (mode == KGTTranslationModeHybrid) {
        [self translateHybridText:normalizedText sourceLanguage:sourceLanguage targetLanguage:normalizedTarget completion:completion];
        return;
    }

    KGTConnectionProfileRole role = mode == KGTTranslationModeAIContext
        ? KGTConnectionProfileRoleAIContext
        : KGTConnectionProfileRoleQuick;

    NSError *configurationError = nil;
    KGTHTTPTranslationProvider *provider = [self providerForRole:role error:&configurationError];
    if (!provider) {
        [self deliverText:nil final:YES error:configurationError completion:completion];
        return;
    }

    [self registerProvider:provider];
    [self runProvider:provider
                 text:normalizedText
       sourceLanguage:sourceLanguage
       targetLanguage:normalizedTarget
                 mode:mode
           completion:^(NSString * _Nullable translatedText, NSError * _Nullable error) {
        [self unregisterProvider:provider];
        NSError *annotatedError = error
            ? [self annotatedTranslationError:error engine:provider.engineIdentifier]
            : nil;
        [self deliverText:translatedText final:YES error:annotatedError completion:completion];
    }];
}

- (void)translateHybridText:(NSString *)text
             sourceLanguage:(NSString *)sourceLanguage
             targetLanguage:(NSString *)targetLanguage
                 completion:(KGTTranslationUpdateHandler)completion {
    NSError *quickConfigurationError = nil;
    KGTHTTPTranslationProvider *quickProvider =
        [self providerForRole:KGTConnectionProfileRoleQuick error:&quickConfigurationError];

    if (!quickProvider) {
        [self deliverText:nil final:YES error:quickConfigurationError completion:completion];
        return;
    }

    [self registerProvider:quickProvider];
    [self runProvider:quickProvider
                 text:text
       sourceLanguage:sourceLanguage
       targetLanguage:targetLanguage
                 mode:KGTTranslationModeQuick
           completion:^(NSString * _Nullable quickText, NSError * _Nullable quickError) {
        [self unregisterProvider:quickProvider];
        NSError *annotatedQuickError = quickError
            ? [self annotatedTranslationError:quickError engine:quickProvider.engineIdentifier]
            : nil;
        if (annotatedQuickError || quickText.length == 0) {
            [self deliverText:nil final:YES error:annotatedQuickError ?: [self serviceError:6 message:@"Quick translation returned no text."]
                   completion:completion];
            return;
        }

        // First delivery is intentionally marked non-final; the UI can show it immediately.
        [self deliverText:quickText final:NO error:nil completion:completion];

        NSError *aiConfigurationError = nil;
        KGTHTTPTranslationProvider *aiProvider =
            [self providerForRole:KGTConnectionProfileRoleAIContext error:&aiConfigurationError];

        if (!aiProvider) {
            [self deliverText:quickText final:YES error:aiConfigurationError completion:completion];
            return;
        }

        [self registerProvider:aiProvider];
        KGTTranslationPipeline *refinementPipeline = [[KGTTranslationPipeline alloc] initWithProvider:aiProvider];
        [refinementPipeline refineText:text
                      quickTranslation:quickText
                        sourceLanguage:sourceLanguage
                        targetLanguage:targetLanguage
                            completion:^(NSString * _Nullable refinedText, NSError * _Nullable refineError) {
            [self unregisterProvider:aiProvider];
            NSError *annotatedRefineError = refineError
                ? [self annotatedTranslationError:refineError engine:aiProvider.engineIdentifier]
                : nil;
            if (annotatedRefineError || refinedText.length == 0) {
                // Keep the successful Quick text if refinement fails.
                [self deliverText:quickText final:YES error:annotatedRefineError completion:completion];
                return;
            }
            [self deliverText:refinedText final:YES error:nil completion:completion];
        }];
    }];
}

@end
