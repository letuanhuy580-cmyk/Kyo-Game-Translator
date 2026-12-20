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

- (void)refineText:(NSString *)text
  quickTranslation:(NSString *)quickTranslation
    sourceLanguage:(NSString *)sourceLanguage
    targetLanguage:(NSString *)targetLanguage
        completion:(void (^)(NSString * _Nullable, NSError * _Nullable))completion {
    NSString *normalizedText = [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSString *normalizedDraft = [quickTranslation stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    NSString *normalizedTarget = [targetLanguage stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];

    if (normalizedText.length == 0 || normalizedDraft.length == 0 || normalizedTarget.length == 0) {
        NSError *error = [NSError errorWithDomain:KGTTranslationPipelineErrorDomain
                                             code:KGTTranslationPipelineErrorInvalidInput
                                         userInfo:@{NSLocalizedDescriptionKey: @"Original text, Quick draft and target language are required for refinement."}];
        [self complete:completion translated:nil error:error];
        return;
    }
    if (normalizedText.length > 20000 || normalizedDraft.length > 20000) {
        NSError *error = [NSError errorWithDomain:KGTTranslationPipelineErrorDomain
                                             code:KGTTranslationPipelineErrorInputTooLong
                                         userInfo:@{NSLocalizedDescriptionKey: @"Source text or Quick draft exceeds the 20,000-character limit."}];
        [self complete:completion translated:nil error:error];
        return;
    }

    id<KGTTranslationProviding> provider = self.provider;
    if (!provider || ![provider respondsToSelector:@selector(refineText:quickTranslation:sourceLanguage:targetLanguage:completion:)]) {
        NSError *error = [NSError errorWithDomain:KGTTranslationPipelineErrorDomain
                                             code:KGTTranslationPipelineErrorProviderUnavailable
                                         userInfo:@{NSLocalizedDescriptionKey: @"The selected AI provider does not support contextual refinement. The Quick translation can still be kept."}];
        [self complete:completion translated:nil error:error];
        return;
    }

    dispatch_async(self.workQueue, ^{
        [provider refineText:normalizedText
            quickTranslation:normalizedDraft
              sourceLanguage:sourceLanguage
              targetLanguage:normalizedTarget
                  completion:^(NSString * _Nullable refinedText, NSError * _Nullable error) {
            if (error) {
                [self complete:completion translated:nil error:error];
                return;
            }

            NSString *result = [refinedText stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
            if (result.length == 0) {
                NSError *emptyError = [NSError errorWithDomain:KGTTranslationPipelineErrorDomain
                                                          code:KGTTranslationPipelineErrorEmptyResponse
                                                      userInfo:@{NSLocalizedDescriptionKey: @"The provider returned an empty refinement."}];
                [self complete:completion translated:nil error:emptyError];
                return;
            }
            [self complete:completion translated:result error:nil];
        }];
    });
}


@end
