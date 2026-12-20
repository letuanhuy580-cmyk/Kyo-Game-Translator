#import "KGTImageTranslationCoordinator.h"
#import <math.h>
#import "KGTVisionOCRAdapter.h"
#import "KGTRecognizedText.h"
#import "../Core/KGTTranslationService.h"

NSString * const KGTImageTranslationCoordinatorErrorDomain =
    @"com.kyo.gametranslator.image-translation";

static const CGFloat KGTImageOCRMinimumConfidence = 0.30;
static const CGFloat KGTImageOCRReviewConfidence = 0.58;

@interface KGTImageTranslationCoordinator ()
@property (nonatomic, strong) KGTVisionOCRAdapter *ocrAdapter;
@property (nonatomic, strong) KGTTranslationService *translationService;
@end

@implementation KGTImageTranslationCoordinator

- (instancetype)init {
    self = [super init];
    if (self) {
        _ocrAdapter = [[KGTVisionOCRAdapter alloc] init];
        _translationService = [[KGTTranslationService alloc] init];
    }
    return self;
}

- (NSError *)errorWithCode:(KGTImageTranslationCoordinatorErrorCode)code
                   message:(NSString *)message {
    return [NSError errorWithDomain:KGTImageTranslationCoordinatorErrorDomain
                               code:code
                           userInfo:@{NSLocalizedDescriptionKey: message}];
}

- (NSArray<KGTRecognizedText *> *)readingOrderForResults:(NSArray<KGTRecognizedText *> *)results {
    return [results sortedArrayUsingComparator:^NSComparisonResult(KGTRecognizedText *left,
                                                                   KGTRecognizedText *right) {
        CGFloat leftY = CGRectGetMidY(left.normalizedBoundingBox);
        CGFloat rightY = CGRectGetMidY(right.normalizedBoundingBox);
        if (fabs(leftY - rightY) > 0.018) {
            return leftY > rightY ? NSOrderedAscending : NSOrderedDescending;
        }

        CGFloat leftX = CGRectGetMinX(left.normalizedBoundingBox);
        CGFloat rightX = CGRectGetMinX(right.normalizedBoundingBox);
        if (fabs(leftX - rightX) < 0.001) {
            return NSOrderedSame;
        }
        return leftX < rightX ? NSOrderedAscending : NSOrderedDescending;
    }];
}

- (void)translateImage:(UIImage *)image
     preferredOCRLanguages:(NSArray<NSString *> *)preferredOCRLanguages
           sourceLanguage:(NSString *)sourceLanguage
           targetLanguage:(NSString *)targetLanguage
                     mode:(KGTTranslationMode)mode
               completion:(KGTImageTranslationUpdateHandler)completion {
    if (!completion) {
        return;
    }

    [self.ocrAdapter recognizeTextInImage:image
                        preferredLanguages:preferredOCRLanguages
                                completion:^(NSArray<KGTRecognizedText *> * _Nullable results,
                                             NSError * _Nullable error) {
        if (error) {
            completion(nil, nil, 0.0, YES, YES, error);
            return;
        }

        NSArray<KGTRecognizedText *> *ordered = [self readingOrderForResults:results ?: @[]];
        NSMutableArray<NSString *> *lines = [NSMutableArray array];
        CGFloat totalConfidence = 0.0;
        for (KGTRecognizedText *item in ordered) {
            NSString *line = [item.text stringByTrimmingCharactersInSet:
                NSCharacterSet.whitespaceAndNewlineCharacterSet];
            if (line.length == 0) {
                continue;
            }
            [lines addObject:line];
            totalConfidence += item.confidence;
        }

        if (lines.count == 0) {
            completion(nil, nil, 0.0, YES, YES,
                [self errorWithCode:KGTImageTranslationCoordinatorErrorNoRecognizedText
                            message:@"No readable text was found in the supplied image."]);
            return;
        }

        CGFloat averageConfidence = totalConfidence / (CGFloat)lines.count;
        if (averageConfidence < KGTImageOCRMinimumConfidence) {
            completion([lines componentsJoinedByString:@"\n"], nil, averageConfidence, YES, YES,
                [self errorWithCode:KGTImageTranslationCoordinatorErrorLowConfidence
                            message:@"OCR confidence is too low. Review or correct the recognized text before translating."]);
            return;
        }

        NSString *recognizedText = [lines componentsJoinedByString:@"\n"];
        BOOL needsReview = averageConfidence < KGTImageOCRReviewConfidence;

        [self.translationService translateText:recognizedText
                                sourceLanguage:sourceLanguage
                                targetLanguage:targetLanguage
                                          mode:mode
                                    completion:^(NSString * _Nullable translatedText,
                                                 BOOL isFinal,
                                                 NSError * _Nullable translationError) {
            completion(recognizedText, translatedText, averageConfidence, needsReview,
                       isFinal, translationError);
        }];
    }];
}

@end
