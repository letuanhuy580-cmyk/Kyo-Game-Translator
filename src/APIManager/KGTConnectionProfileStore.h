#import <Foundation/Foundation.h>
#import "KGTConnectionProfile.h"

NS_ASSUME_NONNULL_BEGIN

FOUNDATION_EXPORT NSString * const KGTConnectionProfileStoreErrorDomain;

@interface KGTConnectionProfileStore : NSObject

- (NSArray<KGTConnectionProfile *> *)allProfiles;
- (NSArray<KGTConnectionProfile *> *)profilesForRole:(KGTConnectionProfileRole)role;
- (nullable KGTConnectionProfile *)activeProfileForRole:(KGTConnectionProfileRole)role;
- (BOOL)setActiveProfileIdentifier:(NSString *)profileIdentifier
                            forRole:(KGTConnectionProfileRole)role
                              error:(NSError * _Nullable * _Nullable)error;
- (nullable KGTConnectionProfile *)profileWithIdentifier:(NSString *)profileIdentifier;
- (BOOL)saveProfile:(KGTConnectionProfile *)profile error:(NSError * _Nullable * _Nullable)error;
- (BOOL)deleteProfileWithIdentifier:(NSString *)profileIdentifier error:(NSError * _Nullable * _Nullable)error;

@end

NS_ASSUME_NONNULL_END
