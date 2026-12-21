#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface KGTDiagnosticsLogger : NSObject

+ (instancetype)sharedLogger;
- (void)recordEvent:(NSString *)event message:(NSString *)message;
- (nullable NSURL *)exportLogFileWithError:(NSError **)error;

@end

NS_ASSUME_NONNULL_END
