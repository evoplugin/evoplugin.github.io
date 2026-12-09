#if BM_STANDALONE
#define BMEditorBase UIViewController
#else
#import <Preferences/PSViewController.h>
#define BMEditorBase PSViewController
#endif
#import <UIKit/UIKit.h>
#import <PhotosUI/PhotosUI.h>
#import "../Common.h"

#import "ProjectCanvas.inc"

@interface BMEditorController : BMEditorBase <UIDocumentPickerDelegate,PHPickerViewControllerDelegate>
@property(nonatomic,strong) NSMutableDictionary *configuration;
@property(nonatomic,strong) UIImage *logo;
@property(nonatomic,strong) BMCanvas *canvas;
@property(nonatomic,strong) UISwitch *enabled;
@property(nonatomic,strong) UISlider *sizeSlider;
@property(nonatomic,strong) UILabel *statusLabel;
@property(nonatomic,strong) UIButton *applyButton;
@property(nonatomic,strong) UIStackView *stack;
@property(nonatomic) BOOL busy;
@property(nonatomic,strong) NSMutableDictionary *project;
@property(nonatomic) BOOL importAsBackground,importing,panelColor;
@property(nonatomic) CGFloat baseWidth,baseHeight;
@property(nonatomic,strong) UIViewController *panel;
@end

@implementation BMEditorController
- (void)loadView { self.view = [[UIView alloc] initWithFrame:UIScreen.mainScreen.bounds]; self.view.backgroundColor = UIColor.blackColor; }
- (UILabel *)label:(NSString *)text size:(CGFloat)size {
    UILabel *label = [UILabel new]; label.text = text; label.numberOfLines = 0;
    label.textColor = UIColor.whiteColor; label.font = [UIFont systemFontOfSize:size weight:UIFontWeightMedium];
    return label;
}
- (UIButton *)button:(NSString *)title action:(SEL)action primary:(BOOL)primary {
    UIButton *button = [UIButton buttonWithType:UIButtonTypeSystem];
    [button setTitle:title forState:UIControlStateNormal]; button.titleLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [button setTitleColor:primary ? UIColor.blackColor : UIColor.whiteColor forState:UIControlStateNormal];
    button.backgroundColor = primary ? UIColor.whiteColor : [UIColor colorWithWhite:.10 alpha:1];
    button.layer.cornerRadius = 13; button.contentEdgeInsets = UIEdgeInsetsMake(10,6,10,6);
    [button addTarget:self action:action forControlEvents:UIControlEventTouchUpInside]; return button;
}
#import "ProjectMethods.inc"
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
    [self saveProject]; self.configuration[@"custom"]=@YES; self.configuration[@"composite"]=@YES; self.configuration[@"backgroundRGB"]=self.project[@"backgroundRGB"];
    CGSize pixels = UIScreen.mainScreen.nativeBounds.size; if (pixels.width > pixels.height) pixels = CGSizeMake(pixels.height,pixels.width);
    if (pixels.width > 4096 || pixels.height > 4096 || pixels.width < 1 || pixels.height < 1) { self.busy = NO; self.applyButton.enabled = YES; [self message:@"Неподдерживаемый размер экрана."]; return; }
    UIImage *logo=[self.canvas renderAtSize:pixels]; if(!logo.CGImage){self.busy=NO;self.applyButton.enabled=YES;[self message:@"Не удалось сформировать изображение проекта."];return;} self.logo=logo; NSDictionary *configuration=[self.configuration copy];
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

@interface BootManagerPrefsController : BMEditorBase @end
@implementation BootManagerPrefsController
- (void)viewDidLoad{[super viewDidLoad];self.title=@"BootManager";self.view.backgroundColor=UIColor.blackColor;if(@available(iOS 13.0,*))self.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;UIStackView *stack=[UIStackView new];stack.axis=UILayoutConstraintAxisVertical;stack.spacing=18;stack.alignment=UIStackViewAlignmentFill;stack.translatesAutoresizingMaskIntoConstraints=NO;[self.view addSubview:stack];[NSLayoutConstraint activateConstraints:@[[stack.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor],[stack.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:28],[stack.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-28]]];UILabel *title=[UILabel new];title.text=@"Твой экран перезапуска";title.font=[UIFont systemFontOfSize:26 weight:UIFontWeightBold];title.textColor=UIColor.whiteColor;title.textAlignment=NSTextAlignmentCenter;title.numberOfLines=0;[stack addArrangedSubview:title];UILabel *subtitle=[UILabel new];subtitle.text=@"Фото, яблоко, свой фон и RGB.\nИзменения применяются в редакторе после подтверждения.";subtitle.font=[UIFont systemFontOfSize:14];subtitle.textColor=UIColor.lightGrayColor;subtitle.textAlignment=NSTextAlignmentCenter;subtitle.numberOfLines=0;[stack addArrangedSubview:subtitle];UIButton *editor=[UIButton buttonWithType:UIButtonTypeSystem];[editor setTitle:@"Редактор" forState:UIControlStateNormal];[editor setTitleColor:UIColor.blackColor forState:UIControlStateNormal];editor.backgroundColor=UIColor.whiteColor;editor.layer.cornerRadius=15;editor.contentEdgeInsets=UIEdgeInsetsMake(16,12,16,12);editor.titleLabel.font=[UIFont systemFontOfSize:18 weight:UIFontWeightSemibold];[editor addTarget:self action:@selector(openEditor) forControlEvents:UIControlEventTouchUpInside];[stack addArrangedSubview:editor];UIButton *telegram=[UIButton buttonWithType:UIButtonTypeSystem];[telegram setTitle:@"Неотеч · @NeooTechh" forState:UIControlStateNormal];[telegram setTitleColor:UIColor.lightGrayColor forState:UIControlStateNormal];[telegram addTarget:self action:@selector(openTelegram) forControlEvents:UIControlEventTouchUpInside];[stack addArrangedSubview:telegram];}
- (void)openEditor{[self.navigationController pushViewController:[BMEditorController new] animated:YES];}
- (void)openTelegram{[UIApplication.sharedApplication openURL:[NSURL URLWithString:@"https://t.me/NeooTechh"] options:@{} completionHandler:nil];}
@end
