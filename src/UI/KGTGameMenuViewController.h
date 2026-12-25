#import <UIKit/UIKit.h>
#import <dispatch/dispatch.h>

NS_ASSUME_NONNULL_BEGIN

@interface KGTGameMenuViewController : UIViewController

@property (nonatomic, copy) NSString *scanStateText;
@property (nonatomic, copy) NSString *ocrStatusText;
@property (nonatomic, copy) NSString *recognizedText;
@property (nonatomic, copy) NSString *translatedText;
@property (nonatomic, copy) NSString *translationErrorText;
@property (nonatomic, copy) NSString *translationModeText;
@property (nonatomic) NSInteger translationPlacement; // 0 top-left, 1 top-right, 2 center
@property (nonatomic) NSInteger translationAlignment; // 0 left, 1 center, 2 right
@property (nonatomic) NSInteger translationTextColor; // 0 white, 1 yellow, 2 cyan, 3 green, 4 pink
@property (nonatomic) CGFloat translationFontSize; // 12...32 points
@property (nonatomic) NSInteger translationTextEffect; // 0 shadow, 1 outline, 2 glow, 3 glass, 4 none

@property (nonatomic, copy, nullable) dispatch_block_t openAPIHandler;
@property (nonatomic, copy, nullable) dispatch_block_t openAIContextHandler;
@property (nonatomic, copy, nullable) dispatch_block_t toggleScanningHandler;
@property (nonatomic, copy, nullable) dispatch_block_t rescanHandler;
@property (nonatomic, copy, nullable) dispatch_block_t resetFramesHandler;
@property (nonatomic, copy, nullable) dispatch_block_t chooseModeHandler;
@property (nonatomic, copy, nullable) NSString * _Nullable (^diagnosticsTextHandler)(void);
@property (nonatomic, copy, nullable) void (^translationLayoutChangedHandler)(NSInteger placement, NSInteger alignment);
@property (nonatomic, copy, nullable) void (^translationStyleChangedHandler)(NSInteger color, CGFloat fontSize, NSInteger effect);

- (void)updateLiveStateWithScanState:(NSString *)scanState
                              ocrStatus:(NSString *)ocrStatus
                         recognizedText:(NSString *)recognizedText
                          translatedText:(NSString *)translatedText
                    translationErrorText:(NSString *)translationErrorText
                        translationMode:(NSString *)translationMode
                            isScanning:(BOOL)isScanning;

- (instancetype)initWithScanState:(NSString *)scanState
                       ocrStatus:(NSString *)ocrStatus
                  recognizedText:(NSString *)recognizedText
                   translatedText:(NSString *)translatedText
             translationErrorText:(NSString *)translationErrorText
                 translationMode:(NSString *)translationMode
                     isScanning:(BOOL)isScanning;

@end

NS_ASSUME_NONNULL_END
