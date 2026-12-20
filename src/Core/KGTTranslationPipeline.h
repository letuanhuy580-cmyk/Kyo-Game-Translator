#import <Foundation/Foundation.h>
#import "KGTTranslationProvider.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString * const KGTTranslationPipelineErrorDomain;

typedef NS_ENUM(NSInteger, KGTTranslationPipelineErrorCode) {
    KGTTranslationPipelineErrorInvalidInput = 1,
    KGTTranslationPipelineErrorProviderUnavailable = 2,
    KGTTranslationPipelineErrorEmptyResponse = 3,
    KGTTranslationPipelineErrorInputTooLong = 4
};

@interface KGTTranslationPipeline : NSObject

- (instancetype)initWithProvider:(nullable id<KGTTranslationProviding>)provider
    NS_DESIGNATED_INITIALIZER;
- (instancetype)init NS_UNAVAILABLE;

- (void)translateText:(NSString *)text
      sourceLanguage:(nullable NSString *)sourceLanguage
      targetLanguage:(NSString *)targetLanguage
                mode:(KGTTranslationMode)mode
          completion:(void (^)(NSString * _Nullable translatedText,
                               NSError * _Nullable error))completion;

@end

NS_ASSUME_NONNULL_END
