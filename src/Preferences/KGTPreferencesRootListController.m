#import "KGTPreferencesRootListController.h"
#import "../UI/KGTAPIManagerViewController.h"
#import "../UI/KGTTranslateViewController.h"

@implementation KGTPreferencesRootListController

- (NSArray *)specifiers {
    if (!_specifiers) {
        _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    }
    return _specifiers;
}

- (void)openTranslationStudio {
    KGTTranslateViewController *studio = [[KGTTranslateViewController alloc] init];
    [self.navigationController pushViewController:studio animated:YES];
}

- (void)openAPIManager {
    KGTAPIManagerViewController *manager = [[KGTAPIManagerViewController alloc] initWithStyle:UITableViewStyleInsetGrouped];
    [self.navigationController pushViewController:manager animated:YES];
}

@end
