#import <Foundation/Foundation.h>
#import "KGTTranslationProvider.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString * const KGTTranslationServiceErrorDomain;

typedef void (^KGTTranslationUpdateHandler)(NSString * _Nullable translatedText,
                                           BOOL isFinal,
                                           NSError * _Nullable error);

@interface KGTTranslationService : NSObject

- (instancetype)init;

- (NSUInteger)cancelPendingTranslations;

- (void)translateText:(NSString *)text
      sourceLanguage:(nullable NSString *)sourceLanguage
      targetLanguage:(NSString *)targetLanguage
                mode:(KGTTranslationMode)mode
          completion:(KGTTranslationUpdateHandler)completion;

@end

NS_ASSUME_NONNULL_END
