#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface KGTDisplaySettingsViewController : UIViewController

@property (nonatomic) CGRect currentTranslationNormalizedRect;
@property (nonatomic) NSTextAlignment currentTextAlignment;
@property (nonatomic) UIControlContentVerticalAlignment currentVerticalAlignment;
@property (nonatomic) BOOL showsLatestTranslation;

@property (nonatomic, copy, nullable) void (^applyHandler)(
    CGRect normalizedRect,
    NSTextAlignment horizontalAlignment,
    UIControlContentVerticalAlignment verticalAlignment,
    BOOL showsLatestTranslation
);
@property (nonatomic, copy, nullable) dispatch_block_t openAPIHandler;
@property (nonatomic, copy, nullable) dispatch_block_t chooseModeHandler;

@end

NS_ASSUME_NONNULL_END
