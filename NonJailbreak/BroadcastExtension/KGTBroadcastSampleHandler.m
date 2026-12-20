#import "KGTBroadcastSampleHandler.h"
#import "../Shared/KGTBroadcastShared.h"
#import <Vision/Vision.h>
#import <CoreMedia/CoreMedia.h>
#import <CoreVideo/CoreVideo.h>
#import <QuartzCore/QuartzCore.h>
#import <math.h>

static const NSTimeInterval KGTMinimumOCRInterval = 1.0;

@interface KGTBroadcastSampleHandler ()
@property (nonatomic) NSTimeInterval lastOCRTime;
@property (nonatomic, copy) NSString *lastRecognizedText;
@property (nonatomic, strong) dispatch_queue_t recognitionQueue;
@end

@implementation KGTBroadcastSampleHandler

- (void)broadcastStartedWithSetupInfo:(NSDictionary<NSString *,NSObject *> *)setupInfo {
    (void)setupInfo;
    NSURL *containerURL = KGTBroadcastSharedContainerURL();
    if (!containerURL) {
        NSError *error = [NSError errorWithDomain:@"com.kyo.gametranslator.broadcast"
                                             code:1
                                         userInfo:@{NSLocalizedDescriptionKey:
                                             @"Kyo's App Group is unavailable. The app and extension must be signed with the same App Group entitlement."}];
        [self finishBroadcastWithError:error];
        return;
    }

    self.lastOCRTime = 0.0;
    self.lastRecognizedText = @"";
    self.recognitionQueue = dispatch_queue_create("com.kyo.gametranslator.broadcast.vision", DISPATCH_QUEUE_SERIAL);
    self.recognitionRequest = [[VNRecognizeTextRequest alloc] init];
    self.recognitionRequest.recognitionLevel = VNRequestTextRecognitionLevelAccurate;
    self.recognitionRequest.usesLanguageCorrection = YES;
    if (@available(iOS 16.0, *)) {
        self.recognitionRequest.automaticallyDetectsLanguage = YES;
    }
    [self writePayload:@{@"state": @"started",
                         @"sourceText": @"",
                         @"timestamp": @([[NSDate date] timeIntervalSince1970])}];
}

- (void)broadcastPaused {
    [self writePayload:@{@"state": @"paused",
                         @"sourceText": self.lastRecognizedText ?: @"",
                         @"timestamp": @([[NSDate date] timeIntervalSince1970])}];
}

- (void)broadcastResumed {
    [self writePayload:@{@"state": @"started",
                         @"sourceText": self.lastRecognizedText ?: @"",
                         @"timestamp": @([[NSDate date] timeIntervalSince1970])}];
}

- (void)broadcastFinished {
    [self writePayload:@{@"state": @"stopped",
                         @"sourceText": self.lastRecognizedText ?: @"",
                         @"timestamp": @([[NSDate date] timeIntervalSince1970])}];
}

- (void)processSampleBuffer:(CMSampleBufferRef)sampleBuffer
                   withType:(RPSampleBufferType)sampleBufferType {
    if (sampleBufferType != RPSampleBufferTypeVideo || !sampleBuffer) {
        return;
    }

    NSTimeInterval now = CACurrentMediaTime();
    if (now - self.lastOCRTime < KGTMinimumOCRInterval) {
        return;
    }
    self.lastOCRTime = now;

    CVPixelBufferRef pixelBuffer = CMSampleBufferGetImageBuffer(sampleBuffer);
    if (!pixelBuffer) {
        return;
    }

    size_t frameWidth = CVPixelBufferGetWidth(pixelBuffer);
    size_t frameHeight = CVPixelBufferGetHeight(pixelBuffer);
    CVPixelBufferRetain(pixelBuffer);
    dispatch_async(self.recognitionQueue, ^{
        @autoreleasepool {
            VNRecognizeTextRequest *request = [[VNRecognizeTextRequest alloc] init];
            request.recognitionLevel = VNRequestTextRecognitionLevelAccurate;
            request.usesLanguageCorrection = YES;
            if (@available(iOS 16.0, *)) {
                request.automaticallyDetectsLanguage = YES;
            }

            NSUserDefaults *defaults = [[NSUserDefaults alloc]
                initWithSuiteName:KGTBroadcastAppGroupIdentifier];
            NSDictionary *regionValue = [defaults dictionaryForKey:KGTBroadcastScanRegionDefaultsKey];
            CGRect region = CGRectMake(0.05, 0.05, 0.90, 0.40);
            if ([regionValue isKindOfClass:NSDictionary.class]) {
                CGFloat x = [regionValue[@"x"] doubleValue];
                CGFloat y = [regionValue[@"y"] doubleValue];
                CGFloat width = [regionValue[@"width"] doubleValue];
                CGFloat height = [regionValue[@"height"] doubleValue];
                CGRect candidate = CGRectMake(x, y, width, height);
                if (isfinite(x) && isfinite(y) && isfinite(width) && isfinite(height) && !CGRectIsEmpty(candidate) &&
                    candidate.origin.x >= 0.0 && candidate.origin.y >= 0.0 &&
                    CGRectGetMaxX(candidate) <= 1.0 && CGRectGetMaxY(candidate) <= 1.0) {
                    region = candidate;
                }
            }
            request.regionOfInterest = region;

            VNImageRequestHandler *handler =
                [[VNImageRequestHandler alloc] initWithCVPixelBuffer:pixelBuffer options:@{}];
            NSError *recognitionError = nil;
            BOOL success = [handler performRequests:@[request] error:&recognitionError];
            CVPixelBufferRelease(pixelBuffer);

            if (!success) {
                [self writePayload:@{@"state": @"error",
                                     @"sourceText": self.lastRecognizedText ?: @"",
                                     @"error": recognitionError.localizedDescription ?: @"Vision OCR failed.",
                                     @"timestamp": @([[NSDate date] timeIntervalSince1970])}];
                return;
            }

            NSArray<VNRecognizedTextObservation *> *observations = request.results ?: @[];
            NSArray<VNRecognizedTextObservation *> *ordered =
                [observations sortedArrayUsingComparator:^NSComparisonResult(
                    VNRecognizedTextObservation *left,
                    VNRecognizedTextObservation *right) {
                    CGFloat leftY = CGRectGetMidY(left.boundingBox);
                    CGFloat rightY = CGRectGetMidY(right.boundingBox);
                    if (fabs(leftY - rightY) > 0.018) {
                        return leftY > rightY ? NSOrderedAscending : NSOrderedDescending;
                    }
                    CGFloat leftX = CGRectGetMinX(left.boundingBox);
                    CGFloat rightX = CGRectGetMinX(right.boundingBox);
                    if (fabs(leftX - rightX) < 0.001) return NSOrderedSame;
                    return leftX < rightX ? NSOrderedAscending : NSOrderedDescending;
                }];

            NSMutableArray<NSString *> *lines = [NSMutableArray array];
            for (VNRecognizedTextObservation *observation in ordered) {
                VNRecognizedText *candidate = [[observation topCandidates:1] firstObject];
                NSString *line = [candidate.string stringByTrimmingCharactersInSet:
                    NSCharacterSet.whitespaceAndNewlineCharacterSet];
                if (line.length > 0) [lines addObject:line];
            }

            NSString *recognizedText = [lines componentsJoinedByString:@"\n"];
            if (recognizedText.length == 0 ||
                [recognizedText isEqualToString:self.lastRecognizedText]) {
                return;
            }

            self.lastRecognizedText = recognizedText;
            [self writePayload:@{@"state": @"reading",
                                 @"sourceText": recognizedText,
                                 @"timestamp": @([[NSDate date] timeIntervalSince1970]),
                                 @"width": @(frameWidth),
                                 @"height": @(frameHeight)}];
        }
    });
}

- (void)writePayload:(NSDictionary<NSString *, id> *)payload {
    NSURL *containerURL = KGTBroadcastSharedContainerURL();
    if (!containerURL) return;

    NSError *jsonError = nil;
    NSData *data = [NSJSONSerialization dataWithJSONObject:payload options:0 error:&jsonError];
    if (!data) return;

    NSURL *fileURL = [containerURL URLByAppendingPathComponent:KGTBroadcastLatestOCRFileName];
    [data writeToURL:fileURL options:NSDataWritingAtomic error:nil];
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
        KGTBroadcastDarwinNotificationName, NULL, NULL, YES);
}

@end
