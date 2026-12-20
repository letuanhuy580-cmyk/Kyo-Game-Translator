#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>

NS_ASSUME_NONNULL_BEGIN

@interface KGTRecognizedText : NSObject

@property (nonatomic, copy, readonly) NSString *text;
@property (nonatomic, readonly) CGFloat confidence;
@property (nonatomic, readonly) CGRect normalizedBoundingBox;

- (instancetype)initWithText:(NSString *)text
                  confidence:(CGFloat)confidence
        normalizedBoundingBox:(CGRect)boundingBox NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END
