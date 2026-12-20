#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface KGTProviderAccount : NSObject <NSCopying>

@property (nonatomic, copy, readonly) NSString *accountIdentifier;
@property (nonatomic, copy, readonly) NSString *providerIdentifier;
@property (nonatomic, copy, readonly) NSString *displayName;
@property (nonatomic, copy, readonly) NSString *credentialIdentifier;
@property (nonatomic, copy, readonly) NSString *modelIdentifier;
@property (nonatomic, copy, readonly, nullable) NSString *endpointURLString;
@property (nonatomic, readonly, getter=isEnabled) BOOL enabled;

- (nullable instancetype)initWithAccountIdentifier:(NSString *)accountIdentifier
                                providerIdentifier:(NSString *)providerIdentifier
                                       displayName:(NSString *)displayName
                                credentialIdentifier:(NSString *)credentialIdentifier
                                     modelIdentifier:(NSString *)modelIdentifier
                                   endpointURLString:(nullable NSString *)endpointURLString
                                            enabled:(BOOL)enabled NS_DESIGNATED_INITIALIZER;

- (instancetype)init NS_UNAVAILABLE;
- (NSDictionary<NSString *, id> *)propertyListRepresentation;
- (nullable instancetype)initWithPropertyListRepresentation:(NSDictionary<NSString *, id> *)representation;

@end

NS_ASSUME_NONNULL_END
