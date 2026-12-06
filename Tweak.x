#import <UIKit/UIKit.h>

@interface PSSpecifier : NSObject
@property (nonatomic, retain) NSString *identifier;
@property (nonatomic, retain) NSString *name;
- (id)propertyForKey:(NSString *)key;
@end

@interface PSTableCell : UITableViewCell
@property (nonatomic, retain) PSSpecifier *specifier;
@end

// 產生乾淨的原生未登入灰色圓形頭像
static UIImage *GetNativeLoggedOutAvatar(void) {
    static UIImage *cachedAvatar = nil;
    if (!cachedAvatar) {
        UIImageSymbolConfiguration *config = [UIImageSymbolConfiguration configurationWithPointSize:54 weight:UIImageSymbolWeightRegular];
        cachedAvatar = [[UIImage systemImageNamed:@"person.crop.circle.fill" withConfiguration:config] imageWithRenderingMode:UIImageRenderingModeAlwaysTemplate];
    }
    return cachedAvatar;
}

// ==========================================
// 1. 通用隱藏 Family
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
// 2. 精準鎖定頂部 APPLE_ACCOUNT 卡片（通用、無閃爍、不誤傷）
// ==========================================
static BOOL IsAppleAccountCell(PSTableCell *cell, PSSpecifier *spec) {
    if (!spec) spec = cell.specifier;
    if (spec) {
        NSString *ident = spec.identifier ?: @"";
        id idProp = [spec propertyForKey:@"id"];
        NSString *idStr = [idProp isKindOfClass:[NSString class]] ? idProp : @"";
        if ([ident isEqualToString:@"APPLE_ACCOUNT"] ||
            [idStr isEqualToString:@"APPLE_ACCOUNT"] ||
            [ident containsString:@"APPLE_ACCOUNT"]) {
            return YES;
        }
    }
    NSString *clsName = NSStringFromClass([cell class]);
    if ([clsName containsString:@"ProfileSummary"] || [clsName containsString:@"AppleAccount"]) {
        return YES;
    }
    return NO;
}

// 遞迴修改卡片內部的文字與頭像
static void ApplyFakeSignInToView(UIView *view) {
    for (UIView *sub in view.subviews) {
        if ([sub isKindOfClass:[UILabel class]]) {
            UILabel *lbl = (UILabel *)sub;
            NSString *txt = lbl.text ?: @"";
            if (txt.length > 0) {
                if ([txt containsString:@"iCloud"] ||
                    [txt containsString:@"Media & Purchases"] ||
                    [txt containsString:@"App Store"] ||
                    [txt isEqualToString:@"Set up iCloud, the App Store, and more."]) {
                    lbl.text = @"Set up iCloud, the App Store, and more.";
                    lbl.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightRegular];
                    lbl.textColor = [UIColor secondaryLabelColor];
                } else {
                    lbl.text = @"Sign in to your iPad";
                    lbl.font = [UIFont systemFontOfSize:17.0 weight:UIFontWeightRegular];
                    lbl.textColor = [UIColor systemBlueColor];
                }
            }
        } else if ([sub isKindOfClass:[UIImageView class]]) {
            UIImageView *iv = (UIImageView *)sub;
            // 排除右側小箭頭 (寬度通常 < 20)，只換大頭像
            if (iv.bounds.size.width >= 35 || iv.image.size.width >= 35) {
                iv.image = GetNativeLoggedOutAvatar();
                iv.tintColor = [UIColor systemGrayColor];
                iv.backgroundColor = [UIColor clearColor];
                iv.layer.cornerRadius = 0;
            }
        }
        ApplyFakeSignInToView(sub);
    }
}

%hook PSTableCell

- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)specifier {
    %orig;
    if (IsAppleAccountCell(self, specifier)) {
        ApplyFakeSignInToView(self.contentView);
    }
}

- (void)layoutSubviews {
    %orig;
    if (IsAppleAccountCell(self, self.specifier)) {
        ApplyFakeSignInToView(self.contentView);
    }
}

%end
