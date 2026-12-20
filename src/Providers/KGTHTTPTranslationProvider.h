#import <Foundation/Foundation.h>
#import "../Core/KGTTranslationProvider.h"
#import "../APIManager/KGTProviderAccount.h"
#import "../APIManager/KGTCredentialVault.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString * const KGTHTTPTranslationProviderErrorDomain;

@interface KGTHTTPTranslationProvider : NSObject <KGTTranslationProviding>

- (instancetype)initWithAccount:(KGTProviderAccount *)account
                 credentialVault:(KGTCredentialVault *)credentialVault NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END
