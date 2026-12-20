#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface KGTFloatingPanelView : UIView
@property (nonatomic, strong, readonly) UIView *dragHandleView;
@property (nonatomic, copy, nullable) dispatch_block_t hideHandler;
- (void)setTranslatedText:(NSString *)translatedText originalText:(nullable NSString *)originalText;
- (void)setShowsOriginalText:(BOOL)showsOriginalText;
- (void)setCollapsed:(BOOL)collapsed;
@end

NS_ASSUME_NONNULL_END
