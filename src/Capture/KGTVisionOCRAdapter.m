#import "KGTVisionOCRAdapter.h"
#import <Vision/Vision.h>

NSString * const KGTVisionOCRAdapterErrorDomain = @"com.kyo.gametranslator.visionocr";

@interface KGTVisionOCRAdapter ()
@property (nonatomic) dispatch_queue_t recognitionQueue;
@end

@implementation KGTVisionOCRAdapter

- (instancetype)init {
    self = [super init];
    if (self) {
        _recognitionQueue = dispatch_queue_create("com.kyo.gametranslator.vision-ocr",
                                                   DISPATCH_QUEUE_SERIAL);
    }
    return self;
}

- (NSError *)errorWithCode:(KGTVisionOCRAdapterErrorCode)code description:(NSString *)description {
    return [NSError errorWithDomain:KGTVisionOCRAdapterErrorDomain
                               code:code
                           userInfo:@{NSLocalizedDescriptionKey: description}];
}

- (void)finishWithResults:(NSArray<KGTRecognizedText *> *)results
                    error:(NSError *)error
               completion:(KGTVisionOCRCompletion)completion {
    if (!completion) {
        return;
    }
    dispatch_async(dispatch_get_main_queue(), ^{
        completion(results, error);
    });
}

- (void)recognizeTextInImage:(UIImage *)image
           preferredLanguages:(NSArray<NSString *> *)preferredLanguages
                   completion:(KGTVisionOCRCompletion)completion {
    UIImage *retainedImage = image;
    CGImageRef cgImage = retainedImage.CGImage;
    if (!retainedImage || !cgImage) {
        [self finishWithResults:nil
                          error:[self errorWithCode:KGTVisionOCRAdapterErrorInvalidImage
                                         description:@"The supplied image does not contain a CGImage."]
                     completion:completion];
        return;
    }

    dispatch_async(self.recognitionQueue, ^{
        @autoreleasepool {
        (void)retainedImage; // Keep the CGImage owner alive until Vision finishes.
        VNRecognizeTextRequest *request = [[VNRecognizeTextRequest alloc] init];
        request.recognitionLevel = VNRequestTextRecognitionLevelAccurate;
        request.usesLanguageCorrection = YES;
        if (@available(iOS 16.0, *)) {
            request.automaticallyDetectsLanguage = YES;
        }
        request.minimumTextHeight = 0.012;

        if (preferredLanguages.count > 0) {
            if (@available(iOS 15.0, *)) {
                NSError *languageError = nil;
                NSArray<NSString *> *supported =
                    [request supportedRecognitionLanguagesAndReturnError:&languageError];
                if (supported.count > 0) {
                    NSMutableArray<NSString *> *selected = [NSMutableArray array];
                    for (NSString *language in preferredLanguages) {
                        if ([supported containsObject:language]) {
                            [selected addObject:language];
                        }
                    }
                    if (selected.count > 0) {
                        request.recognitionLanguages = selected;
                    }
                }
            }
        }

        VNImageRequestHandler *handler =
            [[VNImageRequestHandler alloc] initWithCGImage:cgImage options:@{}];
        NSError *recognitionError = nil;
        BOOL success = [handler performRequests:@[request] error:&recognitionError];
        if (!success) {
            [self finishWithResults:nil
                              error:recognitionError ?: [self errorWithCode:KGTVisionOCRAdapterErrorRecognitionFailed
                                                                 description:@"Vision could not process the supplied image."]
                         completion:completion];
            return;
        }

        NSMutableArray<KGTRecognizedText *> *recognized = [NSMutableArray array];
        for (VNRecognizedTextObservation *observation in request.results) {
            VNRecognizedText *candidate = [[observation topCandidates:1] firstObject];
            if (candidate.string.length == 0) {
                continue;
            }

            KGTRecognizedText *item = [[KGTRecognizedText alloc]
                initWithText:candidate.string
                confidence:candidate.confidence
                normalizedBoundingBox:observation.boundingBox];
            [recognized addObject:item];
        }

        [self finishWithResults:[recognized copy] error:nil completion:completion];
        }
    });
}

@end
