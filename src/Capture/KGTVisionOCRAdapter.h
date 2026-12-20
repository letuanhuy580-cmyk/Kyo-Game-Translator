#import <UIKit/UIKit.h>
#import "KGTRecognizedText.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString * const KGTVisionOCRAdapterErrorDomain;

typedef NS_ENUM(NSInteger, KGTVisionOCRAdapterErrorCode) {
    KGTVisionOCRAdapterErrorInvalidImage = 1,
    KGTVisionOCRAdapterErrorRecognitionFailed = 2
};

typedef void (^KGTVisionOCRCompletion)(NSArray<KGTRecognizedText *> * _Nullable results,
                                       NSError * _Nullable error);

@interface KGTVisionOCRAdapter : NSObject

/// Recognizes text in an image supplied by the caller. The image is processed in memory
/// and is not written to disk. Completion is always delivered on the main queue.
- (void)recognizeTextInImage:(UIImage *)image
           preferredLanguages:(nullable NSArray<NSString *> *)preferredLanguages
                   completion:(KGTVisionOCRCompletion)completion;

@end

NS_ASSUME_NONNULL_END
