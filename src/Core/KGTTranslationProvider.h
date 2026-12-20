#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, KGTTranslationMode) {
    KGTTranslationModeQuick = 0,
    KGTTranslationModeAIContext = 1,
    KGTTranslationModeHybrid = 2
};

@protocol KGTTranslationProviding <NSObject>

- (void)translateText:(NSString *)text
      sourceLanguage:(nullable NSString *)sourceLanguage
      targetLanguage:(NSString *)targetLanguage
                mode:(KGTTranslationMode)mode
          completion:(void (^)(NSString * _Nullable translatedText,
                               NSError * _Nullable error))completion;

@end

NS_ASSUME_NONNULL_END
