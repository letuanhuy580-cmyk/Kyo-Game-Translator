#import <UIKit/UIKit.h>
#import "../Core/KGTTranslationProvider.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString * const KGTImageTranslationCoordinatorErrorDomain;

typedef NS_ENUM(NSInteger, KGTImageTranslationCoordinatorErrorCode) {
    KGTImageTranslationCoordinatorErrorNoRecognizedText = 1,
    KGTImageTranslationCoordinatorErrorLowConfidence = 2
};

typedef void (^KGTImageTranslationUpdateHandler)(
    NSString * _Nullable recognizedText,
    NSString * _Nullable translatedText,
    CGFloat averageOCRConfidence,
    BOOL needsReview,
    BOOL isFinal,
    NSError * _Nullable error
);

@interface KGTImageTranslationCoordinator : NSObject

/// Translates text from a caller-supplied image. Hybrid mode may invoke the
/// completion twice: first with the Quick result, then with the final refinement.
- (void)translateImage:(UIImage *)image
     preferredOCRLanguages:(nullable NSArray<NSString *> *)preferredOCRLanguages
           sourceLanguage:(nullable NSString *)sourceLanguage
           targetLanguage:(NSString *)targetLanguage
                     mode:(KGTTranslationMode)mode
               completion:(KGTImageTranslationUpdateHandler)completion;

@end

NS_ASSUME_NONNULL_END
