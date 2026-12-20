#import "KGTProviderAccountStore.h"

NSString * const KGTProviderAccountStoreErrorDomain = @"com.kyo.gametranslator.accountstore";
static NSString * const KGTProviderAccountsDefaultsKey = @"KGTProviderAccountsV1";

@implementation KGTProviderAccountStore

- (NSArray<KGTProviderAccount *> *)allAccounts {
    NSArray *stored = [[NSUserDefaults standardUserDefaults] arrayForKey:KGTProviderAccountsDefaultsKey];
    NSMutableArray *accounts = [NSMutableArray array];

    for (id item in stored) {
        if (![item isKindOfClass:NSDictionary.class]) {
            continue;
        }
        KGTProviderAccount *account = [[KGTProviderAccount alloc] initWithPropertyListRepresentation:item];
        if (account) {
            [accounts addObject:account];
        }
    }
    return [accounts copy];
}

- (NSArray<KGTProviderAccount *> *)accountsForProvider:(NSString *)providerIdentifier {
    NSPredicate *predicate = [NSPredicate predicateWithBlock:^BOOL(KGTProviderAccount *account, NSDictionary *bindings) {
        (void)bindings;
        return [account.providerIdentifier isEqualToString:providerIdentifier];
    }];
    return [[self allAccounts] filteredArrayUsingPredicate:predicate];
}

- (KGTProviderAccount *)accountWithIdentifier:(NSString *)accountIdentifier {
    for (KGTProviderAccount *account in [self allAccounts]) {
        if ([account.accountIdentifier isEqualToString:accountIdentifier]) {
            return account;
        }
    }
    return nil;
}

- (KGTProviderAccount *)accountForCredentialIdentifier:(NSString *)credentialIdentifier {
    for (KGTProviderAccount *account in [self allAccounts]) {
        if ([account.credentialIdentifier isEqualToString:credentialIdentifier]) {
            return account;
        }
    }
    return nil;
}

- (BOOL)persistAccounts:(NSArray<KGTProviderAccount *> *)accounts error:(NSError **)error {
    NSMutableArray *representations = [NSMutableArray arrayWithCapacity:accounts.count];
    for (KGTProviderAccount *account in accounts) {
        [representations addObject:[account propertyListRepresentation]];
    }

    NSUserDefaults *defaults = NSUserDefaults.standardUserDefaults;
    [defaults setObject:representations forKey:KGTProviderAccountsDefaultsKey];
    if (![defaults synchronize] && error) {
        *error = [NSError errorWithDomain:KGTProviderAccountStoreErrorDomain
                                     code:1
                                 userInfo:@{NSLocalizedDescriptionKey: @"Unable to persist provider account settings."}];
        return NO;
    }
    return YES;
}

- (BOOL)saveAccount:(KGTProviderAccount *)account error:(NSError **)error {
    if (!account) {
        if (error) {
            *error = [NSError errorWithDomain:KGTProviderAccountStoreErrorDomain
                                         code:2
                                     userInfo:@{NSLocalizedDescriptionKey: @"Provider account is required."}];
        }
        return NO;
    }

    NSMutableArray *accounts = [[self allAccounts] mutableCopy];
    NSUInteger existingIndex = [accounts indexOfObjectPassingTest:^BOOL(KGTProviderAccount *item, NSUInteger index, BOOL *stop) {
        (void)index;
        BOOL matches = [item.accountIdentifier isEqualToString:account.accountIdentifier];
        if (matches) {
            *stop = YES;
        }
        return matches;
    }];

    if (existingIndex == (NSUInteger)NSNotFound) {
        [accounts addObject:account];
    } else {
        accounts[existingIndex] = account;
    }
    return [self persistAccounts:accounts error:error];
}

- (BOOL)deleteAccountWithIdentifier:(NSString *)accountIdentifier error:(NSError **)error {
    NSMutableArray *accounts = [[self allAccounts] mutableCopy];
    NSIndexSet *indexes = [accounts indexesOfObjectsPassingTest:^BOOL(KGTProviderAccount *item, NSUInteger idx, BOOL *stop) {
        (void)idx;
        (void)stop;
        return [item.accountIdentifier isEqualToString:accountIdentifier];
    }];
    [accounts removeObjectsAtIndexes:indexes];
    return [self persistAccounts:accounts error:error];
}

@end
