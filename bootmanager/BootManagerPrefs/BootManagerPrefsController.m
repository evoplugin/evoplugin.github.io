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
@property(nonatomic) BOOL appleTarget;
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
    if(self.appleTarget){[self exportPreview];return;}
    UIAlertController *alert = [UIAlertController alertControllerWithTitle:@"Применить экран?" message:self.enabled.on ? @"Будет изменён поддерживаемый экран перезапуска среды Dopamine. Первое яблоко при холодном включении остаётся системным." : @"BootManager будет выключен. Исходный экран Dopamine будет восстановлен, если он не изменён другим приложением." preferredStyle:UIAlertControllerStyleAlert];
    [alert addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Применить" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){ [self applyAndRestart:NO]; }]];
    [alert addAction:[UIAlertAction actionWithTitle:@"Применить и перезапустить" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){ [self applyAndRestart:YES]; }]];
    [self presentViewController:alert animated:YES completion:nil];
}
#import "ApplyNative.inc"
- (void)openTelegram { [UIApplication.sharedApplication openURL:[NSURL URLWithString:@"https://t.me/NeooTechh"] options:@{} completionHandler:nil]; }
@end

@interface BootManagerPrefsController : BMEditorBase @end
@implementation BootManagerPrefsController
- (void)viewDidLoad{[super viewDidLoad];self.title=@"BootManager";self.view.backgroundColor=UIColor.blackColor;if(@available(iOS 13.0,*))self.overrideUserInterfaceStyle=UIUserInterfaceStyleDark;UIStackView *stack=[UIStackView new];stack.axis=UILayoutConstraintAxisVertical;stack.spacing=18;stack.alignment=UIStackViewAlignmentFill;stack.translatesAutoresizingMaskIntoConstraints=NO;[self.view addSubview:stack];[NSLayoutConstraint activateConstraints:@[[stack.centerYAnchor constraintEqualToAnchor:self.view.centerYAnchor],[stack.leadingAnchor constraintEqualToAnchor:self.view.leadingAnchor constant:28],[stack.trailingAnchor constraintEqualToAnchor:self.view.trailingAnchor constant:-28]]];UILabel *title=[UILabel new];title.text=@"Твой экран перезапуска";title.font=[UIFont systemFontOfSize:26 weight:UIFontWeightBold];title.textColor=UIColor.whiteColor;title.textAlignment=NSTextAlignmentCenter;title.numberOfLines=0;[stack addArrangedSubview:title];UILabel *subtitle=[UILabel new];subtitle.text=@"Фото, яблоко, свой фон и RGB.\nИзменения применяются в редакторе после подтверждения.";subtitle.font=[UIFont systemFontOfSize:14];subtitle.textColor=UIColor.lightGrayColor;subtitle.textAlignment=NSTextAlignmentCenter;subtitle.numberOfLines=0;[stack addArrangedSubview:subtitle];UIButton *editor=[UIButton buttonWithType:UIButtonTypeSystem];[editor setTitle:@"Редактор" forState:UIControlStateNormal];[editor setTitleColor:UIColor.blackColor forState:UIControlStateNormal];editor.backgroundColor=UIColor.whiteColor;editor.layer.cornerRadius=15;editor.contentEdgeInsets=UIEdgeInsetsMake(16,12,16,12);editor.titleLabel.font=[UIFont systemFontOfSize:18 weight:UIFontWeightSemibold];[editor addTarget:self action:@selector(openEditor) forControlEvents:UIControlEventTouchUpInside];[stack addArrangedSubview:editor];UIButton *telegram=[UIButton buttonWithType:UIButtonTypeSystem];[telegram setTitle:@"Неотеч · @NeooTechh" forState:UIControlStateNormal];[telegram setTitleColor:UIColor.lightGrayColor forState:UIControlStateNormal];[telegram addTarget:self action:@selector(openTelegram) forControlEvents:UIControlEventTouchUpInside];[stack addArrangedSubview:telegram];}
- (void)openEditor{UIAlertController *menu=[UIAlertController alertControllerWithTitle:@"Редактор" message:@"Два независимых проекта. Первое системное яблоко доступно для теста и экспорта; нативное применение — для поддерживаемого лого Dopamine." preferredStyle:UIAlertControllerStyleActionSheet];[menu addAction:[UIAlertAction actionWithTitle:@"Лого джейлбрейка · Dopamine" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){BMEditorController *editor=[BMEditorController new];editor.appleTarget=NO;[self.navigationController pushViewController:editor animated:YES];}]];[menu addAction:[UIAlertAction actionWithTitle:@"Обычное яблоко · тест и PNG" style:UIAlertActionStyleDefault handler:^(UIAlertAction *a){BMEditorController *editor=[BMEditorController new];editor.appleTarget=YES;[self.navigationController pushViewController:editor animated:YES];}]];[menu addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];menu.popoverPresentationController.sourceView=self.view;menu.popoverPresentationController.sourceRect=CGRectMake(self.view.bounds.size.width/2,self.view.bounds.size.height/2,1,1);[self presentViewController:menu animated:YES completion:nil];}
- (void)openTelegram{[UIApplication.sharedApplication openURL:[NSURL URLWithString:@"https://t.me/NeooTechh"] options:@{} completionHandler:nil];}
@end
