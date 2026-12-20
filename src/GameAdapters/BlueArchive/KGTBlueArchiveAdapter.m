#import "KGTBlueArchiveAdapter.h"

@implementation KGTBlueArchiveAdapter

- (instancetype)initWithExpectedBundleIdentifier:(NSString *)bundleIdentifier {
    NSParameterAssert(bundleIdentifier.length > 0);
    self = [super init];
    if (self) {
        _expectedBundleIdentifier = [bundleIdentifier copy];
    }
    return self;
}

- (BOOL)isCurrentApplicationTarget {
    NSString *currentBundleIdentifier = [NSBundle mainBundle].bundleIdentifier;
    return currentBundleIdentifier.length > 0 &&
           [currentBundleIdentifier isEqualToString:self.expectedBundleIdentifier];
}

- (BOOL)isDialogueReplacementAllowedForGameVersion:(NSString *)gameVersion {
    // No verified Blue Archive compatibility records exist in this scaffold.
    // Keep replacement disabled until a real per-version test is recorded.
    (void)gameVersion;
    return NO;
}

@end
