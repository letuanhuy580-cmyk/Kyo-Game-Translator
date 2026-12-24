#import "KGTHTTPTranslationProvider.h"
#import "KGTOfflineTranslationBridge.h"
#include <stdint.h>

NSString * const KGTHTTPTranslationProviderErrorDomain = @"com.kyo.gametranslator.provider";
static NSString * const KGTProviderOpenAI = @"openai";
static NSString * const KGTProviderGemini = @"gemini";
static NSString * const KGTProviderDeepL = @"deepl";
static NSString * const KGTProviderCustom = @"custom";
static NSString * const KGTProviderOffline = @"offline";
static NSString * const KGTGameAIContextPromptKey = @"KGTGameAIContextPrompt";

@interface KGTHTTPTranslationProvider ()
@property (nonatomic, strong) KGTProviderAccount *account;
@property (nonatomic, strong) KGTCredentialVault *credentialVault;
@property (nonatomic, strong) NSURLSession *session;
@property (nonatomic, strong, nullable) NSURLSessionDataTask *activeTask;
@property (nonatomic) BOOL cancellationRequested;
@end

static void KGTOfflineTranslationDidComplete(
    uintptr_t context,
    const char *translatedText,
    const char *errorMessage
) {
    if (context == 0) return;
    id retainedObject = (__bridge_transfer id)(void *)context;
    void (^completion)(NSString * _Nullable, NSError * _Nullable) = retainedObject;
    if (!completion) return;

    if (translatedText && translatedText[0] != '\0') {
        NSString *result = [NSString stringWithUTF8String:translatedText];
        if (result.length > 0) {
            completion(result, nil);
            return;
        }
    }

    NSString *payload = errorMessage && errorMessage[0] != '\0'
        ? [NSString stringWithUTF8String:errorMessage]
        : @"";
    NSString *category = @"session_failed";
    NSString *message = payload.length > 0 ? payload : @"Apple Translation không thể hoàn tất bản dịch.";
    NSMutableDictionary *userInfo = [@{
        NSLocalizedDescriptionKey: message ?: @"Dịch ngoại tuyến thất bại.",
        @"KGTErrorCategory": category,
        @"KGTTranslationEngine": @"apple_translation"
    } mutableCopy];
    if ([payload hasPrefix:@"KGTERR|"]) {
        NSArray<NSString *> *parts = [payload componentsSeparatedByString:@"|"];
        if (parts.count >= 5 && [parts[1] isEqualToString:@"unsupported_pair"]) {
            category = parts[1].length > 0 ? parts[1] : @"session_failed";
            userInfo[@"KGTErrorCategory"] = category;
            userInfo[@"KGTSourceLanguage"] = parts[2];
            userInfo[@"KGTTargetLanguage"] = parts[3];
            message = [[parts subarrayWithRange:NSMakeRange(4, parts.count - 4)] componentsJoinedByString:@"|"];
        } else if (parts.count >= 3) {
            category = parts[1].length > 0 ? parts[1] : @"session_failed";
            userInfo[@"KGTErrorCategory"] = category;
            message = [[parts subarrayWithRange:NSMakeRange(2, parts.count - 2)] componentsJoinedByString:@"|"];
        }
    }
    userInfo[NSLocalizedDescriptionKey] = message ?: @"Dịch ngoại tuyến thất bại.";
    NSError *error = [NSError errorWithDomain:KGTHTTPTranslationProviderErrorDomain
                                         code:10
                                     userInfo:userInfo];
    completion(nil, error);
}

@implementation KGTHTTPTranslationProvider

- (NSString *)engineIdentifier {
    NSString *identifier = self.account.providerIdentifier.lowercaseString ?: @"unknown";
    return [identifier isEqualToString:KGTProviderOffline] ? @"apple_translation" : identifier;
}

- (instancetype)initWithAccount:(KGTProviderAccount *)account credentialVault:(KGTCredentialVault *)credentialVault {
    NSURLSessionConfiguration *configuration = [NSURLSessionConfiguration ephemeralSessionConfiguration];
    configuration.HTTPShouldSetCookies = NO;
    configuration.HTTPCookieStorage = nil;
    configuration.URLCache = nil;
    configuration.requestCachePolicy = NSURLRequestReloadIgnoringLocalCacheData;
    configuration.timeoutIntervalForRequest = 45.0;
    configuration.timeoutIntervalForResource = 60.0;
    return [self initWithAccount:account credentialVault:credentialVault sessionConfiguration:configuration];
}

- (instancetype)initWithAccount:(KGTProviderAccount *)account
                 credentialVault:(KGTCredentialVault *)credentialVault
            sessionConfiguration:(NSURLSessionConfiguration *)sessionConfiguration {
    NSParameterAssert(account != nil);
    NSParameterAssert(credentialVault != nil);
    NSParameterAssert(sessionConfiguration != nil);
    self = [super init];
    if (self) {
        _account = account;
        _credentialVault = credentialVault;
        _session = [NSURLSession sessionWithConfiguration:sessionConfiguration];
    }
    return self;
}

- (void)cancelActiveRequest {
    NSURLSessionDataTask *task = nil;
    @synchronized (self) {
        self.cancellationRequested = YES;
        task = self.activeTask;
        self.activeTask = nil;
    }
    if (task) [task cancel];
}

- (NSError *)errorWithCode:(NSInteger)code description:(NSString *)description {
    return [NSError errorWithDomain:KGTHTTPTranslationProviderErrorDomain
                               code:code
                           userInfo:@{NSLocalizedDescriptionKey:description ?: @"Translation provider error."}];
}

- (NSURL *)validatedEndpointForProvider:(NSString *)provider {
    NSString *endpointString = self.account.endpointURLString;
    if (endpointString.length == 0) {
        if ([provider isEqualToString:KGTProviderOpenAI]) {
            endpointString = @"https://api.openai.com/v1/responses";
        } else if ([provider isEqualToString:KGTProviderGemini]) {
            NSString *escapedModel = [self.account.modelIdentifier stringByAddingPercentEncodingWithAllowedCharacters:NSCharacterSet.URLPathAllowedCharacterSet];
            if (escapedModel.length == 0 || [escapedModel containsString:@"/"]) return nil;
            endpointString = [NSString stringWithFormat:@"https://generativelanguage.googleapis.com/v1beta/models/%@:generateContent", escapedModel];
        } else if ([provider isEqualToString:KGTProviderDeepL]) {
            endpointString = @"https://api-free.deepl.com/v2/translate";
        } else {
            return nil;
        }
    }
    NSURLComponents *components = [NSURLComponents componentsWithString:endpointString];
    if (![components.scheme.lowercaseString isEqualToString:@"https"] ||
        components.host.length == 0 || components.user.length > 0 ||
        components.password.length > 0 || components.fragment.length > 0 ||
        components.query.length > 0) return nil;
    return components.URL;
}

- (NSString *)translationPromptForText:(NSString *)text sourceLanguage:(NSString *)sourceLanguage
                         targetLanguage:(NSString *)targetLanguage mode:(KGTTranslationMode)mode {
    NSString *source = sourceLanguage.length > 0 ? sourceLanguage : @"auto-detect";
    NSString *style = mode == KGTTranslationModeQuick ? @"Translate naturally and concisely." :
        @"Translate with careful attention to dialogue context, character voice, names, honorifics, terminology and consistent pronouns. Preserve the original meaning; do not add explanations.";
    NSString *prompt = [NSString stringWithFormat:@"%@ Translate from %@ to %@. Return only the translated text.\n\nTEXT:\n%@",
                        style, source, targetLanguage, text];

    // User-provided context is intentionally excluded from Quick mode.
    NSString *context = [[NSUserDefaults standardUserDefaults] stringForKey:KGTGameAIContextPromptKey];
    context = [context stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (mode != KGTTranslationModeQuick && context.length > 0) {
        prompt = [prompt stringByAppendingFormat:@"\n\nADDITIONAL GAME CONTEXT (use only to resolve names, relationships, terminology and tone; do not invent facts):\n%@", context];
    }
    return prompt;
}

- (void)translateText:(NSString *)text sourceLanguage:(NSString *)sourceLanguage
       targetLanguage:(NSString *)targetLanguage mode:(KGTTranslationMode)mode
           completion:(void (^)(NSString * _Nullable, NSError * _Nullable))completion {
    [self performTranslationOfText:text sourceLanguage:sourceLanguage targetLanguage:targetLanguage
                              mode:mode promptOverride:nil quickTranslation:nil completion:completion];
}

- (void)refineText:(NSString *)text quickTranslation:(NSString *)quickTranslation
    sourceLanguage:(NSString *)sourceLanguage targetLanguage:(NSString *)targetLanguage
        completion:(void (^)(NSString * _Nullable, NSError * _Nullable))completion {
    NSString *provider = self.account.providerIdentifier.lowercaseString;
    if (![provider isEqualToString:KGTProviderOpenAI] && ![provider isEqualToString:KGTProviderGemini] &&
        ![provider isEqualToString:KGTProviderCustom]) {
        completion(nil, [self errorWithCode:19 description:@"This provider does not support contextual refinement. The Quick result will be retained."]);
        return;
    }
    NSString *source = sourceLanguage.length > 0 ? sourceLanguage : @"auto-detect";
    NSString *prompt = [NSString stringWithFormat:@"Refine the draft translation of the game dialogue below. Translate from %@ to %@. Use the original text as the source of truth and the Quick translation only as a draft. Preserve character names, terminology, honorifics, pronouns and voice. Do not add commentary. Return only the final translation.\n\nORIGINAL TEXT:\n%@\n\nQUICK TRANSLATION DRAFT:\n%@",
                       source,targetLanguage,text,quickTranslation];
    NSString *context = [[NSUserDefaults standardUserDefaults] stringForKey:KGTGameAIContextPromptKey];
    context = [context stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    if (context.length > 0) {
        prompt = [prompt stringByAppendingFormat:@"\n\nADDITIONAL GAME CONTEXT (use only to resolve names, relationships, terminology and tone; do not invent facts):\n%@", context];
    }
    [self performTranslationOfText:text sourceLanguage:sourceLanguage targetLanguage:targetLanguage
                              mode:KGTTranslationModeAIContext promptOverride:prompt
                  quickTranslation:quickTranslation completion:completion];
}

- (void)performTranslationOfText:(NSString *)text sourceLanguage:(NSString *)sourceLanguage
                 targetLanguage:(NSString *)targetLanguage mode:(KGTTranslationMode)mode
                 promptOverride:(NSString *)promptOverride quickTranslation:(NSString *)quickTranslation
                     completion:(void (^)(NSString * _Nullable, NSError * _Nullable))completion {
    [self performTranslationOfText:text
                     sourceLanguage:sourceLanguage
                     targetLanguage:targetLanguage
                               mode:mode
                     promptOverride:promptOverride
                    quickTranslation:quickTranslation
                        retryCount:0
                         completion:completion];
}

- (void)performTranslationOfText:(NSString *)text sourceLanguage:(NSString *)sourceLanguage
                 targetLanguage:(NSString *)targetLanguage mode:(KGTTranslationMode)mode
                 promptOverride:(NSString *)promptOverride quickTranslation:(NSString *)quickTranslation
                     retryCount:(NSUInteger)retryCount
                     completion:(void (^)(NSString * _Nullable, NSError * _Nullable))completion {
    NSString *provider = self.account.providerIdentifier.lowercaseString;
    if (text.length == 0 || text.length > 20000 || targetLanguage.length == 0) {
        completion(nil,[self errorWithCode:18 description:@"Text must be non-empty and no longer than 20,000 characters, with a target language selected."]);
        return;
    }
    if ([provider isEqualToString:KGTProviderOffline]) {
        if (!completion) return;
        if (@available(iOS 18.0, *)) {
            if (!KGTOfflineTranslate) {
                completion(nil, [self errorWithCode:10
                    description:@"Bộ dịch Apple Translation chưa được liên kết trong bản này."]);
                return;
            }
            void *retainedCompletion = (__bridge_retained void *)[completion copy];
            KGTOfflineTranslate(text.UTF8String,
                                targetLanguage.UTF8String,
                                (uintptr_t)retainedCompletion,
                                KGTOfflineTranslationDidComplete);
        } else {
            completion(nil, [self errorWithCode:10
                description:@"Dịch ngoại tuyến bằng Apple Translation cần iOS 18 trở lên."]);
        }
        return;
    }
    NSURL *endpoint=[self validatedEndpointForProvider:provider];
    if(!endpoint){completion(nil,[self errorWithCode:11 description:@"Provider endpoint is missing or must use HTTPS."]);return;}
    NSError *keychainError=nil;
    NSString *apiKey=[self.credentialVault credentialForIdentifier:self.account.credentialIdentifier error:&keychainError];
    if(apiKey.length==0){completion(nil,keychainError ?: [self errorWithCode:12 description:@"API credential is missing from Keychain."]);return;}

    NSMutableURLRequest *request=[NSMutableURLRequest requestWithURL:endpoint cachePolicy:NSURLRequestReloadIgnoringLocalCacheData timeoutInterval:30.0];
    request.HTTPMethod=@"POST";
    [request setValue:@"application/json" forHTTPHeaderField:@"Content-Type"];
    [request setValue:@"application/json" forHTTPHeaderField:@"Accept"];
    NSString *prompt=promptOverride.length>0 ? promptOverride :
        [self translationPromptForText:text sourceLanguage:sourceLanguage targetLanguage:targetLanguage mode:mode];
    NSDictionary *body=nil;
    if([provider isEqualToString:KGTProviderOpenAI]){
        [request setValue:[NSString stringWithFormat:@"Bearer %@",apiKey] forHTTPHeaderField:@"Authorization"];
        body=@{@"model":self.account.modelIdentifier,
               @"instructions":@"You are a careful game dialogue translator. Output only the translated text.",
               @"input":prompt};
    } else if([provider isEqualToString:KGTProviderGemini]){
        [request setValue:apiKey forHTTPHeaderField:@"x-goog-api-key"];
        NSMutableDictionary *geminiBody = [@{
            @"contents":@[@{@"role":@"user",@"parts":@[@{@"text":prompt}]}]
        } mutableCopy];
        NSString *modelIdentifier = self.account.modelIdentifier.lowercaseString ?: @"";
        BOOL isFlashLite = [modelIdentifier containsString:@"flash-lite"];
        BOOL supportsThinkingLevel = [modelIdentifier hasPrefix:@"gemini-3."] ||
                                     [modelIdentifier hasPrefix:@"gemini-4-"];
        if (supportsThinkingLevel && !isFlashLite) {
            geminiBody[@"generationConfig"] = @{
                @"thinkingConfig": @{ @"thinkingLevel": @"LOW" }
            };
        }
        body = geminiBody;
    } else if([provider isEqualToString:KGTProviderDeepL]){
        [request setValue:[NSString stringWithFormat:@"DeepL-Auth-Key %@",apiKey] forHTTPHeaderField:@"Authorization"];
        NSMutableDictionary *deepL=[@{@"text":@[text],@"target_lang":targetLanguage.uppercaseString} mutableCopy];
        if(sourceLanguage.length>0 && ![sourceLanguage.lowercaseString isEqualToString:@"auto"]) deepL[@"source_lang"]=sourceLanguage.uppercaseString;
        body=deepL;
    } else if([provider isEqualToString:KGTProviderCustom]){
        [request setValue:[NSString stringWithFormat:@"Bearer %@",apiKey] forHTTPHeaderField:@"Authorization"];
        NSMutableDictionary *custom=[@{@"model":self.account.modelIdentifier,@"text":text,
            @"source_language":sourceLanguage ?: [NSNull null],@"target_language":targetLanguage,
            @"mode":mode==KGTTranslationModeQuick?@"quick":(mode==KGTTranslationModeAIContext?@"ai_context":@"hybrid")} mutableCopy];
        if(quickTranslation.length>0) custom[@"quick_translation"]=quickTranslation;
        NSString *context = [[NSUserDefaults standardUserDefaults] stringForKey:KGTGameAIContextPromptKey];
        context = [context stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if (mode != KGTTranslationModeQuick && context.length > 0) custom[@"context"] = context;
        body=custom;
    } else { completion(nil,[self errorWithCode:13 description:@"Unknown translation provider."]);return; }

    NSError *serializationError=nil;
    request.HTTPBody=[NSJSONSerialization dataWithJSONObject:body options:0 error:&serializationError];
    if(!request.HTTPBody || serializationError){completion(nil,serializationError ?: [self errorWithCode:14 description:@"Could not encode provider request."]);return;}

    // Keep the provider (and its NSURLSession) alive until this request finishes.
    // A weak capture here allowed short-lived callers such as the API connection
    // test to release the provider immediately, turning a valid request into
    // NSURLErrorCancelled (-999).
    KGTHTTPTranslationProvider *retainedProvider = self;
    NSURLSessionDataTask *task=[self.session dataTaskWithRequest:request completionHandler:^(NSData *data,NSURLResponse *response,NSError *networkError){
        KGTHTTPTranslationProvider *strongSelf = retainedProvider;
        @synchronized (strongSelf) {
            strongSelf.activeTask = nil;
        }
        if(networkError){completion(nil,networkError);return;}
        NSHTTPURLResponse *http=(NSHTTPURLResponse *)response;
        if(![http isKindOfClass:NSHTTPURLResponse.class]){completion(nil,[strongSelf errorWithCode:15 description:@"Provider returned an invalid HTTP response."]);return;}

        // Gemini may temporarily return HTTP 503 when model capacity is busy.
        // Retry only this transient server condition with bounded exponential
        // backoff; do not retry 429 quota/rate-limit responses or other errors.
        if (http.statusCode == 503 && retryCount < 2) {
            NSTimeInterval retryDelay = retryCount == 0 ? 1.5 : 3.0;
            NSString *retryAfter = [http valueForHTTPHeaderField:@"Retry-After"];
            NSTimeInterval serverDelay = retryAfter.doubleValue;
            if (serverDelay > 0.0 && serverDelay < 10.0) {
                retryDelay = MAX(retryDelay, serverDelay);
            }
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(retryDelay * NSEC_PER_SEC)),
                           dispatch_get_global_queue(QOS_CLASS_UTILITY, 0), ^{
                BOOL cancelled = NO;
                @synchronized (strongSelf) {
                    cancelled = strongSelf.cancellationRequested;
                }
                if (cancelled) {
                    completion(nil, [strongSelf errorWithCode:NSURLErrorCancelled
                                                    description:@"Translation retry was cancelled because a newer request replaced it."]);
                    return;
                }
                [strongSelf performTranslationOfText:text
                                      sourceLanguage:sourceLanguage
                                      targetLanguage:targetLanguage
                                                mode:mode
                                      promptOverride:promptOverride
                                     quickTranslation:quickTranslation
                                         retryCount:retryCount + 1
                                          completion:completion];
            });
            return;
        }

        id payload=nil; NSError *parseError=nil;
        if(data.length>0) payload=[NSJSONSerialization JSONObjectWithData:data options:NSJSONReadingFragmentsAllowed error:&parseError];
        if(http.statusCode<200 || http.statusCode>=300){
            NSString *message=nil;
            if([payload isKindOfClass:NSDictionary.class]){
                NSDictionary *dict=payload; id errorObject=dict[@"error"]; id messageValue=nil;
                if([errorObject isKindOfClass:NSDictionary.class]) messageValue=errorObject[@"message"];
                else if([errorObject isKindOfClass:NSString.class]) messageValue=errorObject;
                if(![messageValue isKindOfClass:NSString.class] || [(NSString *)messageValue length]==0) messageValue=dict[@"message"];
                if([messageValue isKindOfClass:NSString.class]) message=messageValue;
            }
            NSString *safe=message.length>0?message:[NSString stringWithFormat:@"Provider request failed with HTTP %ld.",(long)http.statusCode];
            if(apiKey.length>0 && [safe containsString:apiKey]) safe=[safe stringByReplacingOccurrencesOfString:apiKey withString:@"[redacted]"];

            NSMutableDictionary *errorInfo = [@{NSLocalizedDescriptionKey:safe} mutableCopy];
            if (http.statusCode == 503) {
                errorInfo[@"KGTErrorCategory"] = @"service_unavailable";
            } else if (http.statusCode == 429) {
                errorInfo[@"KGTErrorCategory"] = @"rate_limited";
            }
            NSError *providerError = [NSError errorWithDomain:KGTHTTPTranslationProviderErrorDomain
                                                         code:http.statusCode
                                                     userInfo:errorInfo];
            completion(nil,providerError);return;
        }
        if(![payload isKindOfClass:NSDictionary.class]){completion(nil,parseError ?: [strongSelf errorWithCode:16 description:@"Provider response was not valid JSON."]);return;}
        NSString *translated=[strongSelf extractTranslationFromPayload:payload provider:provider];
        translated=[translated stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
        if(translated.length==0){completion(nil,[strongSelf errorWithCode:17 description:@"Provider response did not contain a translation."]);return;}
        completion(translated,nil);
    }];
    BOOL cancelImmediately = NO;
    @synchronized (self) {
        self.activeTask = task;
        [task resume];
        cancelImmediately = self.cancellationRequested;
    }
    if (cancelImmediately) [task cancel];
}

- (NSString *)extractTranslationFromPayload:(NSDictionary *)payload provider:(NSString *)provider {
    if([provider isEqualToString:KGTProviderOpenAI]){
        // Responses API: output[] -> message -> content[] -> output_text.
        id outputValue=payload[@"output"];
        NSArray *output=[outputValue isKindOfClass:NSArray.class]?outputValue:nil;
        NSMutableArray<NSString *> *outputParts=[NSMutableArray array];
        for(id item in output){
            if(![item isKindOfClass:NSDictionary.class]) continue;
            NSDictionary *message=(NSDictionary *)item;
            if(![message[@"type"] isEqual:@"message"]) continue;
            id contentValue=message[@"content"];
            NSArray *content=[contentValue isKindOfClass:NSArray.class]?contentValue:nil;
            for(id partValue in content){
                if(![partValue isKindOfClass:NSDictionary.class]) continue;
                NSDictionary *part=(NSDictionary *)partValue;
                if([part[@"type"] isEqual:@"output_text"] && [part[@"text"] isKindOfClass:NSString.class]){
                    [outputParts addObject:part[@"text"]];
                }
            }
        }
        if(outputParts.count > 0) return [outputParts componentsJoinedByString:@"\\n"];

        // Compatibility fallback for callers still targeting Chat Completions.
        id choicesValue=payload[@"choices"]; NSArray *choices=[choicesValue isKindOfClass:NSArray.class]?choicesValue:nil;
        id first=choices.firstObject; NSDictionary *choice=[first isKindOfClass:NSDictionary.class]?first:nil;
        id messageValue=choice[@"message"]; NSDictionary *legacyMessage=[messageValue isKindOfClass:NSDictionary.class]?messageValue:nil;
        id legacyContent=legacyMessage[@"content"]; if([legacyContent isKindOfClass:NSString.class]) return legacyContent;
        if([legacyContent isKindOfClass:NSArray.class]){
            NSMutableArray *parts=[NSMutableArray array];
            for(id item in (NSArray *)legacyContent){if(![item isKindOfClass:NSDictionary.class])continue;id t=item[@"text"];if([t isKindOfClass:NSString.class])[parts addObject:t];}
            return [parts componentsJoinedByString:@"\\n"];
        }
    } else if([provider isEqualToString:KGTProviderGemini]){
        id v=payload[@"candidates"]; NSArray *c=[v isKindOfClass:NSArray.class]?v:nil; id first=c.firstObject;
        NSDictionary *candidate=[first isKindOfClass:NSDictionary.class]?first:nil;
        id cv=candidate[@"content"]; NSDictionary *content=[cv isKindOfClass:NSDictionary.class]?cv:nil;
        id pv=content[@"parts"]; NSArray *parts=[pv isKindOfClass:NSArray.class]?pv:nil; NSMutableArray *texts=[NSMutableArray array];
        for(id item in parts){if(![item isKindOfClass:NSDictionary.class])continue;id t=item[@"text"];if([t isKindOfClass:NSString.class])[texts addObject:t];}
        return [texts componentsJoinedByString:@"\n"];
    } else if([provider isEqualToString:KGTProviderDeepL]){
        id v=payload[@"translations"];NSArray *a=[v isKindOfClass:NSArray.class]?v:nil;id first=a.firstObject;
        NSDictionary *d=[first isKindOfClass:NSDictionary.class]?first:nil;id t=d[@"text"];return [t isKindOfClass:NSString.class]?t:@"";
    } else if([provider isEqualToString:KGTProviderCustom]){
        id translated=payload[@"translated_text"] ?: payload[@"translation"];
        if([translated isKindOfClass:NSString.class])return translated;
        id dv=payload[@"data"];NSDictionary *d=[dv isKindOfClass:NSDictionary.class]?dv:nil;
        id nested=d[@"translated_text"] ?: d[@"translation"];return [nested isKindOfClass:NSString.class]?nested:@"";
    }
    return @"";
}
@end
