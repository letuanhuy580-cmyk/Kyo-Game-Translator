#import "KGTHTTPTranslationProvider.h"

NSString * const KGTHTTPTranslationProviderErrorDomain = @"com.kyo.gametranslator.provider";

static NSString * const KGTProviderOpenAI = @"openai";
static NSString * const KGTProviderGemini = @"gemini";
static NSString * const KGTProviderDeepL = @"deepl";
static NSString * const KGTProviderCustom = @"custom";
static NSString * const KGTProviderOffline = @"offline";

@interface KGTHTTPTranslationProvider ()
@property (nonatomic, strong) KGTProviderAccount *account;
@property (nonatomic, strong) KGTCredentialVault *credentialVault;
@property (nonatomic, strong) NSURLSession *session;
@end

@implementation KGTHTTPTranslationProvider

- (instancetype)initWithAccount:(KGTProviderAccount *)account
                 credentialVault:(KGTCredentialVault *)credentialVault {
    NSParameterAssert(account != nil);
    NSParameterAssert(credentialVault != nil);

    self = [super init];
    if (self) {
        _account = account;
        _credentialVault = credentialVault;

        NSURLSessionConfiguration *configuration = [NSURLSessionConfiguration ephemeralSessionConfiguration];
        configuration.HTTPShouldSetCookies = NO;
        configuration.HTTPCookieStorage = nil;
        configuration.URLCache = nil;
        configuration.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
        configuration.timeoutIntervalForRequest = 30.0;
        configuration.timeoutIntervalForResource = 45.0;
        _session = [NSURLSession sessionWithConfiguration:configuration];
    }
    return self;
}

- (NSError *)errorWithCode:(NSInteger)code description:(NSString *)description {
    return [NSError errorWithDomain:KGTHTTPTranslationProviderErrorDomain
                               code:code
                           userInfo:@{NSLocalizedDescriptionKey: description ?: @"Translation provider error."}];
}

- (NSURL *)validatedEndpointForProvider:(NSString *)provider {
    NSString *endpointString = self.account.endpointURLString;
    if (endpointString.length == 0) {
        if ([provider isEqualToString:KGTProviderOpenAI]) {
            endpointString = @"https://api.openai.com/v1/chat/completions";
        } else if ([provider isEqualToString:KGTProviderGemini]) {
            NSString *escapedModel = [self.account.modelIdentifier stringByAddingPercentEncodingWithAllowedCharacters:NSCharacterSet.URLPathAllowedCharacterSet];
            if (escapedModel.length == 0 || [escapedModel containsString:@"/"]) {
                return nil;
            }
            endpointString = [NSString stringWithFormat:@"https://generativelanguage.googleapis.com/v1beta/models/%@:generateContent", escapedModel];
        } else if ([provider isEqualToString:KGTProviderDeepL]) {
            endpointString = @"https://api-free.deepl.com/v2/translate";
        } else {
            return nil;
        }
    }

    NSURLComponents *components = [NSURLComponents componentsWithString:endpointString];
    if (![components.scheme.lowercaseString isEqualToString:@"https"] ||
        components.host.length == 0 ||
        components.user.length > 0 ||
        components.password.length > 0 ||
        components.fragment.length > 0 ||
        components.query.length > 0) {
        return nil;
    }
    return components.URL;
}

- (NSString *)translationPromptForText:(NSString *)text
                        sourceLanguage:(NSString *)sourceLanguage
                        targetLanguage:(NSString *)targetLanguage
                                  mode:(KGTTranslationMode)mode {
    NSString *source = sourceLanguage.length > 0 ? sourceLanguage : @"auto-detect";
    NSString *style = mode == KGTTranslationModeQuick
        ? @"Translate naturally and concisely."
        : @"Translate with careful attention to dialogue context, character voice, names, honorifics, terminology and consistent pronouns. Preserve the original meaning; do not add explanations.";

    return [NSString stringWithFormat:
        @"%@ Translate from %@ to %@. Return only the translated text.\n\nTEXT:\n%@",
        style, source, targetLanguage, text];
}

- (void)translateText:(NSString *)text
      sourceLanguage:(NSString *)sourceLanguage
      targetLanguage:(NSString *)targetLanguage
                mode:(KGTTranslationMode)mode
          completion:(void (^)(NSString * _Nullable, NSError * _Nullable))completion {
    [self performTranslationOfText:text
                    sourceLanguage:sourceLanguage
                    targetLanguage:targetLanguage
                              mode:mode
                     promptOverride:nil
                     quickTranslation:nil
                          completion:completion];
}

- (void)refineText:(NSString *)text
  quickTranslation:(NSString *)quickTranslation
    sourceLanguage:(NSString *)sourceLanguage
    targetLanguage:(NSString *)targetLanguage
        completion:(void (^)(NSString * _Nullable, NSError * _Nullable))completion {
    NSString *provider = self.account.providerIdentifier.lowercaseString;
    if (![provider isEqualToString:KGTProviderOpenAI] &&
        ![provider isEqualToString:KGTProviderGemini] &&
        ![provider isEqualToString:KGTProviderCustom]) {
        completion(nil, [self errorWithCode:19 description:@"This provider does not support contextual refinement. The Quick result will be retained."]);
        return;
    }

    NSString *source = sourceLanguage.length > 0 ? sourceLanguage : @"auto-detect";
    NSString *prompt = [NSString stringWithFormat:
        @"Refine the draft translation of the game dialogue below. Translate from %@ to %@. Use the original text as the source of truth and the Quick translation only as a draft. Preserve character names, terminology, honorifics, pronouns and voice. Do not add commentary. Return only the final translation.\n\nORIGINAL TEXT:\n%@\n\nQUICK TRANSLATION DRAFT:\n%@",
        source, targetLanguage, text, quickTranslation];

    [self performTranslationOfText:text
                    sourceLanguage:sourceLanguage
                    targetLanguage:targetLanguage
                              mode:KGTTranslationModeAIContext
                     promptOverride:prompt
                     quickTranslation:quickTranslation
                          completion:completion];
}

- (void)performTranslationOfText:(NSString *)text
                  sourceLanguage:(NSString *)sourceLanguage
                  targetLanguage:(NSString *)targetLanguage
                            mode:(KGTTranslationMode)mode
                   promptOverride:(NSString *)promptOverride
                   quickTranslation:(NSString *)quickTranslation
                        completion:(void (^)(NSString * _Nullable, NSError * _Nullable))completion {
    NSString *provider = self.account.providerIdentifier.lowercaseString;
    if (text.length == 0 || text.length > 20000 || targetLanguage.length == 0) {
        completion(nil, [self errorWithCode:18 description:@"Text must be non-empty and no longer than 20,000 characters, with a target language selected."]);
        return;
    }
    if ([provider isEqualToString:KGTProviderOffline]) {
        completion(nil, [self errorWithCode:10 description:@"Offline translation model is not installed in this build."]);
        return;
    }

    NSURL *endpoint = [self validatedEndpointForProvider:provider];
    if (!endpoint) {
        completion(nil, [self errorWithCode:11 description:@"Provider endpoint is missing or must use HTTPS."]);
        return;
    }

    NSError *keychainError = nil;
    NSString *apiKey = [self.credentialVault credentialForIdentifier:self.account.credentialIdentifier error:&keychainError];
    if (apiKey.length == 0) {
        completion(nil, keychainError ?: [self errorWithCode:12 description:@"API credential is missing from Keychain."]);
        return;
    }

    NSMutableURLRequest *request = [NSMutableURLRequest requestWithURL:endpoint
                                                          cachePolicy:NSURLRequestReloadIgnoringLocalCacheData
                                                      timeoutInterval:30.0];
    request.HTTPMethod = @"POST";
    [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];

    NSString *prompt = promptOverride.length > 0 ? promptOverride :
        [self translationPromptForText:text
                        sourceLanguage:sourceLanguage
                        targetLanguage:targetLanguage
                                  mode:mode];
    NSDictionary *body = nil;

    if ([provider isEqualToString:KGTProviderOpenAI]) {
        [request setValue:[NSString stringWithFormat:@"Bearer %@", apiKey] forHTTPHeaderField:@"Authorization"];
        body = @{
            @"model": self.account.modelIdentifier,
            @"messages": @[
                @{@"role": @"system", @"content": @"You are a careful game dialogue translator. Output only the translation."},
                @{@"role": @"user", @"content": prompt}
            ]
        };
    } else if ([provider isEqualToString:KGTProviderGemini]) {
        [request setValue:apiKey forHTTPHeaderField:@"x-goog-api-key"];
        body = @{
            @"contents": @[
                @{@"role": @"user", @"parts": @[@{@"text": prompt}]}
            ]
        };
    } else if ([provider isEqualToString:KGTProviderDeepL]) {
        [request setValue:[NSString stringWithFormat:@"DeepL-Auth-Key %@", apiKey] forHTTPHeaderField:@"Authorization"];
        NSMutableDictionary *deepLBody = [@{
            @"text": @[text],
            @"target_lang": targetLanguage.uppercaseString
        } mutableCopy];
        if (sourceLanguage.length > 0 && ![sourceLanguage.lowercaseString isEqualToString:@"auto"]) {
            deepLBody[@"source_lang"] = sourceLanguage.uppercaseString;
        }
        body = deepLBody;
    } else if ([provider isEqualToString:KGTProviderCustom]) {
        [request setValue:[NSString stringWithFormat:@"Bearer %@", apiKey] forHTTPHeaderField:@"Authorization"];
        NSMutableDictionary *customBody = [@{
            @"model": self.account.modelIdentifier,
            @"text": text,
            @"source_language": sourceLanguage ?: [NSNull null],
            @"target_language": targetLanguage,
            @"mode": mode == KGTTranslationModeQuick ? @"quick" :
                     (mode == KGTTranslationModeAIContext ? @"ai_context" : @"hybrid")
        } mutableCopy];
        if (quickTranslation.length > 0) {
            customBody[@"quick_translation"] = quickTranslation;
        }
        body = customBody;
    } else {
        completion(nil, [self errorWithCode:13 description:@"Unknown translation provider."]);
        return;
    }

    NSError *serializationError = nil;
    request.HTTPBody = [NSJSONSerialization dataWithJSONObject:body
                                                       options:0
                                                         error:&serializationError];
    if (!request.HTTPBody || serializationError) {
        completion(nil, serializationError ?: [self errorWithCode:14 description:@"Could not encode provider request."]);
        return;
    }

    __weak typeof(self) weakSelf = self;
    NSURLSessionDataTask *task = [self.session dataTaskWithRequest:request
                                                completionHandler:^(NSData *data, NSURLResponse *response, NSError *networkError) {
        __strong typeof(weakSelf) self = weakSelf;
        if (!self) {
            completion(nil, [NSError errorWithDomain:NSURLErrorDomain code:NSURLErrorCancelled userInfo:nil]);
            return;
        }

        if (networkError) {
            completion(nil, networkError);
            return;
        }

        NSHTTPURLResponse *httpResponse = (NSHTTPURLResponse *)response;
        if (![httpResponse isKindOfClass:NSHTTPURLResponse.class]) {
            completion(nil, [self errorWithCode:15 description:@"Provider returned an invalid HTTP response."]);
            return;
        }

        id payload = nil;
        NSError *parseError = nil;
        if (data.length > 0) {
            payload = [NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingFragmentsAllowed error:&parseError];
        }

        if (httpResponse.statusCode < 200 || httpResponse.statusCode >= 300) {
            NSString *message = nil;
            if ([payload isKindOfClass:NSDictionary.class]) {
                NSDictionary *dictionary = payload;
                id errorObject = dictionary[@"error"];
                id messageValue = nil;
                if ([errorObject isKindOfClass:NSDictionary.class]) {
                    messageValue = errorObject[@"message"];
                } else if ([errorObject isKindOfClass:NSString.class]) {
                    messageValue = errorObject;
                }
                if (![messageValue isKindOfClass:NSString.class] || [(NSString *)messageValue length] == 0) {
                    messageValue = dictionary[@"message"];
                }
                if ([messageValue isKindOfClass:NSString.class]) {
                    message = messageValue;
                }
            }
            NSString *safeMessage = message.length > 0 ? message :
                [NSString stringWithFormat:@"Provider request failed with HTTP %ld.", (long)httpResponse.statusCode];
            if (apiKey.length > 0 && [safeMessage containsString:apiKey]) {
                safeMessage = [safeMessage stringByReplacingOccurrencesOfString:apiKey withString:@"[redacted]"];
            }
            completion(nil, [self errorWithCode:httpResponse.statusCode description:safeMessage]);
            return;
        }

        if (![payload isKindOfClass:NSDictionary.class]) {
            completion(nil, parseError ?: [self errorWithCode:16 description:@"Provider response was not valid JSON."]);
            return;
        }

        NSString *translatedText = [self extractTranslationFromPayload:payload provider:provider];
        translatedText = [translatedText stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (translatedText.length == 0) {
            completion(nil, [self errorWithCode:17 description:@"Provider response did not contain a translation."]);
            return;
        }
        completion(translatedText, nil);
    }];
    [task resume];
}

- (NSString *)extractTranslationFromPayload:(NSDictionary *)payload provider:(NSString *)provider {
    if ([provider isEqualToString:KGTProviderOpenAI]) {
        id choicesValue = payload[@"choices"];
        NSArray *choices = [choicesValue isKindOfClass:NSArray.class] ? choicesValue : nil;
        id firstChoice = choices.firstObject;
        NSDictionary *choice = [firstChoice isKindOfClass:NSDictionary.class] ? firstChoice : nil;
        id messageValue = choice[@"message"];
        NSDictionary *message = [messageValue isKindOfClass:NSDictionary.class] ? messageValue : nil;
        id content = message[@"content"];

        if ([content isKindOfClass:NSString.class]) {
            return content;
        }
        if ([content isKindOfClass:NSArray.class]) {
            NSMutableArray *parts = [NSMutableArray array];
            for (id item in (NSArray *)content) {
                if (![item isKindOfClass:NSDictionary.class]) {
                    continue;
                }
                id text = item[@"text"];
                if ([text isKindOfClass:NSString.class]) {
                    [parts addObject:text];
                }
            }
            return [parts componentsJoinedByString:@"\n"];
        }
    } else if ([provider isEqualToString:KGTProviderGemini]) {
        id candidatesValue = payload[@"candidates"];
        NSArray *candidates = [candidatesValue isKindOfClass:NSArray.class] ? candidatesValue : nil;
        id firstCandidate = candidates.firstObject;
        NSDictionary *candidate = [firstCandidate isKindOfClass:NSDictionary.class] ? firstCandidate : nil;
        id contentValue = candidate[@"content"];
        NSDictionary *content = [contentValue isKindOfClass:NSDictionary.class] ? contentValue : nil;
        id partsValue = content[@"parts"];
        NSArray *parts = [partsValue isKindOfClass:NSArray.class] ? partsValue : nil;
        NSMutableArray *texts = [NSMutableArray array];

        for (id item in parts) {
            if (![item isKindOfClass:NSDictionary.class]) {
                continue;
            }
            id text = item[@"text"];
            if ([text isKindOfClass:NSString.class]) {
                [texts addObject:text];
            }
        }
        return [texts componentsJoinedByString:@"\n"];
    } else if ([provider isEqualToString:KGTProviderDeepL]) {
        id translationsValue = payload[@"translations"];
        NSArray *translations = [translationsValue isKindOfClass:NSArray.class] ? translationsValue : nil;
        id firstTranslation = translations.firstObject;
        NSDictionary *first = [firstTranslation isKindOfClass:NSDictionary.class] ? firstTranslation : nil;
        id text = first[@"text"];
        return [text isKindOfClass:NSString.class] ? text : @"";
    } else if ([provider isEqualToString:KGTProviderCustom]) {
        id translated = payload[@"translated_text"] ?: payload[@"translation"];
        if ([translated isKindOfClass:NSString.class]) {
            return translated;
        }

        id dataValue = payload[@"data"];
        NSDictionary *data = [dataValue isKindOfClass:NSDictionary.class] ? dataValue : nil;
        id nested = data[@"translated_text"] ?: data[@"translation"];
        return [nested isKindOfClass:NSString.class] ? nested : @"";
    }
    return @"";
}

@end
