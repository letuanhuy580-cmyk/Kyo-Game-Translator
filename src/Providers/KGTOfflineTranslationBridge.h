#ifndef KGTOfflineTranslationBridge_h
#define KGTOfflineTranslationBridge_h

#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

typedef void (*KGTOfflineTranslationCompletion)(
    uintptr_t context,
    const char * _Nullable translatedText,
    const char * _Nullable errorMessage
);

void KGTOfflineTranslate(
    const char * _Nonnull text,
    const char * _Nonnull targetLanguage,
    uintptr_t context,
    KGTOfflineTranslationCompletion _Nonnull completion
) __attribute__((weak_import));

#ifdef __cplusplus
}
#endif

#endif
