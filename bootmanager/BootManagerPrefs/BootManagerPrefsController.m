#if BM_STANDALONE
#define BMEditorBase UIViewController
#else
#import <Preferences/PSViewController.h>
#define BMEditorBase PSViewController
#endif
#import <UIKit/UIKit.h>
#import <PhotosUI/PhotosUI.h>
#import "../Common.h"

@interface BMCanvas : UIView
@property(nonatomic,strong) NSMutableDictionary *configuration;
@property(nonatomic,strong) UIImage *logo;
@end
@implementation BMCanvas
- (void)drawRect:(CGRect)rect { BMDrawLogo(self.bounds.size, self.configuration, self.logo); }
@end

@interface BootManagerPrefsController : BMEditorBase <UIDocumentPickerDelegate,PHPickerViewControllerDelegate>
@property(nonatomic,strong) NSMutableDictionary *configuration;
@property(nonatomic,strong) UIImage *logo;
@property(nonatomic,strong) BMCanvas *canvas;
@property(nonatomic,strong) UISwitch *enabled;
@property(nonatomic,strong) UISlider *sizeSlider;
@property(nonatomic,strong) UILabel *statusLabel;
@property(nonatomic,strong) UIButton *applyButton;
@property(nonatomic,strong) UIStackView *stack;
@property(nonatomic) BOOL busy;
@end

@implementation BootManagerPrefsController
- (void)loadView { self.view = [[UIView alloc] initWithFrame:UIScreen.mainScreen.bounds]; self.view.backgroundColor = UIColor.blackColor; }
- (UILabel *)label:(NSString *)text size:(CGFloat)size {
    UILabel *label = [UILabel new]; label.text = text; label.numberOfLines = 0;
    label.textColor = UIColor.whiteColor; label.font = [UIFont systemFontOfSize:size weight:UIFontWeightMedium];
    return label;
}
- (UIButton *)button:(NSString *)title action:(SEL)action primary:(BOOL)primary {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setTitle:title forState:UIControlStateNormal]; button.titleLabel.font = [UIFont systemFontOfSize:16 weight:UIFontWeightSemibold];
    [button setTitleColor:primary ? UIColor.blackColor : UIColor.whiteColor forState:UIControlStateNormal];
    button.backgroundColor = primary ? UIColor.whiteColor : [UIColor colorWithWhite:.10 alpha:1];
    button.layer.cornerRadius = 13; button.contentEdgeInsets = UIEdgeInsetsMake(14,12,14,12);
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside]; return button;
}
- (void)viewDidLoad {
    [super viewDidLoad]; self.title = @"BootManager";
    if (@available(iOS 13.0,*)) self.overrideUserInterfaceStyle = UIUserInterfaceStyleDark;
    self.view.tintColor = UIColor.whiteColor;
    NSDictionary *saved = [NSDictionary dictionaryWithContentsOfFile:[BM_DIRECTORY stringByAppendingPathComponent:@"active.plist"]];
    self.configuration = BMConfiguration(saved);
    self.logo = [self thumbnailAtURL:[NSURL fileURLWithPath:[BM_DIRECTORY stringByAppendingPathComponent:@"logo.png"]]];
    if (!self.logo) self.configuration[@"custom"] = @NO;
    UIScrollView *scroll = [UIScrollView new]; scroll.translatesAutoresizingMaskIntoConstraints = NO;
    [self.view addSubview:scroll];
    [NSLayoutConstraint activateConstraints:@[[scroll.topAnchor constraintEqualToAnchor:self.view.safeAreaLayoutGuide.topAnchor], [scroll.bottomAnchor constraintEqualToAnchor:self.view.bottomAnchor], [scroll.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor], [scroll.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor]]];
    self.stack = [[UIStackView alloc] init]; self.stack.axis = UILayoutConstraintAxisVertical; self.stack.spacing = 16; self.stack.translatesAutoresizingMaskIntoConstraints = NO;
    [scroll addSubview:self.stack];
    [NSLayoutConstraint activateConstraints:@[[self.stack.topAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.topAnchor constant:20], [self.stack.bottomAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.bottomAnchor constant:-24], [self.stack.leadingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.leadingAnchor constant:20], [self.stack.trailingAnchor constraintEqualToAnchor:scroll.contentLayoutGuide.trailingAnchor constant:-20], [self.stack.widthAnchor constraintEqualToAnchor:scroll.frameLayoutGuide.widthAnchor constant:-40]]];
    UILabel *heading = [self label:@"Твой экран перезапуска" size:23]; [self.stack addArrangedSubview:heading];
    self.canvas = [BMCanvas new]; self.canvas.configuration = self.configuration; self.canvas.logo = self.logo;
    self.canvas.backgroundColor = UIColor.blackColor; self.canvas.layer.cornerRadius = 18; self.canvas.layer.borderWidth = 1; self.canvas.layer.borderColor = [UIColor colorWithWhite:.22 alpha:1].CGColor; self.canvas.clipsToBounds = YES;
    self.canvas.accessibilityLabel = @"Предпросмотр экрана перезапуска"; self.canvas.isAccessibilityElement = YES;
    [self.stack addArrangedSubview:self.canvas];
    CGFloat ratio = UIScreen.mainScreen.bounds.size.height / UIScreen.mainScreen.bounds.size.width;
    [self.canvas.heightAnchor constraintEqualToAnchor:self.canvas.widthAnchor multiplier:MIN(1.2,ratio)].active = YES;
    [self.canvas addGestureRecognizer:[[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(moveLogo:)]];
    UILabel *hint = [self label:@"Перетащи логотип. Размер меняется ползунком ниже." size:13]; hint.textColor = [UIColor colorWithWhite:.6 alpha:1]; [self.stack addArrangedSubview:hint];
    UIStackView *enabledRow = [[UIStackView alloc] init]; enabledRow.axis = UILayoutConstraintAxisHorizontal; enabledRow.alignment = UIStackViewAlignmentCenter;
    [enabledRow addArrangedSubview:[self label:@"Enabled" size:17]];
    self.enabled = [UISwitch new]; self.enabled.onTintColor = [UIColor colorWithWhite:.32 alpha:1]; self.enabled.thumbTintColor = UIColor.whiteColor; self.enabled.on = [self.configuration[@"enabled"] boolValue];
    [enabledRow addArrangedSubview:self.enabled]; [self.stack addArrangedSubview:enabledRow];
    UIStackView *importRow = [[UIStackView alloc] init]; importRow.axis = UILayoutConstraintAxisHorizontal; importRow.spacing = 10; importRow.distribution = UIStackViewDistributionFillEqually;
    if (@available(iOS 14.0,*)) [importRow addArrangedSubview:[self button:@"Фото" action:@selector(pickPhoto) primary:NO]];
    [importRow addArrangedSubview:[self button:@"Файлы" action:@selector(pickFile) primary:NO]]; [self.stack addArrangedSubview:importRow];
    [self.stack addArrangedSubview:[self label:@"Размер логотипа" size:15]];
    self.sizeSlider = [UISlider new]; self.sizeSlider.minimumValue = .08; self.sizeSlider.maximumValue = .8; self.sizeSlider.value = [self.configuration[@"size"] floatValue]; self.sizeSlider.minimumTrackTintColor = UIColor.whiteColor; self.sizeSlider.maximumTrackTintColor = [UIColor colorWithWhite:.25 alpha:1];
    [self.sizeSlider addTarget:self action:@selector(changeSize:) forControlEvents:UIControlEventValueChanged]; [self.stack addArrangedSubview:self.sizeSlider];
    UISegmentedControl *background = [[UISegmentedControl alloc] initWithItems:@[@"Чёрный фон",@"Белый фон"]]; background.selectedSegmentIndex = [self.configuration[@"light"] boolValue] ? 1 : 0; background.tintColor = UIColor.whiteColor;
    if (@available(iOS 13.0,*)) background.selectedSegmentTintColor = [UIColor colorWithWhite:.28 alpha:1];
    [background setTitleTextAttributes:@{NSForegroundColorAttributeName:UIColor.whiteColor} forState:UIControlStateNormal];
    [background setTitleTextAttributes:@{NSForegroundColorAttributeName:UIColor.whiteColor} forState:UIControlStateSelected];
    [background addTarget:self action:@selector(changeBackground:) forControlEvents:UIControlEventValueChanged]; [self.stack addArrangedSubview:background];
    UIStackView *actions = [[UIStackView alloc] init]; actions.axis = UILayoutConstraintAxisHorizontal; actions.spacing = 10; actions.distribution = UIStackViewDistributionFillEqually;
    [actions addArrangedSubview:[self button:@"Яблоко" action:@selector(resetLogo) primary:NO]];
    [actions addArrangedSubview:[self button:@"Во весь экран" action:@selector(fullscreen) primary:NO]]; [self.stack addArrangedSubview:actions];
    self.applyButton = [self button:@"Применить" action:@selector(confirmApply) primary:YES]; [self.stack addArrangedSubview:self.applyButton];
    self.statusLabel = [self label:@"Изменения применяются только после подтверждения. Первое яблоко при полном включении остаётся системным." size:13]; self.statusLabel.textColor = [UIColor colorWithWhite:.6 alpha:1]; [self.stack addArrangedSubview:self.statusLabel];
    UIButton *telegram = [self button:@"Неотеч · @NeooTechh" action:@selector(openTelegram) primary:NO]; [self.stack addArrangedSubview:telegram];
    [self.canvas setNeedsDisplay];
}
- (UIImage *)thumbnailAtURL:(NSURL *)url {
    NSNumber *length = nil; [url getResourceValue:&length forKey:NSURLFileSizeKey error:nil];
    if (!length || length.unsignedLongLongValue > 30*1024*1024) return nil;
    CGImageSourceRef source = CGImageSourceCreateWithURL((__bridge CFURLRef)url, NULL); if (!source) return nil;
    NSDictionary *options = @{(__bridge id)kCGImageSourceCreateThumbnailFromImageAlways:@YES,(__bridge id)kCGImageSourceThumbnailMaxPixelSize:@2048,(__bridge id)kCGImageSourceCreateThumbnailWithTransform:@YES};
    CGImageRef cg = CGImageSourceCreateThumbnailAtIndex(source,0,(__bridge CFDictionaryRef)options); CFRelease(source);
    if (!cg) return nil; UIImage *result = [UIImage imageWithCGImage:cg]; CGImageRelease(cg); return result;
}
- (void)moveLogo:(UIPanGestureRecognizer *)gesture { CGPoint p = [gesture locationInView:self.canvas]; self.configuration[@"x"] = @(MIN(.9,MAX(.1,p.x/self.canvas.bounds.size.width))); self.configuration[@"y"] = @(MIN(.9,MAX(.1,p.y/self.canvas.bounds.size.height))); [self.canvas setNeedsDisplay]; }
- (void)changeSize:(UISlider *)slider { self.configuration[@"size"] = @(slider.value); [self.canvas setNeedsDisplay]; }
- (void)changeBackground:(UISegmentedControl *)sender { self.configuration[@"light"] = @(sender.selectedSegmentIndex == 1); [self.canvas setNeedsDisplay]; }
- (void)resetLogo { self.logo = nil; self.configuration[@"custom"] = @NO; self.configuration[@"size"] = @.18; self.configuration[@"x"] = @.5; self.configuration[@"y"] = @.5; self.sizeSlider.value = .18; self.canvas.logo = nil; [self.canvas setNeedsDisplay]; }
- (void)pickFile { UIDocumentPickerViewController *picker = [[UIDocumentPickerViewController alloc] initWithDocumentTypes:@[@"public.image"] inMode:UIDocumentPickerModeImport]; picker.delegate = self; [self presentViewController:picker animated:YES completion:nil]; }
- (void)pickPhoto { if (@available(iOS 14.0,*)) { PHPickerConfiguration *configuration = [PHPickerConfiguration new]; configuration.filter = [PHPickerFilter imagesFilter]; configuration.selectionLimit = 1; PHPickerViewController *picker = [[PHPickerViewController alloc] initWithConfiguration:configuration]; picker.delegate = self; [self presentViewController:picker animated:YES completion:nil]; } }
- (void)useImage:(UIImage *)image { if (!image) { [self message:@"Не удалось открыть изображение. Выбери PNG, JPEG или HEIC размером до 30 МБ."]; return; } self.logo = image; self.configuration[@"custom"] = @YES; self.canvas.logo = image; [self.canvas setNeedsDisplay]; }
- (void)documentPicker:(UIDocumentPickerViewController *)controller didPickDocumentsAtURLs:(NSArray<NSURL *> *)urls { NSURL *url = urls.firstObject; if (url) [self useImage:[self thumbnailAtURL:url]]; }
- (void)picker:(PHPickerViewController *)picker didFinishPicking:(NSArray<PHPickerResult *> *)results API_AVAILABLE(ios(14.0)) {
    [picker dismissViewControllerAnimated:YES completion:nil]; NSItemProvider *provider = results.firstObject.itemProvider; if (!provider) return;
    [provider loadFileRepresentationForTypeIdentifier:@"public.image" completionHandler:^(NSURL *url,NSError *error) { UIImage *pickedImage = url ? [self thumbnailAtURL:url] : nil; dispatch_async(dispatch_get_main_queue(),^{ [self useImage:pickedImage]; }); }];
}
- (void)fullscreen { UIViewController *preview = [UIViewController new]; preview.modalPresentationStyle = UIModalPresentationFullScreen; BMCanvas *canvas = [[BMCanvas alloc] initWithFrame:UIScreen.mainScreen.bounds]; canvas.autoresizingMask = UIViewAutoresizingFlexibleWidth|UIViewAutoresizingFlexibleHeight; canvas.configuration = self.configuration; canvas.logo = self.logo; preview.view = canvas; [canvas addGestureRecognizer:[[UITapGestureRecognizer alloc] initWithTarget:self action:@selector(closePreview)]]; [self presentViewController:preview animated:YES completion:nil]; }
- (void)closePreview { [self dismissViewControllerAnimated:YES completion:nil]; }
- (void)message:(NSString *)text { UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"BootManager" message:text preferredStyle:UIAlertControllerStyleAlert]; [alert addAction:[UIAlertAction actionWithTitle:@"OK" style:UIAlertActionStyleDefault handler:nil]]; [self presentViewController:alert animated:YES completion:nil]; }
- (void)confirmApply {
    if (self.busy) return;
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Применить экран?" message:self.enabled.on ? @"Картинка будет сохранена для перезапуска с джейлбрейком." : @"BootManager будет выключен. Исходный экран Dopamine будет восстановлен, если он не изменён другим приложением." preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Применить" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){ [self applyAndRestart:NO]; }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Применить и перезапустить" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){ [self applyAndRestart:YES]; }]];
    [self presentViewController:alert animated:YES completion:nil];
}
- (void)applyAndRestart:(BOOL)restart {
    self.busy = YES; self.applyButton.enabled = NO; self.configuration[@"enabled"] = @(self.enabled.on);
    NSDictionary *configuration = [self.configuration copy]; UIImage *logo = self.logo;
    CGSize pixels = UIScreen.mainScreen.nativeBounds.size; if (pixels.width > pixels.height) pixels = CGSizeMake(pixels.height,pixels.width);
    if (pixels.width > 4096 || pixels.height > 4096 || pixels.width < 1 || pixels.height < 1) { self.busy = NO; self.applyButton.enabled = YES; [self message:@"Неподдерживаемый размер экрана."]; return; }
    UIImage *rendered = BMRender(pixels,configuration,logo);
    dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{
        NSFileManager *manager = NSFileManager.defaultManager; NSError *error = nil;
        [manager createDirectoryAtPath:BM_DIRECTORY withIntermediateDirectories:YES attributes:@{NSFilePosixPermissions:@0700} error:&error];
        struct stat folder; BOOL safe = lstat(BM_DIRECTORY.fileSystemRepresentation,&folder)==0 && S_ISDIR(folder.st_mode) && folder.st_uid==getuid();
        if (!safe) error = [NSError errorWithDomain:@"BootManager" code:1 userInfo:@{NSLocalizedDescriptionKey:@"Не удалось открыть личную папку BootManager."}];
        NSData *png = UIImagePNGRepresentation(rendered);
        NSMutableData *jp2 = [NSMutableData new]; CGImageDestinationRef destination = CGImageDestinationCreateWithData((__bridge CFMutableDataRef)jp2,CFSTR("public.jpeg-2000"),1,NULL);
        if (destination) { CGImageDestinationAddImage(destination,rendered.CGImage,NULL); if (!CGImageDestinationFinalize(destination)) [jp2 setLength:0]; CFRelease(destination); }
        if (!error && (!png || ![png writeToFile:[BM_DIRECTORY stringByAppendingPathComponent:@"active.png"] options:NSDataWritingAtomic error:&error])) { if (!error) error = [NSError errorWithDomain:@"BootManager" code:2 userInfo:nil]; }
        if (!error && jp2.length) [jp2 writeToFile:[BM_DIRECTORY stringByAppendingPathComponent:@"pending.jp2"] options:NSDataWritingAtomic error:&error];
        if (!error && [configuration[@"custom"] boolValue]) [UIImagePNGRepresentation(logo) writeToFile:[BM_DIRECTORY stringByAppendingPathComponent:@"logo.png"] options:NSDataWritingAtomic error:&error];
        if (!error && ![configuration[@"custom"] boolValue]) [manager removeItemAtPath:[BM_DIRECTORY stringByAppendingPathComponent:@"logo.png"] error:nil];
        int nativeStatus = error ? -1 : BMRunHelper("status"); int applied = nativeStatus;
        if (!error && nativeStatus == 0) applied = BMRunHelper([configuration[@"enabled"] boolValue] ? (jp2.length ? "apply" : "invalid") : "restore");
        if (!error) { NSData *plist = [NSPropertyListSerialization dataWithPropertyList:configuration format:NSPropertyListBinaryFormat_v1_0 options:0 error:&error]; if (plist) [plist writeToFile:[BM_DIRECTORY stringByAppendingPathComponent:@"active.plist"] options:NSDataWritingAtomic error:&error]; }
        if (!error) { chmod([BM_DIRECTORY stringByAppendingPathComponent:@"active.png"].fileSystemRepresentation,0600); chmod([BM_DIRECTORY stringByAppendingPathComponent:@"pending.jp2"].fileSystemRepresentation,0600); }
        dispatch_async(dispatch_get_main_queue(),^{
            self.busy = NO; self.applyButton.enabled = YES;
            if (error) { [self message:[NSString stringWithFormat:@"Не удалось сохранить: %@",error.localizedDescription]]; return; }
            NSString *result = ![configuration[@"enabled"] boolValue] ? @"BootManager выключен." : (applied==0 ? @"Применено: экран перезапуска Dopamine и запуска оболочки." : @"Применено для запуска оболочки. Экран Dopamine не изменён: интеграция недоступна или не удалось получить права.");
            if (applied==25) result = @"Экран запуска оболочки сохранён. Dopamine изменил свою картинку; её восстановление пропущено, чтобы не затереть изменения.";
            self.statusLabel.text = result;
            if (restart) { dispatch_async(dispatch_get_global_queue(QOS_CLASS_USER_INITIATED,0),^{ int code=BMRunHelper("restart"); if(code) dispatch_async(dispatch_get_main_queue(),^{[self message:@"Картинка сохранена. Автоматический перезапуск недоступен — перезапусти оболочку через менеджер джейлбрейка."];}); }); }
            else [self message:result];
        });
    });
}
- (void)openTelegram { [UIApplication.sharedApplication openURL:[NSURL URLWithString:@"https://t.me/NeooTechh"] options:@{} completionHandler:nil]; }
@end
