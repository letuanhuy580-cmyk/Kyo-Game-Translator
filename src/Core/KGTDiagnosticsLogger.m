#import "KGTDiagnosticsLogger.h"

static NSString * const KGTDiagnosticsDirectoryName = @"KyoGameTranslator";
static NSString * const KGTDiagnosticsFileName = @"diagnostics.log";
static const NSUInteger KGTDiagnosticsMaximumBytes = 128 * 1024;

@implementation KGTDiagnosticsLogger

+ (instancetype)sharedLogger {
    static KGTDiagnosticsLogger *logger;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        logger = [[KGTDiagnosticsLogger alloc] init];
    });
    return logger;
}

- (NSURL *)logFileURLWithError:(NSError **)error {
    NSURL *cacheURL = [[NSFileManager defaultManager]
        URLForDirectory:NSCachesDirectory
        inDomain:NSUserDomainMask
        appropriateForURL:nil
        create:YES
        error:error];
    if (!cacheURL) return nil;

    NSURL *directoryURL = [cacheURL URLByAppendingPathComponent:KGTDiagnosticsDirectoryName isDirectory:YES];
    if (![[NSFileManager defaultManager] createDirectoryAtURL:directoryURL
                                  withIntermediateDirectories:YES
                                                   attributes:nil
                                                        error:error]) {
        return nil;
    }
    return [directoryURL URLByAppendingPathComponent:KGTDiagnosticsFileName isDirectory:NO];
}

- (NSString *)redactedMessage:(NSString *)message {
    NSString *safe = [message copy] ?: @"";
    safe = [safe stringByReplacingOccurrencesOfString:@"\r" withString:@" "];
    safe = [safe stringByReplacingOccurrencesOfString:@"\n" withString:@" "];

    NSArray<NSArray<NSString *> *> *patterns = @[
        @[@"(?i)(api[_-]?key|authorization|x-goog-api-key|deepl-auth-key)\\s*[:=]\\s*[^\\s,;]+", @"$1=[REDACTED]"],
        @[@"(?i)bearer\\s+[a-z0-9._~+/-]+=*", @"Bearer [REDACTED]"],
        @[@"\\bsk-[A-Za-z0-9_-]{12,}\\b", @"[REDACTED_KEY]"],
        @[@"\\bAIza[0-9A-Za-z_-]{20,}\\b", @"[REDACTED_KEY]"]
    ];
    for (NSArray<NSString *> *item in patterns) {
        NSRegularExpression *regex = [NSRegularExpression regularExpressionWithPattern:item[0]
                                                                                options:0
                                                                                  error:nil];
        safe = [regex stringByReplacingMatchesInString:safe
                                               options:0
                                                 range:NSMakeRange(0, safe.length)
                                          withTemplate:item[1]];
    }
    if (safe.length > 900) safe = [[safe substringToIndex:900] stringByAppendingString:@"…"];
    return safe;
}

- (void)recordEvent:(NSString *)event message:(NSString *)message {
    @synchronized (self) {
        NSError *error = nil;
        NSURL *url = [self logFileURLWithError:&error];
        if (!url) return;

        NSString *safeEvent = [self redactedMessage:event ?: @"event"];
        NSString *safeMessage = [self redactedMessage:message ?: @""];
        NSISO8601DateFormatter *formatter = [[NSISO8601DateFormatter alloc] init];
        NSString *timestamp = [formatter stringFromDate:[NSDate date]];
        NSString *line = [NSString stringWithFormat:@"%@ [%@] %@\n", timestamp, safeEvent, safeMessage];
        NSData *lineData = [line dataUsingEncoding:NSUTF8StringEncoding];
        NSData *existingData = [NSData dataWithContentsOfURL:url];
        NSMutableData *combined = existingData ? [existingData mutableCopy] : [NSMutableData data];
        if (lineData) [combined appendData:lineData];

        if (combined.length > KGTDiagnosticsMaximumBytes) {
            NSUInteger keepBytes = KGTDiagnosticsMaximumBytes * 3 / 4;
            NSData *tail = [combined subdataWithRange:NSMakeRange(combined.length - keepBytes, keepBytes)];
            combined = [tail mutableCopy];
        }
        [combined writeToURL:url options:NSDataWritingAtomic error:nil];
    }
}

- (NSURL *)exportLogFileWithError:(NSError **)error {
    @synchronized (self) {
        NSURL *url = [self logFileURLWithError:error];
        if (!url) return nil;
        if (![[NSFileManager defaultManager] fileExistsAtPath:url.path]) {
            NSString *header = @"Kyo Game Translator diagnostic log\nAPI keys, request bodies and full OCR text are intentionally excluded.\n\n";
            [header writeToURL:url atomically:YES encoding:NSUTF8StringEncoding error:error];
            if (error && *error) return nil;
        }
        return url;
    }
}

@end
