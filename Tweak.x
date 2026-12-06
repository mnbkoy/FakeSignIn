#import <UIKit/UIKit.h>

@interface AAUIProfileSummaryCell : UITableViewCell
@end

@interface PSSpecifier : NSObject
@property (nonatomic, retain) NSString *identifier;
@property (nonatomic, retain) NSString *name;
@end

// 1. 讓系統設定與 Family 模組認為未登入（已驗證有效，能隱藏 Family 與頭像）
%hook ACAccountStore
- (id)aa_primaryAppleAccount {
    return nil;
}
- (id)aa_accountsEnabledForDataclass:(id)arg1 {
    return nil;
}
%end

%hook PSUIPrefsListController
- (id)_primaryAccount {
    return nil;
}
- (BOOL)_shouldShowFamilySpecifier {
    return NO;
}
%end

// 2. 僅過濾 Family 標識，絕不互相呼叫屬性避免閃退
%hook PSSpecifier
- (NSString *)identifier {
    NSString *orig = %orig;
    if ([orig isEqualToString:@"FAMILY"]) {
        return @"HIDDEN_FAMILY";
    }
    return orig;
}
%end

// 3. 安全地在細胞排版時替換標題與副標題文字（不觸發任何系統遞迴）
%hook AAUIProfileSummaryCell
- (void)layoutSubviews {
    %orig;
    for (UIView *subview in self.contentView.subviews) {
        if ([subview isKindOfClass:[UILabel class]]) {
            UILabel *label = (UILabel *)subview;
            NSString *txt = label.text;
            if ([txt isEqualToString:@"Man To Sin"] || [txt isEqualToString:@"Sign in to your iPad"]) {
                label.text = @"Sign in to your iPad";
                label.textColor = [UIColor systemBlueColor];
            } else if ([txt containsString:@"Apple ID"] || [txt containsString:@"iCloud"]) {
                label.text = @"Set up iCloud, the App Store, and more.";
            }
        }
    }
}
%end
