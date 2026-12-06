#import <UIKit/UIKit.h>

// 1. 讓系統設定主流程與 Family 模組認為未登入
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

// 2. 過濾 Family 並把頂部卡片的快取名稱與副標題替換成原生未登入文字
%hook PSSpecifier
- (NSString *)identifier {
    NSString *orig = %orig;
    if ([orig isEqualToString:@"FAMILY"]) {
        return @"HIDDEN_FAMILY";
    }
    return orig;
}

- (NSString *)name {
    NSString *orig = %orig;
    // 把頂部帳號名稱替換為未登入提示（同時兼容 APPLE_ACCOUNT 與你的原顯示名稱）
    if ([self.identifier isEqualToString:@"APPLE_ACCOUNT"] || [orig isEqualToString:@"Man To Sin"]) {
        return @"Sign in to your iPad";
    }
    return orig;
}

- (id)propertyForKey:(NSString *)key {
    if ([self.identifier isEqualToString:@"APPLE_ACCOUNT"] || [self.name isEqualToString:@"Sign in to your iPad"]) {
        if ([key isEqualToString:@"cellSubtitleText"] || [key isEqualToString:@"detailText"]) {
            return @"Set up iCloud, the App Store, and more.";
        }
    }
    return %orig;
}
%end

// 3. 把頂部卡片的文字顏色與副標題直接套用未登入樣式
%hook AAUIProfileSummaryCell
- (void)layoutSubviews {
    %orig;
    for (UIView *subview in self.contentView.subviews) {
        if ([subview isKindOfClass:[UILabel class]]) {
            UILabel *label = (UILabel *)subview;
            if ([label.text isEqualToString:@"Man To Sin"] || [label.text isEqualToString:@"Sign in to your iPad"]) {
                label.text = @"Sign in to your iPad";
                label.textColor = [UIColor systemBlueColor];
            } else if ([label.text containsString:@"Apple ID"] || [label.text containsString:@"iCloud"]) {
                label.text = @"Set up iCloud, the App Store, and more.";
            }
        }
    }
}
%end
