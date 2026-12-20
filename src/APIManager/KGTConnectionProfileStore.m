#import "KGTConnectionProfileStore.h"

NSString * const KGTConnectionProfileStoreErrorDomain = @"com.kyo.gametranslator.profilestore";
static NSString * const KGTProfilesDefaultsKey = @"KGTConnectionProfilesV1";
static NSString * const KGTQuickActiveProfileDefaultsKey = @"KGTActiveQuickProfileV1";
static NSString * const KGTAIActiveProfileDefaultsKey = @"KGTActiveAIProfileV1";

@implementation KGTConnectionProfileStore

- (NSArray<KGTConnectionProfile *> *)allProfiles {
    NSArray *stored = [NSUserDefaults.standardUserDefaults arrayForKey:KGTProfilesDefaultsKey];
    NSMutableArray *profiles = [NSMutableArray array];

    for (id item in stored) {
        if (![item isKindOfClass:NSDictionary.class]) {
            continue;
        }
        KGTConnectionProfile *profile = [[KGTConnectionProfile alloc]
            initWithProfileIdentifier:item[@"profileIdentifier"]
            providerIdentifier:item[@"providerIdentifier"]
            credentialIdentifier:item[@"credentialIdentifier"]
            modelIdentifier:item[@"modelIdentifier"]
            role:[item[@"role"] integerValue]
            enabled:[item[@"enabled"] boolValue]];
        if (profile) {
            [profiles addObject:profile];
        }
    }
    return [profiles copy];
}

- (NSArray<KGTConnectionProfile *> *)profilesForRole:(KGTConnectionProfileRole)role {
    NSPredicate *predicate = [NSPredicate predicateWithBlock:^BOOL(KGTConnectionProfile *profile, NSDictionary *bindings) {
        (void)bindings;
        return profile.role == role && profile.isEnabled;
    }];
    return [[self allProfiles] filteredArrayUsingPredicate:predicate];
}

- (NSString *)activeDefaultsKeyForRole:(KGTConnectionProfileRole)role {
    return role == KGTConnectionProfileRoleQuick
        ? KGTQuickActiveProfileDefaultsKey
        : KGTAIActiveProfileDefaultsKey;
}

- (KGTConnectionProfile *)activeProfileForRole:(KGTConnectionProfileRole)role {
    NSString *identifier = [NSUserDefaults.standardUserDefaults stringForKey:[self activeDefaultsKeyForRole:role]];
    if (identifier.length == 0) {
        return nil;
    }
    KGTConnectionProfile *profile = [self profileWithIdentifier:identifier];
    if (!profile || !profile.isEnabled || profile.role != role) {
        return nil;
    }
    return profile;
}

- (BOOL)setActiveProfileIdentifier:(NSString *)profileIdentifier
                            forRole:(KGTConnectionProfileRole)role
                              error:(NSError **)error {
    KGTConnectionProfile *profile = [self profileWithIdentifier:profileIdentifier];
    if (!profile || !profile.isEnabled || profile.role != role) {
        if (error) {
            *error = [NSError errorWithDomain:KGTConnectionProfileStoreErrorDomain
                                         code:3
                                     userInfo:@{NSLocalizedDescriptionKey: @"The selected profile is missing, disabled, or assigned to a different role."}];
        }
        return NO;
    }
    [NSUserDefaults.standardUserDefaults setObject:profileIdentifier
                                            forKey:[self activeDefaultsKeyForRole:role]];
    return [NSUserDefaults.standardUserDefaults synchronize];
}

- (KGTConnectionProfile *)profileWithIdentifier:(NSString *)profileIdentifier {
    for (KGTConnectionProfile *profile in [self allProfiles]) {
        if ([profile.profileIdentifier isEqualToString:profileIdentifier]) {
            return profile;
        }
    }
    return nil;
}

- (BOOL)persistProfiles:(NSArray<KGTConnectionProfile *> *)profiles error:(NSError **)error {
    NSMutableArray *items = [NSMutableArray arrayWithCapacity:profiles.count];
    for (KGTConnectionProfile *profile in profiles) {
        [items addObject:@{
            @"profileIdentifier": profile.profileIdentifier,
            @"providerIdentifier": profile.providerIdentifier,
            @"credentialIdentifier": profile.credentialIdentifier,
            @"modelIdentifier": profile.modelIdentifier,
            @"role": @(profile.role),
            @"enabled": @(profile.isEnabled)
        }];
    }

    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setObject:items forKey:KGTProfilesDefaultsKey];
    if (![defaults synchronize] && error) {
        *error = [NSError errorWithDomain:KGTConnectionProfileStoreErrorDomain
                                     code:1
                                 userInfo:@{NSLocalizedDescriptionKey: @"Unable to persist connection profiles."}];
        return NO;
    }
    return YES;
}

- (BOOL)saveProfile:(KGTConnectionProfile *)profile error:(NSError **)error {
    if (!profile) {
        if (error) {
            *error = [NSError errorWithDomain:KGTConnectionProfileStoreErrorDomain
                                         code:2
                                     userInfo:@{NSLocalizedDescriptionKey: @"Connection profile is required."}];
        }
        return NO;
    }

    NSMutableArray *profiles = [[self allProfiles] mutableCopy];
    NSUInteger index = [profiles indexOfObjectPassingTest:^BOOL(KGTConnectionProfile *item, NSUInteger idx, BOOL *stop) {
        (void)idx;
        BOOL matches = [item.profileIdentifier isEqualToString:profile.profileIdentifier];
        if (matches) {
            *stop = YES;
        }
        return matches;
    }];
    if (index == (NSUInteger)NSNotFound) {
        [profiles addObject:profile];
    } else {
        profiles[index] = profile;
    }
    if ([self activeProfileForRole:profile.role] == nil) {
        [NSUserDefaults.standardUserDefaults setObject:profile.profileIdentifier
                                                forKey:[self activeDefaultsKeyForRole:profile.role]];
    }
    return [self persistProfiles:profiles error:error];
}

- (BOOL)deleteProfileWithIdentifier:(NSString *)profileIdentifier error:(NSError **)error {
    NSMutableArray *profiles = [[self allProfiles] mutableCopy];
    NSIndexSet *indexes = [profiles indexesOfObjectsPassingTest:^BOOL(KGTConnectionProfile *item, NSUInteger idx, BOOL *stop) {
        (void)idx;
        (void)stop;
        return [item.profileIdentifier isEqualToString:profileIdentifier];
    }];
    [profiles removeObjectsAtIndexes:indexes];
    NSString *quickActive = [NSUserDefaults.standardUserDefaults stringForKey:KGTQuickActiveProfileDefaultsKey];
    NSString *aiActive = [NSUserDefaults.standardUserDefaults stringForKey:KGTAIActiveProfileDefaultsKey];
    if ([quickActive isEqualToString:profileIdentifier]) {
        [NSUserDefaults.standardUserDefaults removeObjectForKey:KGTQuickActiveProfileDefaultsKey];
    }
    if ([aiActive isEqualToString:profileIdentifier]) {
        [NSUserDefaults.standardUserDefaults removeObjectForKey:KGTAIActiveProfileDefaultsKey];
    }
    return [self persistProfiles:profiles error:error];
}

@end
