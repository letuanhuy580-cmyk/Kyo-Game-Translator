#import "KGTProviderAccount.h"

@implementation KGTProviderAccount

- (instancetype)initWithAccountIdentifier:(NSString *)accountIdentifier
                         providerIdentifier:(NSString *)providerIdentifier
                                displayName:(NSString *)displayName
                         credentialIdentifier:(NSString *)credentialIdentifier
                              modelIdentifier:(NSString *)modelIdentifier
                            endpointURLString:(NSString *)endpointURLString
                                     enabled:(BOOL)enabled {
    if (accountIdentifier.length == 0 ||
        providerIdentifier.length == 0 ||
        displayName.length == 0 ||
        credentialIdentifier.length == 0 ||
        modelIdentifier.length == 0) {
        return nil;
    }

    if (endpointURLString.length > 0) {
        NSURLComponents *components = [NSURLComponents componentsWithString:endpointURLString];
        if (![components.scheme.lowercaseString isEqualToString:@"https"] ||
            components.host.length == 0 ||
            components.user.length > 0 ||
            components.password.length > 0 ||
            components.query.length > 0 ||
            components.fragment.length > 0) {
            return nil;
        }
    }

    self = [super init];
    if (self) {
        _accountIdentifier = [accountIdentifier copy];
        _providerIdentifier = [providerIdentifier copy];
        _displayName = [displayName copy];
        _credentialIdentifier = [credentialIdentifier copy];
        _modelIdentifier = [modelIdentifier copy];
        _endpointURLString = [endpointURLString copy];
        _enabled = enabled;
    }
    return self;
}

- (NSDictionary<NSString *,id> *)propertyListRepresentation {
    NSMutableDictionary *dictionary = [@{
        @"accountIdentifier": self.accountIdentifier,
        @"providerIdentifier": self.providerIdentifier,
        @"displayName": self.displayName,
        @"credentialIdentifier": self.credentialIdentifier,
        @"modelIdentifier": self.modelIdentifier,
        @"enabled": @(self.enabled)
    } mutableCopy];

    if (self.endpointURLString.length > 0) {
        dictionary[@"endpointURLString"] = self.endpointURLString;
    }
    return dictionary;
}

- (instancetype)initWithPropertyListRepresentation:(NSDictionary<NSString *,id> *)representation {
    return [self initWithAccountIdentifier:representation[@"accountIdentifier"]
                        providerIdentifier:representation[@"providerIdentifier"]
                               displayName:representation[@"displayName"]
                        credentialIdentifier:representation[@"credentialIdentifier"]
                             modelIdentifier:representation[@"modelIdentifier"]
                           endpointURLString:representation[@"endpointURLString"]
                                    enabled:[representation[@"enabled"] boolValue]];
}

- (id)copyWithZone:(NSZone *)zone {
    return [[KGTProviderAccount allocWithZone:zone]
        initWithAccountIdentifier:self.accountIdentifier
        providerIdentifier:self.providerIdentifier
        displayName:self.displayName
        credentialIdentifier:self.credentialIdentifier
        modelIdentifier:self.modelIdentifier
        endpointURLString:self.endpointURLString
        enabled:self.enabled];
}

@end
