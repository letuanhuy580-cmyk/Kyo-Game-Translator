#import <AVKit/AVKit.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

/// Renders translation text into a system-managed Picture in Picture window.
/// This is a PiP video surface, not a transparent cross-app touch overlay.
@interface KGTTranslationPiPController : NSObject
@property (nonatomic, readonly, getter=isPictureInPictureActive) BOOL pictureInPictureActive;
- (void)attachPreviewToView:(UIView *)view;
- (void)updateTranslationText:(NSString *)text;
- (BOOL)startPictureInPictureWithError:(NSError * _Nullable * _Nullable)error;
- (void)stopPictureInPicture;
@end

NS_ASSUME_NONNULL_END
