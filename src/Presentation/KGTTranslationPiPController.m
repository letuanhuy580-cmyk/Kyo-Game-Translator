#import "KGTTranslationPiPController.h"
#import <AVFoundation/AVFoundation.h>
#import <CoreImage/CoreImage.h>
#import <CoreVideo/CoreVideo.h>
#import <CoreMedia/CoreMedia.h>

static const size_t KGTPiPFrameWidth = 640;
static const size_t KGTPiPFrameHeight = 360;

@interface KGTTranslationPiPController () <AVPictureInPictureControllerDelegate,
                                            AVPictureInPictureSampleBufferPlaybackDelegate>
@property (nonatomic, strong) AVSampleBufferDisplayLayer *displayLayer;
@property (nonatomic, strong) AVPictureInPictureController *pictureInPictureController;
@property (nonatomic, strong) CIContext *imageContext;
@property (nonatomic, copy) NSString *translationText;
@property (nonatomic) BOOL playbackPaused;
@property (nonatomic, weak) UIView *previewView;
@property (nonatomic) CMTimebaseRef displayTimebase;
@end

@implementation KGTTranslationPiPController

- (instancetype)init {
    self = [super init];
    if (self) {
        _translationText = @"Kyo đang chờ bản dịch…";
        _imageContext = [CIContext contextWithOptions:@{kCIContextUseSoftwareRenderer: @NO}];
        _displayLayer = [[AVSampleBufferDisplayLayer alloc] init];
        _displayLayer.videoGravity = AVLayerVideoGravityResizeAspect;
        _displayLayer.backgroundColor = [UIColor colorWithRed:0.025 green:0.045 blue:0.075 alpha:1.0].CGColor;
        _playbackPaused = NO;
    }
    return self;
}

- (void)dealloc {
    if (_displayTimebase) {
        CFRelease(_displayTimebase);
        _displayTimebase = NULL;
    }
}

- (BOOL)isPictureInPictureActive {
    return self.pictureInPictureController.isPictureInPictureActive;
}

- (void)attachPreviewToView:(UIView *)view {
    if (!view) return;
    self.previewView = view;
    self.displayLayer.frame = view.bounds;
    self.displayLayer.autoresizingMask = kCALayerWidthSizable | kCALayerHeightSizable;
    if (self.displayLayer.superlayer != view.layer) {
        [self.displayLayer removeFromSuperlayer];
        [view.layer addSublayer:self.displayLayer];
    }
    [self enqueueTranslationFrame];
}

- (void)updateTranslationText:(NSString *)text {
    NSString *trimmed = [text stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet];
    self.translationText = trimmed.length > 0 ? trimmed : @"Kyo đang chờ bản dịch…";
    dispatch_async(dispatch_get_main_queue(), ^{
        [self enqueueTranslationFrame];
    });
}

- (BOOL)startPictureInPictureWithError:(NSError **)error {
    if (@available(iOS 15.0, *)) {
        if (![AVPictureInPictureController isPictureInPictureSupported]) {
            if (error) *error = [self errorWithCode:1 message:@"Thiết bị hiện không hỗ trợ Picture in Picture."];
            return NO;
        }
        if (!self.previewView || !self.displayLayer.superlayer) {
            if (error) *error = [self errorWithCode:2 message:@"Khung xem trước PiP chưa được gắn vào giao diện."];
            return NO;
        }

        NSError *audioError = nil;
        AVAudioSession *audioSession = [AVAudioSession sharedInstance];
        [audioSession setCategory:AVAudioSessionCategoryPlayback
                             mode:AVAudioSessionModeSpokenAudio
                          options:AVAudioSessionCategoryOptionMixWithOthers
                            error:&audioError];
        [audioSession setActive:YES error:nil];

        if (!self.pictureInPictureController) {
            AVPictureInPictureControllerContentSource *source =
                [[AVPictureInPictureControllerContentSource alloc]
                    initWithSampleBufferDisplayLayer:self.displayLayer
                                    playbackDelegate:self];
            self.pictureInPictureController =
                [[AVPictureInPictureController alloc] initWithContentSource:source];
            self.pictureInPictureController.delegate = self;
            self.pictureInPictureController.canStartPictureInPictureAutomaticallyFromInline = YES;
            self.pictureInPictureController.requiresLinearPlayback = YES;
        }

        [self enqueueTranslationFrame];
        if (!self.pictureInPictureController.isPictureInPicturePossible) {
            if (error) *error = [self errorWithCode:3 message:@"PiP chưa sẵn sàng. Hãy đợi khung dịch xuất hiện rồi thử lại."];
            return NO;
        }
        [self.pictureInPictureController startPictureInPicture];
        return YES;
    }

    if (error) *error = [self errorWithCode:4 message:@"PiP dạng khung hình tuỳ chỉnh yêu cầu iOS 15 trở lên."];
    return NO;
}

- (void)stopPictureInPicture {
    if (self.pictureInPictureController.isPictureInPictureActive) {
        [self.pictureInPictureController stopPictureInPicture];
    }
}

- (NSError *)errorWithCode:(NSInteger)code message:(NSString *)message {
    return [NSError errorWithDomain:@"com.kyo.gametranslator.pip"
                               code:code
                           userInfo:@{NSLocalizedDescriptionKey: message}];
}

- (void)enqueueTranslationFrame {
    if (!NSThread.isMainThread) {
        dispatch_async(dispatch_get_main_queue(), ^{ [self enqueueTranslationFrame]; });
        return;
    }
    if (!self.displayLayer || !self.imageContext) return;

    CGSize canvasSize = CGSizeMake(KGTPiPFrameWidth, KGTPiPFrameHeight);
    UIGraphicsImageRendererFormat *rendererFormat = [[UIGraphicsImageRendererFormat alloc] init];
    rendererFormat.scale = 1.0;
    rendererFormat.opaque = YES;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc] initWithSize:canvasSize format:rendererFormat];
    UIImage *image = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        CGContextRef cg = context.CGContext;
        CGRect bounds = CGRectMake(0, 0, canvasSize.width, canvasSize.height);
        [[UIColor colorWithRed:0.018 green:0.032 blue:0.060 alpha:1.0] setFill];
        CGContextFillRect(cg, bounds);

        CGRect card = CGRectInset(bounds, 14, 14);
        UIBezierPath *cardPath = [UIBezierPath bezierPathWithRoundedRect:card cornerRadius:28];
        [[UIColor colorWithRed:0.075 green:0.125 blue:0.205 alpha:0.96] setFill];
        [cardPath fill];
        [[UIColor colorWithWhite:1.0 alpha:0.18] setStroke];
        cardPath.lineWidth = 2.0;
        [cardPath stroke];

        NSString *brand = @"KYO  ·  GAME TRANSLATOR";
        NSDictionary *brandStyle = @{
            NSFontAttributeName: [UIFont systemFontOfSize:17 weight:UIFontWeightBold],
            NSForegroundColorAttributeName: [UIColor colorWithRed:0.56 green:0.79 blue:1.0 alpha:1.0]
        };
        [brand drawInRect:CGRectMake(40, 34, 560, 28) withAttributes:brandStyle];

        CGFloat fontSize = 36.0;
        CGRect textRect = CGRectMake(40, 82, 560, 224);
        UIFont *font = [UIFont systemFontOfSize:fontSize weight:UIFontWeightSemibold];
        NSMutableParagraphStyle *paragraph = [[NSMutableParagraphStyle alloc] init];
        paragraph.lineBreakMode = NSLineBreakByWordWrapping;
        paragraph.alignment = NSTextAlignmentLeft;
        NSDictionary *style = @{NSFontAttributeName: font,
                                NSForegroundColorAttributeName: UIColor.whiteColor,
                                NSParagraphStyleAttributeName: paragraph};
        CGSize measured = [self.translationText boundingRectWithSize:textRect.size
                                                             options:NSStringDrawingUsesLineFragmentOrigin |
                                                                     NSStringDrawingUsesFontLeading
                                                          attributes:style
                                                             context:nil].size;
        while ((measured.height > textRect.size.height || measured.width > textRect.size.width) &&
               fontSize > 20.0) {
            fontSize -= 2.0;
            font = [UIFont systemFontOfSize:fontSize weight:UIFontWeightSemibold];
            style = @{NSFontAttributeName: font,
                      NSForegroundColorAttributeName: UIColor.whiteColor,
                      NSParagraphStyleAttributeName: paragraph};
            measured = [self.translationText boundingRectWithSize:textRect.size
                                                          options:NSStringDrawingUsesLineFragmentOrigin |
                                                                  NSStringDrawingUsesFontLeading
                                                       attributes:style
                                                          context:nil].size;
        }
        [self.translationText drawInRect:textRect withAttributes:style];
    }];

    CVPixelBufferRef pixelBuffer = NULL;
    NSDictionary *attributes = @{
        (id)kCVPixelBufferCGImageCompatibilityKey: @YES,
        (id)kCVPixelBufferCGBitmapContextCompatibilityKey: @YES,
        (id)kCVPixelBufferIOSurfacePropertiesKey: @{}
    };
    CVReturn pixelResult = CVPixelBufferCreate(kCFAllocatorDefault,
                                               KGTPiPFrameWidth,
                                               KGTPiPFrameHeight,
                                               kCVPixelFormatType_32BGRA,
                                               (__bridge CFDictionaryRef)attributes,
                                               &pixelBuffer);
    if (pixelResult != kCVReturnSuccess || !pixelBuffer) return;

    CIImage *ciImage = [CIImage imageWithCGImage:image.CGImage];
    CGColorSpaceRef colorSpace = CGColorSpaceCreateDeviceRGB();
    [self.imageContext render:ciImage
              toCVPixelBuffer:pixelBuffer
                       bounds:CGRectMake(0, 0, KGTPiPFrameWidth, KGTPiPFrameHeight)
                   colorSpace:colorSpace];
    if (colorSpace) CGColorSpaceRelease(colorSpace);

    CMVideoFormatDescriptionRef formatDescription = NULL;
    OSStatus formatStatus = CMVideoFormatDescriptionCreateForImageBuffer(
        kCFAllocatorDefault, pixelBuffer, &formatDescription);
    if (formatStatus != noErr || !formatDescription) {
        CVPixelBufferRelease(pixelBuffer);
        return;
    }

    CMSampleTimingInfo timing = {
        .duration = CMTimeMake(1, 2),
        .presentationTimeStamp = CMClockGetTime(CMClockGetHostTimeClock()),
        .decodeTimeStamp = kCMTimeInvalid
    };
    CMSampleBufferRef sampleBuffer = NULL;
    OSStatus sampleStatus = CMSampleBufferCreateReadyWithImageBuffer(
        kCFAllocatorDefault, pixelBuffer, formatDescription, &timing, &sampleBuffer);
    if (sampleStatus == noErr && sampleBuffer) {
        if (self.displayLayer.status == AVQueuedSampleBufferRenderingStatusFailed) {
            [self.displayLayer flush];
        }
        [self.displayLayer enqueueSampleBuffer:sampleBuffer];
        if (@available(iOS 15.0, *)) {
            [self.pictureInPictureController invalidatePlaybackState];
        }
        CFRelease(sampleBuffer);
    }
    CFRelease(formatDescription);
    CVPixelBufferRelease(pixelBuffer);
}

#pragma mark - AVPictureInPictureSampleBufferPlaybackDelegate

- (CMTimeRange)pictureInPictureControllerTimeRangeForPlayback:(AVPictureInPictureController *)pictureInPictureController {
    (void)pictureInPictureController;
    return CMTimeRangeMake(CMTimeMake(0, 1), kCMTimePositiveInfinity);
}

- (BOOL)pictureInPictureControllerIsPlaybackPaused:(AVPictureInPictureController *)pictureInPictureController {
    (void)pictureInPictureController;
    return self.playbackPaused;
}

- (void)pictureInPictureController:(AVPictureInPictureController *)pictureInPictureController
                         setPlaying:(BOOL)playing {
    (void)pictureInPictureController;
    self.playbackPaused = !playing;
}

- (void)pictureInPictureController:(AVPictureInPictureController *)pictureInPictureController
            didTransitionToRenderSize:(CMVideoDimensions)newRenderSize {
    (void)pictureInPictureController;
    (void)newRenderSize;
}

- (void)pictureInPictureController:(AVPictureInPictureController *)pictureInPictureController
                    skipByInterval:(CMTime)skipInterval
                 completionHandler:(void (^)(void))completionHandler {
    (void)pictureInPictureController;
    (void)skipInterval;
    if (completionHandler) completionHandler();
}

- (BOOL)pictureInPictureControllerShouldProhibitBackgroundAudioPlayback:(AVPictureInPictureController *)pictureInPictureController {
    (void)pictureInPictureController;
    return NO;
}

#pragma mark - AVPictureInPictureControllerDelegate

- (void)pictureInPictureControllerDidStartPictureInPicture:(AVPictureInPictureController *)pictureInPictureController {
    (void)pictureInPictureController;
}

- (void)pictureInPictureControllerDidStopPictureInPicture:(AVPictureInPictureController *)pictureInPictureController {
    (void)pictureInPictureController;
}

- (void)pictureInPictureController:(AVPictureInPictureController *)pictureInPictureController
 failedToStartPictureInPictureWithError:(NSError *)error {
    (void)pictureInPictureController;
    NSLog(@"[KyoPiP] Failed to start PiP: %@", error);
}

@end
