#import <UIKit/UIKit.h>

@interface PSSpecifier : NSObject
@property (nonatomic, retain) NSString *identifier;
@property (nonatomic, retain) NSString *name;
- (id)propertyForKey:(NSString *)key;
@end

// 輔助函式：判斷某個 View 是否位於頂部的 Apple ID 卡片 (AAUIProfileSummaryCell) 內部
static BOOL IsInsideProfileSummaryCell(UIView *view) {
    UIView *curr = view;
    while (curr) {
        NSString *clsName = NSStringFromClass([curr class]);
        if ([clsName containsString:@"ProfileSummaryCell"] || [clsName containsString:@"AAUIProfile"]) {
            return YES;
        }
        curr = curr.superview;
    }
    return NO;
}

// 輔助函式：產生乾淨的原生未登入灰色圓形頭像
static UIImage *GetNativeLoggedOutAvatar(void) {
    static UIImage *cachedAvatar = nil;
    if (!cachedAvatar) {
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:54 weight:UIImageSymbolWeightRegular];
        cachedAvatar = [[UIImage systemImageNamed:@"person.crop.circle.fill" withConfiguration:config] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    }
    return cachedAvatar;
}

// ==========================================
// 1. 通用隱藏 Family（動態插入 + 初始載入雙重攔截）
// ==========================================
static BOOL IsFamilySpecifier(PSSpecifier *spec) {
    if (!spec) return NO;
    NSString *ident = spec.identifier ?: @"";
    NSString *nm = spec.name ?: @"";
    id idProp = [spec propertyForKey:@"id"];
    NSString *idStr = [idProp isKindOfClass:[NSString class]] ? idProp : @"";
    return ([ident rangeOfString:@"FAMILY" options:NSCaseInsensitiveSearch].location != NSNotFound ||
            [idStr rangeOfString:@"FAMILY" options:NSCaseInsensitiveSearch].location != NSNotFound ||
            [nm isEqualToString:@"Family"]);
}

static NSArray *FilterFamilySpecifiers(NSArray *specs) {
    if (!specs) return specs;
    NSMutableArray *filtered = [NSMutableArray array];
    for (PSSpecifier *spec in specs) {
        if (!IsFamilySpecifier(spec)) {
            [filtered addObject:spec];
        }
    }
    return filtered;
}

%hook PSListController
- (void)insertSpecifier:(PSSpecifier *)specifier afterSpecifier:(PSSpecifier *)afterSpecifier animated:(BOOL)animated {
    if (IsFamilySpecifier(specifier)) return;
    %orig;
}
- (void)insertSpecifier:(PSSpecifier *)specifier afterSpecifierID:(NSString *)afterID animated:(BOOL)animated {
    if (IsFamilySpecifier(specifier)) return;
    %orig;
}
- (void)insertSpecifier:(PSSpecifier *)specifier atIndex:(NSInteger)index animated:(BOOL)animated {
    if (IsFamilySpecifier(specifier)) return;
    %orig;
}
- (void)insertContiguousSpecifiers:(NSArray *)specifiers afterSpecifier:(PSSpecifier *)afterSpecifier animated:(BOOL)animated {
    NSArray *filtered = FilterFamilySpecifiers(specifiers);
    if (filtered.count == 0) return;
    %orig(filtered, afterSpecifier, animated);
}
- (void)insertContiguousSpecifiers:(NSArray *)specifiers afterSpecifierID:(NSString *)afterID animated:(BOOL)animated {
    NSArray *filtered = FilterFamilySpecifiers(specifiers);
    if (filtered.count == 0) return;
    %orig(filtered, afterID, animated);
}
- (void)insertContiguousSpecifiers:(NSArray *)specifiers atIndex:(NSInteger)index animated:(BOOL)animated {
    NSArray *filtered = FilterFamilySpecifiers(specifiers);
    if (filtered.count == 0) return;
    %orig(filtered, index, animated);
}
%end

%hook PSUIPrefsListController
- (NSMutableArray *)specifiers {
    NSArray *orig = %orig;
    if (orig) {
        NSMutableArray *res = [FilterFamilySpecifiers(orig) mutableCopy];
        [(id)self setValue:res forKey:@"_specifiers"];
        return res;
    }
    return %orig;
}
- (BOOL)_shouldShowFamilySpecifier {
    return NO;
}
%end

// ==========================================
// 2. 通用文字替換（不寫死任何名字，所有人都適用）
// ==========================================
static BOOL IsSubtitleText(NSString *str) {
    if (!str) return NO;
    return ([str containsString:@"iCloud"] ||
            [str containsString:@"Media & Purchases"] ||
            [str containsString:@"App Store"] ||
            [str isEqualToString:@"Set up iCloud, the App Store, and more."]);
}

%hook UILabel

- (void)setText:(NSString *)text {
    if (text.length > 0 && IsInsideProfileSummaryCell(self)) {
        if (IsSubtitleText(text)) {
            %orig(@"Set up iCloud, the App Store, and more.");
            self.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightRegular];
            self.textColor = [UIColor secondaryLabelColor];
        } else {
            // 只要在頂部卡片內且不是副標題，無論用戶叫什麼名字，一律變成藍色登入提示！
            %orig(@"Sign in to your iPad");
            self.font = [UIFont systemFontOfSize:17.0 weight:UIFontWeightRegular];
            self.textColor = [UIColor systemBlueColor];
        }
        return;
    }
    %orig;
}

- (void)setAttributedText:(NSAttributedString *)attributedText {
    NSString *str = attributedText.string;
    if (str.length > 0 && IsInsideProfileSummaryCell(self)) {
        if (IsSubtitleText(str)) {
            UIFont *subFont = [UIFont systemFontOfSize:12.0 weight:UIFontWeightRegular];
            NSMutableAttributedString *newAttr = [[NSMutableAttributedString alloc] initWithString:@"Set up iCloud, the App Store, and more." attributes:@{
                NSForegroundColorAttributeName: [UIColor secondaryLabelColor],
                NSFontAttributeName: subFont
            }];
            %orig(newAttr);
            self.font = subFont;
            self.textColor = [UIColor secondaryLabelColor];
        } else {
            UIFont *nativeFont = [UIFont systemFontOfSize:17.0 weight:UIFontWeightRegular];
            NSMutableAttributedString *newAttr = [[NSMutableAttributedString alloc] initWithString:@"Sign in to your iPad" attributes:@{
                NSForegroundColorAttributeName: [UIColor systemBlueColor],
                NSFontAttributeName: nativeFont
            }];
            %orig(newAttr);
            self.font = nativeFont;
            self.textColor = [UIColor systemBlueColor];
        }
        return;
    }
    %orig;
}

- (void)setTextColor:(UIColor *)color {
    if (IsInsideProfileSummaryCell(self)) {
        if ([self.text isEqualToString:@"Sign in to your iPad"]) {
            %orig([UIColor systemBlueColor]);
            return;
        }
        if ([self.text isEqualToString:@"Set up iCloud, the App Store, and more."]) {
            %orig([UIColor secondaryLabelColor]);
            return;
        }
    }
    %orig;
}

- (void)setFont:(UIFont *)font {
    if (IsInsideProfileSummaryCell(self)) {
        if ([self.text isEqualToString:@"Sign in to your iPad"]) {
            %orig([UIFont systemFontOfSize:17.0 weight:UIFontWeightRegular]);
            return;
        }
        if ([self.text isEqualToString:@"Set up iCloud, the App Store, and more."]) {
            %orig([UIFont systemFontOfSize:12.0 weight:UIFontWeightRegular]);
            return;
        }
    }
    %orig;
}

%end

// ==========================================
// 3. 精準頭像鎖定（只限頂部卡片，絕不誤傷 Gmail/iCloud Drive，且初始化即生效無閃爍）
// ==========================================
%hook UIImageView

- (instancetype)initWithImage:(UIImage *)image {
    UIImageView *iv = %orig;
    if (iv && IsInsideProfileSummaryCell(iv)) {
        iv.image = GetNativeLoggedOutAvatar();
        iv.tintColor = [UIColor systemGrayColor];
    }
    return iv;
}

- (void)didMoveToSuperview {
    %orig;
    if (IsInsideProfileSummaryCell(self) && self.bounds.size.width >= 40) {
        self.image = GetNativeLoggedOutAvatar();
        self.tintColor = [UIColor systemGrayColor];
        self.backgroundColor = [UIColor clearColor];
    }
}

- (void)setImage:(UIImage *)image {
    if (IsInsideProfileSummaryCell(self) && (self.bounds.size.width >= 40 || self.bounds.size.width == 0)) {
        UIImage *avatar = GetNativeLoggedOutAvatar();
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
    if (IsInsideProfileSummaryCell(self) && self.bounds.size.width >= 40) {
        UIImage *avatar = GetNativeLoggedOutAvatar();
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
