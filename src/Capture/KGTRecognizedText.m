#import "KGTRecognizedText.h"

@implementation KGTRecognizedText

- (instancetype)initWithText:(NSString *)text
                  confidence:(CGFloat)confidence
        normalizedBoundingBox:(CGRect)boundingBox {
    NSParameterAssert(text.length > 0);
    self = [super init];
    if (self) {
        _text = [text copy];
        _confidence = MIN(1.0, MAX(0.0, confidence));
        _normalizedBoundingBox = CGRectStandardize(boundingBox);
    }
    return self;
}

@end
