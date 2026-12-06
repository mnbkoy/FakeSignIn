#import <UIKit/UIKit.h>

// 1. 核心欺騙：讓「設定」App 查詢本機主 Apple ID 時收到 nil（未登入狀態）
// 系統收到 nil 後，會自動把頂部變成藍色的 "Sign in to your iPad" 按鈕並隱藏 Family
%hook ACAccountStore
- (id)aa_primaryAppleAccount {
    return nil;
}
- (id)aa_accountsEnabledForDataclass:(id)arg1 {
    return nil;
}
%end

// 2. 雙重保險：覆蓋舊版與新版設定列表控制器的方法
%hook PSUIPrefsListController
- (id)_primaryAccount {
    return nil;
}
- (BOOL)_shouldShowFamilySpecifier {
    return NO;
}
%end

// 3. 強制過濾掉任何殘留的 Family 列表項
%hook PSSpecifier
- (NSString *)identifier {
    NSString *orig = %orig;
    if ([orig isEqualToString:@"FAMILY"]) {
        return @"HIDDEN_FAMILY";
    }
    return orig;
}
%end
