#import <Foundation/Foundation.h>
#import "KGTProviderAccount.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString * const KGTProviderAccountStoreErrorDomain;

@interface KGTProviderAccountStore : NSObject

- (NSArray<KGTProviderAccount *> *)allAccounts;
- (NSArray<KGTProviderAccount *> *)accountsForProvider:(NSString *)providerIdentifier;
- (nullable KGTProviderAccount *)accountWithIdentifier:(NSString *)accountIdentifier;
- (nullable KGTProviderAccount *)accountForCredentialIdentifier:(NSString *)credentialIdentifier;
- (BOOL)saveAccount:(KGTProviderAccount *)account error:(NSError * _Nullable * _Nullable)error;
- (BOOL)deleteAccountWithIdentifier:(NSString *)accountIdentifier error:(NSError * _Nullable * _Nullable)error;

@end

NS_ASSUME_NONNULL_END
