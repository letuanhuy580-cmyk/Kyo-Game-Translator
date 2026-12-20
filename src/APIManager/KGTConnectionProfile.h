#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

typedef NS_ENUM(NSInteger, KGTConnectionProfileRole) {
    KGTConnectionProfileRoleQuick = 0,
    KGTConnectionProfileRoleAIContext = 1
};

@interface KGTConnectionProfile : NSObject <NSCopying>

@property (nonatomic, copy, readonly) NSString *profileIdentifier;
@property (nonatomic, copy, readonly) NSString *providerIdentifier;
@property (nonatomic, copy, readonly) NSString *credentialIdentifier;
@property (nonatomic, copy, readonly) NSString *modelIdentifier;
@property (nonatomic, readonly) KGTConnectionProfileRole role;
@property (nonatomic, readonly, getter=isEnabled) BOOL enabled;

- (nullable instancetype)initWithProfileIdentifier:(NSString *)profileIdentifier
                                 providerIdentifier:(NSString *)providerIdentifier
                              credentialIdentifier:(NSString *)credentialIdentifier
                                    modelIdentifier:(NSString *)modelIdentifier
                                               role:(KGTConnectionProfileRole)role
                                            enabled:(BOOL)enabled NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;

@end

NS_ASSUME_NONNULL_END
