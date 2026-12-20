#import <UIKit/UIKit.h>
#import "../Capture/KGTImageTranslationCoordinator.h"
NS_ASSUME_NONNULL_BEGIN
FOUNDATION_EXPORT NSString * const KGTOverlayCoordinatorErrorDomain;
typedef NS_ENUM(NSInteger, KGTOverlayCoordinatorErrorCode) {
    KGTOverlayCoordinatorErrorWrongThread=1,
    KGTOverlayCoordinatorErrorMissingHostWindow=2,
    KGTOverlayCoordinatorErrorAlreadyAttached=3
};
@class KGTFloatingPanelView;
@interface KGTOverlayCoordinator : NSObject
@property (nonatomic,strong,readonly,nullable) KGTFloatingPanelView *panelView;
@property (nonatomic,readonly,getter=isAttached) BOOL attached;
- (BOOL)attachToHostWindow:(UIWindow *)hostWindow error:(NSError * _Nullable * _Nullable)error;
- (void)detach;
- (void)setTranslatedText:(NSString *)translatedText originalText:(nullable NSString *)originalText;
- (void)setPanelVisible:(BOOL)visible;
- (void)translateImage:(UIImage *)image
    preferredOCRLanguages:(nullable NSArray<NSString *> *)preferredOCRLanguages
          sourceLanguage:(nullable NSString *)sourceLanguage
          targetLanguage:(NSString *)targetLanguage
                    mode:(KGTTranslationMode)mode
              completion:(KGTImageTranslationUpdateHandler)completion;
@end
NS_ASSUME_NONNULL_END
