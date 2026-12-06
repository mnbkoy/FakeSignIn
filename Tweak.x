#import <UIKit/UIKit.h>

@interface PSSpecifier : NSObject
@property (nonatomic, retain) NSString *identifier;
@end

// 1. 隱藏 Family 與真實頭像（已驗證有效）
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

%hook PSSpecifier
- (NSString *)identifier {
    NSString *orig = %orig;
    if ([orig isEqualToString:@"FAMILY"]) {
        return @"HIDDEN_FAMILY";
    }
    return orig;
}
%end

// 2. 直接在最底層 UILabel 渲染文字時攔截（無視任何多層嵌套容器）
%hook UILabel
- (void)setText:(NSString *)text {
    if ([text isEqualToString:@"Man To Sin"]) {
        %orig(@"Sign in to your iPad");
        self.textColor = [UIColor systemBlueColor];
        return;
    }
    if ([text isEqualToString:@"Apple ID, iCloud, Media & Purchases"] ||
        [text isEqualToString:@"Apple Account, iCloud, and more"]) {
        %orig(@"Set up iCloud, the App Store, and more.");
        return;
    }
    %orig;
}

- (void)setAttributedText:(NSAttributedString *)attributedText {
    NSString *str = attributedText.string;
    if ([str isEqualToString:@"Man To Sin"]) {
        NSMutableAttributedString *newAttr = [[NSMutableAttributedString alloc] initWithString:@"Sign in to your iPad" attributes:@{
            NSForegroundColorAttributeName: [UIColor systemBlueColor],
            NSFontAttributeName: self.font ?: [UIFont systemFontOfSize:17]
        }];
        %orig(newAttr);
        return;
    }
    if ([str isEqualToString:@"Apple ID, iCloud, Media & Purchases"] ||
        [str isEqualToString:@"Apple Account, iCloud, and more"]) {
        NSMutableAttributedString *newAttr = [[NSMutableAttributedString alloc] initWithString:@"Set up iCloud, the App Store, and more." attributes:@{
            NSForegroundColorAttributeName: [UIColor secondaryLabelColor],
            NSFontAttributeName: self.font ?: [UIFont systemFontOfSize:12]
        }];
        %orig(newAttr);
        return;
    }
    %orig;
}
%end
