#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface KGTFloatingPanelView : UIView

- (void)setTranslatedText:(NSString *)translatedText
             originalText:(nullable NSString *)originalText;

- (void)setShowsOriginalText:(BOOL)showsOriginalText;

@end

NS_ASSUME_NONNULL_END
