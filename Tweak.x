#import <UIKit/UIKit.h>

@interface PSSpecifier : NSObject
@property (nonatomic, retain) NSString *identifier;
@property (nonatomic, retain) NSString *name;
@end

// 1. 同時從 Specifier 層與 Family 載入器雙重阻擋 Family 欄位
%hook PSUIPrefsListController
- (NSMutableArray *)specifiers {
    NSMutableArray *specs = %orig;
    if (specs) {
        NSMutableArray *filtered = [NSMutableArray array];
        for (PSSpecifier *spec in specs) {
            NSString *ident = spec.identifier ?: @"";
            NSString *nm = spec.name ?: @"";
            if (![ident containsString:@"FAMILY"] && ![ident containsString:@"family"] && ![nm isEqualToString:@"Family"]) {
                [filtered addObject:spec];
            }
        }
        return filtered;
    }
    return specs;
}
- (BOOL)_shouldShowFamilySpecifier {
    return NO;
}
%end

%hook PSSpecifier
- (NSString *)identifier {
    NSString *orig = %orig;
    if ([orig containsString:@"FAMILY"] || [orig containsString:@"family"]) {
        return @"HIDDEN_FAMILY";
    }
    return orig;
}
%end

// 2. 在 UITableView 層級直接把動態插入的 "Family" 整格高度歸零並隱藏
static BOOL CellContainsFamily(UITableViewCell *cell) {
    if (!cell) return NO;
    if ([cell.textLabel.text isEqualToString:@"Family"]) return YES;
    for (UIView *v in cell.contentView.subviews) {
        if ([v isKindOfClass:[UILabel class]] && [((UILabel *)v).text isEqualToString:@"Family"]) {
            return YES;
        }
        for (UIView *sub in v.subviews) {
            if ([sub isKindOfClass:[UILabel class]] && [((UILabel *)sub).text isEqualToString:@"Family"]) {
                return YES;
            }
        }
    }
    return NO;
}

%hook UITableView
- (UITableViewCell *)cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = %orig;
    if (CellContainsFamily(cell)) {
        cell.hidden = YES;
        cell.clipsToBounds = YES;
    }
    return cell;
}
%end

%hook UITableViewCell
- (void)layoutSubviews {
    %orig;
    if (CellContainsFamily(self)) {
        self.hidden = YES;
        CGRect f = self.frame;
        f.size.height = 0;
        self.frame = f;
    }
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
    if ([text isEqualToString:@"Apple ID, iCloud+, Media & Purchases"] ||
        [text isEqualToString:@"Apple ID, iCloud, Media & Purchases"] ||
        [text isEqualToString:@"Apple Account, iCloud, and more"]) {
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
    if ([str isEqualToString:@"Apple ID, iCloud+, Media & Purchases"] ||
        [str isEqualToString:@"Apple ID, iCloud, Media & Purchases"] ||
        [str isEqualToString:@"Apple Account, iCloud, and more"]) {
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

// 4. 鎖死左側頂部頭像為預設灰色圓形人像（點擊也絕不露餡）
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
