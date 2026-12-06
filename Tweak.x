#import <UIKit/UIKit.h>

@interface PSSpecifier : NSObject
@property (nonatomic, retain) NSString *identifier;
@property (nonatomic, retain) NSString *name;
- (id)propertyForKey:(NSString *)key;
@end

// 1. 安全過濾 Specifiers 陣列（絕不單獨修改 numberOfRowsInSection，徹底杜絕行數不一致閃退）
static NSArray *FilterFamilySpecifiers(NSArray *specs) {
    if (!specs) return specs;
    NSMutableArray *filtered = [NSMutableArray array];
    for (PSSpecifier *spec in specs) {
        NSString *ident = spec.identifier ?: @"";
        NSString *nm = spec.name ?: @"";
        id idProp = [spec propertyForKey:@"id"];
        NSString *idStr = [idProp isKindOfClass:[NSString class]] ? idProp : @"";
        
        if ([ident rangeOfString:@"FAMILY" options:NSCaseInsensitiveSearch].location != NSNotFound ||
            [idStr rangeOfString:@"FAMILY" options:NSCaseInsensitiveSearch].location != NSNotFound ||
            [nm isEqualToString:@"Family"]) {
            continue;
        }
        [filtered addObject:spec];
    }
    return filtered;
}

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

// 2. 鎖死原生未登入文字樣式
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

// 3. 鎖死左側頂部頭像為預設灰色圓形人像（點擊也絕不露餡）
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
