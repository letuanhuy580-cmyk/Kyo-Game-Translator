#import "KGTConnectionProfile.h"

@implementation KGTConnectionProfile

- (instancetype)initWithProfileIdentifier:(NSString *)profileIdentifier
                         providerIdentifier:(NSString *)providerIdentifier
                      credentialIdentifier:(NSString *)credentialIdentifier
                            modelIdentifier:(NSString *)modelIdentifier
                                       role:(KGTConnectionProfileRole)role
                                    enabled:(BOOL)enabled {
    if (profileIdentifier.length == 0 ||
        providerIdentifier.length == 0 ||
        credentialIdentifier.length == 0 ||
        modelIdentifier.length == 0) {
        return nil;
    }

    self = [super init];
    if (self) {
        _profileIdentifier = [profileIdentifier copy];
        _providerIdentifier = [providerIdentifier copy];
        _credentialIdentifier = [credentialIdentifier copy];
        _modelIdentifier = [modelIdentifier copy];
        _role = role;
        _enabled = enabled;
    }
    return self;
}

- (id)copyWithZone:(NSZone *)zone {
    return [[KGTConnectionProfile allocWithZone:zone]
        initWithProfileIdentifier:self.profileIdentifier
        providerIdentifier:self.providerIdentifier
        credentialIdentifier:self.credentialIdentifier
        modelIdentifier:self.modelIdentifier
        role:self.role
        enabled:self.enabled];
}

@end
