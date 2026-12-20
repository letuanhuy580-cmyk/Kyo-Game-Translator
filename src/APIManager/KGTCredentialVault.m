#import "KGTCredentialVault.h"
#import <Security/Security.h>

static NSString * const KGTKeychainService = @"com.kyo.gametranslator.credentials";

@implementation KGTCredentialVault

- (NSDictionary *)baseQueryForIdentifier:(NSString *)identifier {
    return @{
        (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
        (__bridge id)kSecAttrService: KGTKeychainService,
        (__bridge id)kSecAttrAccount: identifier
    };
}

- (NSError *)errorForStatus:(OSStatus)status operation:(NSString *)operation {
    NSString *description = [NSString stringWithFormat:@"%@ failed (Keychain status %d).", operation, (int)status];
    return [NSError errorWithDomain:NSOSStatusErrorDomain
                               code:status
                           userInfo:@{NSLocalizedDescriptionKey: description}];
}

- (BOOL)storeCredential:(NSString *)credential
          forIdentifier:(NSString *)identifier
                  error:(NSError **)error {
    if (credential.length == 0 || identifier.length == 0) {
        if (error) {
            *error = [NSError errorWithDomain:KGTKeychainService
                                         code:errSecParam
                                     userInfo:@{NSLocalizedDescriptionKey: @"Credential and identifier must not be empty."}];
        }
        return NO;
    }

    NSData *data = [credential dataUsingEncoding:NSUTF8StringEncoding];
    NSDictionary *query = [self baseQueryForIdentifier:identifier];
    NSDictionary *attributes = @{(__bridge id)kSecValueData: data};

    OSStatus status = SecItemUpdate((__bridge CFDictionaryRef)query,
                                    (__bridge CFDictionaryRef)attributes);
    if (status == errSecItemNotFound) {
        NSMutableDictionary *addQuery = [query mutableCopy];
        addQuery[(__bridge id)kSecValueData] = data;
        addQuery[(__bridge id)kSecAttrAccessible] = (__bridge id)kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly;
        status = SecItemAdd((__bridge CFDictionaryRef)addQuery, NULL);
    }

    if (status != errSecSuccess) {
        if (error) {
            *error = [self errorForStatus:status operation:@"Saving credential"];
        }
        return NO;
    }
    return YES;
}

- (NSString *)credentialForIdentifier:(NSString *)identifier error:(NSError **)error {
    if (identifier.length == 0) {
        if (error) {
            *error = [NSError errorWithDomain:KGTKeychainService
                                         code:errSecParam
                                     userInfo:@{NSLocalizedDescriptionKey: @"Credential identifier must not be empty."}];
        }
        return nil;
    }

    NSMutableDictionary *query = [[self baseQueryForIdentifier:identifier] mutableCopy];
    query[(__bridge id)kSecReturnData] = @YES;
    query[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;

    CFTypeRef result = NULL;
    OSStatus status = SecItemCopyMatching((__bridge CFDictionaryRef)query, &result);
    if (status != errSecSuccess) {
        if (error) {
            *error = [self errorForStatus:status operation:@"Reading credential"];
        }
        return nil;
    }

    NSData *data = CFBridgingRelease(result);
    NSString *credential = [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding];
    if (!credential && error) {
        *error = [NSError errorWithDomain:KGTKeychainService
                                     code:errSecDecode
                                 userInfo:@{NSLocalizedDescriptionKey: @"Stored credential could not be decoded."}];
    }
    return credential;
}

- (BOOL)deleteCredentialForIdentifier:(NSString *)identifier error:(NSError **)error {
    if (identifier.length == 0) {
        if (error) {
            *error = [NSError errorWithDomain:KGTKeychainService
                                         code:errSecParam
                                     userInfo:@{NSLocalizedDescriptionKey: @"Credential identifier must not be empty."}];
        }
        return NO;
    }

    NSDictionary *query = [self baseQueryForIdentifier:identifier];
    OSStatus status = SecItemDelete((__bridge CFDictionaryRef)query);
    if (status == errSecSuccess || status == errSecItemNotFound) {
        return YES;
    }

    if (error) {
        *error = [self errorForStatus:status operation:@"Deleting credential"];
    }
    return NO;
}

@end
