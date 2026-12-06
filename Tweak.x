#import <UIKit/UIKit.h>

@interface PSSpecifier : NSObject
@property (nonatomic, retain) NSString *identifier;
@end

// 1. 隱藏 Family 與真實頭像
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

// 2. 鎖死「Sign in to your iPad」與副標題的原生字體、大小與顏色，防止系統改回大白字
%hook UILabel

- (void)setText:(NSString *)text {
    if ([text isEqualToString:@"Man To Sin"] || [text isEqualToString:@"Sign in to your iPad"]) {
        %orig(@"Sign in to your iPad");
        self.font = [UIFont systemFontOfSize:17.0 weight:UIFontWeightRegular];
        self.textColor = [UIColor systemBlueColor];
        return;
    }
    if ([text isEqualToString:@"Apple ID, iCloud, Media & Purchases"] ||
        [text isEqualToString:@"Apple Account, iCloud, and more"] ||
        [text isEqualToString:@"Set up iCloud, the App Store, and more."]) {
        %orig(@"Set up iCloud, the App Store, and more.");
        self.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightRegular];
        self.textColor = [UIColor secondaryLabelColor];
        return;
    }
    %orig;
}

- (void)setAttributedText:(NSAttributedString *)attributedText {
    NSString *str = attributedText.string;
    if ([str isEqualToString:@"Man To Sin"] || [str isEqualToString:@"Sign in to your iPad"]) {
        UIFont *nativeFont = [UIFont systemFontOfSize:17.0 weight:UIFontWeightRegular];
        NSMutableAttributedString *newAttr = [[NSMutableAttributedString alloc] initWithString:@"Sign in to your iPad" attributes:@{
            NSForegroundColorAttributeName: [UIColor systemBlueColor],
            NSFontAttributeName: nativeFont
        }];
        %orig(newAttr);
        self.font = nativeFont;
        self.textColor = [UIColor systemBlueColor];
        return;
    }
    if ([str isEqualToString:@"Apple ID, iCloud, Media & Purchases"] ||
        [str isEqualToString:@"Apple Account, iCloud, and more"] ||
        [str isEqualToString:@"Set up iCloud, the App Store, and more."]) {
        UIFont *subFont = [UIFont systemFontOfSize:12.0 weight:UIFontWeightRegular];
        NSMutableAttributedString *newAttr = [[NSMutableAttributedString alloc] initWithString:@"Set up iCloud, the App Store, and more." attributes:@{
            NSForegroundColorAttributeName: [UIColor secondaryLabelColor],
            NSFontAttributeName: subFont
        }];
        %orig(newAttr);
        self.font = subFont;
        self.textColor = [UIColor secondaryLabelColor];
        return;
    }
    %orig;
}

// 防止系統在排版後把顏色覆蓋回白色
- (void)setTextColor:(UIColor *)color {
    if ([self.text isEqualToString:@"Sign in to your iPad"]) {
        %orig([UIColor systemBlueColor]);
        return;
    }
    if ([self.text isEqualToString:@"Set up iCloud, the App Store, and more."]) {
        %orig([UIColor secondaryLabelColor]);
        return;
    }
    %orig;
}

// 防止系統把字體改回 22pt 大字
- (void)setFont:(UIFont *)font {
    if ([self.text isEqualToString:@"Sign in to your iPad"]) {
        %orig([UIFont systemFontOfSize:17.0 weight:UIFontWeightRegular]);
        return;
    }
    if ([self.text isEqualToString:@"Set up iCloud, the App Store, and more."]) {
        %orig([UIFont systemFontOfSize:12.0 weight:UIFontWeightRegular]);
        return;
    }
    %orig;
}

%end

// 3. 把頂部預設灰色人像換成原生系統藍色 person.crop.circle.fill 圖示
%hook UIImageView
- (void)layoutSubviews {
    %orig;
    // 頂部帳號頭像尺寸通常在 55x55 ~ 65x65 之間
    if (self.bounds.size.width >= 54 && self.bounds.size.width <= 66 &&
        self.bounds.size.height >= 54 && self.bounds.size.height <= 66) {
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:56 weight:UIImageSymbolWeightRegular];
        UIImage *avatar = [UIImage systemImageNamed:@"person.crop.circle.fill" withConfiguration:config];
        if (avatar) {
            self.image = avatar;
            self.tintColor = [UIColor systemBlueColor];
            self.backgroundColor = [UIColor clearColor];
        }
    }
}
%end
