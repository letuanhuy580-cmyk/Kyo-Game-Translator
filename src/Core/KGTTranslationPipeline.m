#import "KGTTranslationPipeline.h"

NSString * const KGTTranslationPipelineErrorDomain = @"com.kyo.gametranslator.translation";

@interface KGTTranslationPipeline ()
@property (nonatomic, strong, nullable) id<KGTTranslationProviding> provider;
@property (nonatomic) dispatch_queue_t workQueue;
@end

@implementation KGTTranslationPipeline

- (instancetype)initWithProvider:(id<KGTTranslationProviding>)provider {
    self = [super init];
    if (self) {
        _provider = provider;
        _workQueue = dispatch_queue_create("com.kyo.gametranslator.translation", DISPATCH_QUEUE_CONCURRENT);
    }
    return self;
}

- (void)complete:(void (^)(NSString * _Nullable, NSError * _Nullable))completion
      translated:(NSString * _Nullable)translatedText
           error:(NSError * _Nullable)error {
    if (!completion) {
        return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        completion(translatedText, error);
    });
}

- (void)translateText:(NSString *)text
      sourceLanguage:(nullable NSString *)sourceLanguage
      targetLanguage:(NSString *)targetLanguage
                mode:(KGTTranslationMode)mode
          completion:(void (^)(NSString * _Nullable, NSError * _Nullable))completion {
    NSString *normalizedText = [text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    NSString *normalizedTarget = [targetLanguage stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];

    if (normalizedText.length > 20000) {
        NSError *error = [NSError errorWithDomain:KGTTranslationPipelineErrorDomain
                                             code:KGTTranslationPipelineErrorInputTooLong
                                         userInfo:@{NSLocalizedDescriptionKey: @"Text exceeds the 20,000-character request limit."}];
        [self complete:completion translated:nil error:error];
        return;
    }

    if (normalizedText.length == 0 || normalizedTarget.length == 0) {
        NSError *error = [NSError errorWithDomain:KGTTranslationPipelineErrorDomain
                                             code:KGTTranslationPipelineErrorInvalidInput
                                         userInfo:@{NSLocalizedDescriptionKey: @"Source text and target language are required."}];
        [self complete:completion translated:nil error:error];
        return;
    }

    id<KGTTranslationProviding> provider = self.provider;
    if (!provider) {
        NSError *error = [NSError errorWithDomain:KGTTranslationPipelineErrorDomain
                                             code:KGTTranslationPipelineErrorProviderUnavailable
                                         userInfo:@{NSLocalizedDescriptionKey: @"No translation provider has been configured yet."}];
        [self complete:completion translated:nil error:error];
        return;
    }

    dispatch_async(self.workQueue, ^{
        [provider translateText:normalizedText
                sourceLanguage:sourceLanguage
                targetLanguage:normalizedTarget
                          mode:mode
                    completion:^(NSString * _Nullable translatedText, NSError * _Nullable error) {
            if (error) {
                [self complete:completion translated:nil error:error];
                return;
            }

            NSString *result = [translatedText stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
            if (result.length == 0) {
                NSError *emptyError = [NSError errorWithDomain:KGTTranslationPipelineErrorDomain
                                                          code:KGTTranslationPipelineErrorEmptyResponse
                                                      userInfo:@{NSLocalizedDescriptionKey: @"The provider returned an empty translation."}];
                [self complete:completion translated:nil error:emptyError];
                return;
            }

            [self complete:completion translated:result error:nil];
        }];
    });
}

@end
