#import <Foundation/Foundation.h>

// Deliberately inert until the exact Blue Archive bundle identifier and
// per-version compatibility have been verified on a test device.
static NSString * const KGTUnconfiguredBundleIdentifier = @"com.example.bluearchive";

__attribute__((constructor))
static void KGTInitialize(void) {
    @autoreleasepool {
        NSString *bundleIdentifier = [NSBundle mainBundle].bundleIdentifier;
        if (![bundleIdentifier isEqualToString:KGTUnconfiguredBundleIdentifier]) {
            return;
        }

        // No hooks, process inspection, memory access, or game modifications
        // are performed by this scaffold.
    }
}
