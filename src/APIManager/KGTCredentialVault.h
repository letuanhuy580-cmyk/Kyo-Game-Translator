#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface KGTCredentialVault : NSObject

- (BOOL)storeCredential:(NSString *)credential
          forIdentifier:(NSString *)identifier
                  error:(NSError * _Nullable * _Nullable)error;

- (nullable NSString *)credentialForIdentifier:(NSString *)identifier
                                         error:(NSError * _Nullable * _Nullable)error;

- (BOOL)deleteCredentialForIdentifier:(NSString *)identifier
                                 error:(NSError * _Nullable * _Nullable)error;

@end

NS_ASSUME_NONNULL_END
