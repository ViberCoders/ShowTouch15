#import <Preferences/PSListController.h>
#import <Preferences/PSSpecifier.h>
#import <Preferences/PSTableCell.h>
#import <dlfcn.h>
#import <notify.h>
#import "../Shared.h"

// Declared here so the bundle does not link against Alderis; it is loaded at runtime.
@interface HBColorPickerConfiguration : NSObject
- (instancetype)initWithColor:(UIColor *)color;
@property (nonatomic) BOOL supportsAlpha;
@end
@interface HBColorPickerViewController : UIViewController
@property (nonatomic, weak) id delegate;
@property (nonatomic, strong) HBColorPickerConfiguration *configuration;
@end

// The size row: our own slider, with a dot at the real size and color centered above the knob.
@interface STSliderCell : PSTableCell
@end

@implementation STSliderCell {
    UISlider *_slider;
    UIView *_dot;
    UILabel *_value;
}

- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)identifier specifier:(PSSpecifier *)specifier {
    self = [super initWithStyle:style reuseIdentifier:identifier specifier:specifier];
    if (self) {
        self.selectionStyle = UITableViewCellSelectionStyleNone;
        _slider = [[UISlider alloc] init];
        _slider.minimumValue = [[specifier propertyForKey:@"min"] floatValue];
        _slider.maximumValue = [[specifier propertyForKey:@"max"] floatValue];
        [_slider addTarget:self action:@selector(moved) forControlEvents:UIControlEventValueChanged];
        [_slider addTarget:self action:@selector(save)
          forControlEvents:UIControlEventTouchUpInside | UIControlEventTouchUpOutside | UIControlEventTouchCancel];
        _dot = [[UIView alloc] init];
        _dot.userInteractionEnabled = NO;
        _value = [[UILabel alloc] init];
        _value.font = [UIFont monospacedDigitSystemFontOfSize:15 weight:UIFontWeightRegular];
        _value.textColor = UIColor.secondaryLabelColor;
        _value.textAlignment = NSTextAlignmentRight;
        [self.contentView addSubview:_slider];
        [self.contentView addSubview:_value];
        [self.contentView addSubview:_dot];
        [self load:specifier];
    }
    return self;
}

- (void)refreshCellContentsWithSpecifier:(PSSpecifier *)specifier {
    // Not calling super: it would treat the slider's number as label text.
    self.specifier = specifier;
    [self load:specifier];
}

- (void)load:(PSSpecifier *)specifier {
    if (!_slider.tracking) _slider.value = [[specifier.target readPreferenceValue:specifier] floatValue];
    _dot.backgroundColor = STColor([NSDictionary dictionaryWithContentsOfFile:kPrefsPath][@"touchColor"]);
    [self setNeedsLayout];
}

- (void)layoutSubviews {
    [super layoutSubviews];
    CGFloat width = self.contentView.bounds.size.width;
    _slider.frame = CGRectMake(20, 74, width - 76, 34);
    _value.frame = CGRectMake(width - 50, 74, 34, 34);
    [self moveDot];
}

- (void)moveDot {
    CGFloat size = _slider.value;
    CGRect track = [_slider trackRectForBounds:_slider.bounds];
    CGRect knob = [_slider thumbRectForBounds:_slider.bounds trackRect:track value:_slider.value];
    _dot.bounds = CGRectMake(0, 0, size, size);
    _dot.center = CGPointMake(_slider.frame.origin.x + CGRectGetMidX(knob), 38);
    _dot.layer.cornerRadius = size / 2;
    _value.text = [NSString stringWithFormat:@"%.0f", size];
}

- (void)moved {
    [self moveDot];
    // VoiceOver changes the value without a touch, so there is no release to save on.
    if (!_slider.tracking) [self save];
}

- (void)save {
    [self.specifier.target setPreferenceValue:@(_slider.value) specifier:self.specifier];
}

@end

@interface STRootListController : PSListController
@end

@implementation STRootListController

- (NSArray *)specifiers {
    if (!_specifiers) {
        STMigrate();
        _specifiers = [self loadSpecifiersFromPlistName:@"Root" target:self];
    }
    return _specifiers;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    UIImage *icon = [UIImage imageNamed:@"icon" inBundle:[NSBundle bundleForClass:self.class] compatibleWithTraitCollection:nil];
    UIImageView *image = [[UIImageView alloc] initWithImage:icon];
    image.contentMode = UIViewContentModeScaleAspectFit;
    [image.widthAnchor constraintEqualToConstant:29].active = YES;
    [image.heightAnchor constraintEqualToConstant:29].active = YES;
    UILabel *label = [[UILabel alloc] init];
    label.text = @"ShowTouch15";
    label.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
    UIStackView *header = [[UIStackView alloc] initWithArrangedSubviews:@[image, label]];
    header.spacing = 8;
    header.alignment = UIStackViewAlignmentCenter;
    self.navigationItem.titleView = header;
}

- (id)readPreferenceValue:(PSSpecifier *)specifier {
    NSDictionary *prefs = [NSDictionary dictionaryWithContentsOfFile:kPrefsPath];
    return prefs[[specifier propertyForKey:@"key"]] ?: [specifier propertyForKey:@"default"];
}

- (void)save:(id)value forKey:(NSString *)key {
    NSMutableDictionary *prefs = [NSMutableDictionary dictionaryWithContentsOfFile:kPrefsPath] ?: [NSMutableDictionary dictionary];
    prefs[key] = value;
    [prefs writeToFile:kPrefsPath atomically:YES];
    notify_post(kNotify);
}

- (void)setPreferenceValue:(id)value specifier:(PSSpecifier *)specifier {
    [self save:value forKey:[specifier propertyForKey:@"key"]];
}

- (UIColor *)currentColor {
    return STColor([NSDictionary dictionaryWithContentsOfFile:kPrefsPath][@"touchColor"]);
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    UITableViewCell *cell = [super tableView:tableView cellForRowAtIndexPath:indexPath];
    PSSpecifier *specifier = [self specifierAtIndexPath:indexPath];
    if ([[specifier propertyForKey:@"id"] isEqualToString:@"color"]) {
        UIView *swatch = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 28, 28)];
        swatch.backgroundColor = [self currentColor];
        swatch.layer.cornerRadius = 14;
        swatch.layer.borderWidth = 1;
        swatch.layer.borderColor = UIColor.separatorColor.CGColor;
        cell.accessoryView = swatch;
    } else {
        cell.accessoryView = nil;
    }
    return cell;
}

- (void)pickColor {
    dlopen([ROOT_PATH_NS(@"/Library/Frameworks/Alderis.framework/Alderis") fileSystemRepresentation], RTLD_NOW);
    Class configClass = NSClassFromString(@"HBColorPickerConfiguration");
    Class pickerClass = NSClassFromString(@"HBColorPickerViewController");
    if (!configClass || !pickerClass) {
        UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Alderis not found"
            message:@"Reinstall Alderis Color Picker from your package manager." preferredStyle:UIAlertControllerStyleAlert];
        [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]];
        [self presentViewController:alert animated:YES completion:nil];
        return;
    }
    HBColorPickerConfiguration *config = [[configClass alloc] initWithColor:[self currentColor]];
    config.supportsAlpha = YES;
    HBColorPickerViewController *picker = [[pickerClass alloc] init];
    picker.configuration = config;
    picker.delegate = self;
    // iPad shows the picker as a popover, which needs an anchor.
    picker.popoverPresentationController.sourceView = self.view;
    picker.popoverPresentationController.sourceRect = CGRectMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds), 1, 1);
    [self presentViewController:picker animated:YES completion:nil];
}

// Only the Done button saves; Cancel leaves the old color in place.
- (void)colorPicker:(id)picker didAcceptColor:(UIColor *)color {
    [self save:STColorString(color) forKey:@"touchColor"];
    [(UITableView *)[self valueForKey:@"_table"] reloadData];
}

@end
