#import <UIKit/UIKit.h>

extern void KGTStartLiveGameTranslator(void);

// Entry point only boots the read-only visual translator. It does not hook
// gameplay methods, inspect process memory, alter game data, or bypass protections.
__attribute__((constructor))
static void KGTInitialize(void) {
    @autoreleasepool {
        KGTStartLiveGameTranslator();
    }
}
