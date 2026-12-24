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

@property (nonatomic, copy, nullable) dispatch_block_t openDisplaySettingsHandler;
@property (nonatomic, copy, nullable) dispatch_block_t openAPIHandler;
@property (nonatomic, copy, nullable) dispatch_block_t openAIContextHandler;
@property (nonatomic, copy, nullable) dispatch_block_t toggleScanningHandler;
@property (nonatomic, copy, nullable) dispatch_block_t rescanHandler;
@property (nonatomic, copy, nullable) dispatch_block_t resetFramesHandler;
@property (nonatomic, copy, nullable) dispatch_block_t chooseModeHandler;
@property (nonatomic, copy, nullable) NSString * _Nullable (^diagnosticsTextHandler)(void);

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
