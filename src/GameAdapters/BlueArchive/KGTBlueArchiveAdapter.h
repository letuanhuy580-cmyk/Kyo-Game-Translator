#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface KGTBlueArchiveAdapter : NSObject

- (instancetype)initWithExpectedBundleIdentifier:(NSString *)bundleIdentifier;

- (BOOL)isCurrentApplicationTarget;
- (BOOL)isDialogueReplacementAllowedForGameVersion:(NSString *)gameVersion;

@property (nonatomic, copy, readonly) NSString *expectedBundleIdentifier;

@end

NS_ASSUME_NONNULL_END
