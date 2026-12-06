#import <UIKit/UIKit.h>

@interface PSSpecifier : NSObject
@property (nonatomic, retain) NSString *identifier;
@end

// 1. 讓系統隱藏 Family 欄位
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

// 2. 防止點擊頂部卡片時彈出 "Set up iCloud as Man To Sin?" 提示框
%hook UIViewController
- (void)presentViewController:(UIViewController *)viewControllerToPresent animated:(BOOL)flag completion:(void (^)(void))completion {
    if ([viewControllerToPresent isKindOfClass:[UIAlertController class]]) {
        UIAlertController *alert = (UIAlertController *)viewControllerToPresent;
        if ([alert.title containsString:@"Set up iCloud"] || [alert.message containsString:@"Man To Sin"]) {
            return;
        }
    }
    %orig;
}
%end

// 3. 鎖死原生未登入文字樣式
%hook UILabel

- (void)setText:(NSString *)text {
    if ([text isEqualToString:@"Man To Sin"] || [text isEqualToString:@"Sign in to your iPad"]) {
        %orig(@"Sign in to your iPad");
        self.font = [UIFont systemFontOfSize:17.0 weight:UIFontWeightRegular];
        self.textColor = [UIColor systemBlueColor];
        return;
    }
    if ([text containsString:@"Media & Purchases"] ||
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
    if ([str containsString:@"Media & Purchases"] ||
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

// 4. 從源頭攔截 setImage:，無論點擊、按住或返回，真實頭像都永遠無法被設上去
%hook UIImageView

- (void)setImage:(UIImage *)image {
    if (self.bounds.size.width >= 50 && self.bounds.size.width <= 70 &&
        self.bounds.size.height >= 50 && self.bounds.size.height <= 70) {
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:54 weight:UIImageSymbolWeightRegular];
        UIImage *avatar = [UIImage systemImageNamed:@"person.crop.circle.fill" withConfiguration:config];
        if (avatar) {
            %orig(avatar);
            self.tintColor = [UIColor systemGrayColor];
            self.backgroundColor = [UIColor clearColor];
            return;
        }
    }
    %orig;
}

- (void)layoutSubviews {
    %orig;
    if (self.bounds.size.width >= 50 && self.bounds.size.width <= 70 &&
        self.bounds.size.height >= 50 && self.bounds.size.height <= 70) {
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:54 weight:UIImageSymbolWeightRegular];
        UIImage *avatar = [UIImage systemImageNamed:@"person.crop.circle.fill" withConfiguration:config];
        if (avatar && self.image != avatar) {
            [self setImage:avatar];
        }
        self.tintColor = [UIColor systemGrayColor];
        self.backgroundColor = [UIColor clearColor];
        if (self.superview) {
            self.superview.backgroundColor = [UIColor clearColor];
        }
    }
}

%end
