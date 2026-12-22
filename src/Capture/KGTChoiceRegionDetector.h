#import <Foundation/Foundation.h>
#import "KGTRecognizedText.h"

NS_ASSUME_NONNULL_BEGIN

@interface KGTChoiceGroup : NSObject
@property (nonatomic, copy, readonly) NSArray<KGTRecognizedText *> *items;
@property (nonatomic, readonly) CGRect normalizedBoundingBox;
@property (nonatomic, readonly) CGFloat confidence;
@end

/// Groups OCR lines into a variable-length vertical answer list.
/// This is a conservative geometry heuristic; callers should only present
/// a choice HUD after the same group is observed in consecutive frames.
@interface KGTChoiceRegionDetector : NSObject
- (nullable KGTChoiceGroup *)detectChoiceGroupInRecognitions:(NSArray<KGTRecognizedText *> *)items;
@end

NS_ASSUME_NONNULL_END
