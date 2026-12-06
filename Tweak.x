#import <UIKit/UIKit.h>

%hook PSUIPrefsListController
- (id)_primaryAccount {
    return nil;
}
- (BOOL)_shouldShowFamilySpecifier {
    return NO;
}
%end
