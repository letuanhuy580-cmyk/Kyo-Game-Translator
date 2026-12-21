#include <stdint.h>

typedef void (*KGTOfflineTranslationTestCompletion)(
    uintptr_t context,
    const char *translatedText,
    const char *errorMessage
);

/*
 * Native unit tests run on macOS and do not load the iOS-only SwiftUI
 * Translation framework. This stub only satisfies the linker; the tests do
 * not exercise offline translation. Production tweak builds compile the real
 * Swift bridge and never include this file.
 */
void KGTOfflineTranslate(
    const char *text,
    const char *targetLanguage,
    uintptr_t context,
    KGTOfflineTranslationTestCompletion completion
) {
    (void)text;
    (void)targetLanguage;
    if (completion) {
        completion(context, 0, "Offline translation bridge is not available in macOS native tests.");
    }
}
