#define EVO_CLASS PACommonPrefsController
#define EVO_TITLE @"ParallelAnimations"
#define EVO_DOMAIN CFSTR("io.evolution.parallelanimations")
#import "../../shared/EvolutionPrefs.inc"
@interface ParallelAnimationsPrefsController:PACommonPrefsController @end
@implementation ParallelAnimationsPrefsController
-(void)respring{
 UIAlertController *alert=[UIAlertController alertControllerWithTitle:@"ParallelAnimations" message:@"Применить настройки и перезапустить интерфейс?" preferredStyle:UIAlertControllerStyleAlert];
 [alert addAction:[UIAlertAction actionWithTitle:@"Отмена" style:UIAlertActionStyleCancel handler:nil]];
 [alert addAction:[UIAlertAction actionWithTitle:@"Respring" style:UIAlertActionStyleDefault handler:^(UIAlertAction *action){CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),CFSTR("io.evolution.parallelanimations/Respring"),NULL,NULL,YES);}]];
 [self presentViewController:alert animated:YES completion:nil];
}
@end

