#import <Foundation/Foundation.h>
#import "../Core/KGTTranslationProvider.h"
#import "../APIManager/KGTProviderAccount.h"
#import "../APIManager/KGTCredentialVault.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString * const KGTHTTPTranslationProviderErrorDomain;

@interface KGTHTTPTranslationProvider : NSObject <KGTTranslationProviding>

@property (nonatomic, copy, readonly) NSString *engineIdentifier;

- (instancetype)initWithAccount:(KGTProviderAccount *)account
                 credentialVault:(KGTCredentialVault *)credentialVault;

- (instancetype)initWithAccount:(KGTProviderAccount *)account
                 credentialVault:(KGTCredentialVault *)credentialVault
            sessionConfiguration:(NSURLSessionConfiguration *)sessionConfiguration NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;

- (void)cancelActiveRequest;

@end

NS_ASSUME_NONNULL_END
