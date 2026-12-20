#import <Foundation/Foundation.h>

/// Shared contract between the containing app and the ReplayKit upload extension.
/// The App Group must be enabled in the signing profile used for both targets.
#define KGTBroadcastAppGroupIdentifier @"group.com.kyo.gametranslator"
#define KGTBroadcastDarwinNotificationName CFSTR("com.kyo.gametranslator.broadcast.ocr-updated")
#define KGTBroadcastLatestOCRFileName @"latest-ocr.json"
#define KGTBroadcastScanRegionDefaultsKey @"KGTBroadcastScanRegion"

static inline NSURL * _Nullable KGTBroadcastSharedContainerURL(void) {
    return [[NSFileManager defaultManager]
        containerURLForSecurityApplicationGroupIdentifier:KGTBroadcastAppGroupIdentifier];
}
