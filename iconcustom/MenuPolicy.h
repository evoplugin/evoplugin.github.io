#ifndef ICONCUSTOM_MENU_POLICY_H
#define ICONCUSTOM_MENU_POLICY_H
#import <Foundation/Foundation.h>
static inline BOOL ICHomeEditMenuMatches(NSArray *names){NSMutableSet *titles=[NSMutableSet new];for(id name in names)if([name isKindOfClass:NSString.class])[titles addObject:[name lowercaseString]];return([titles containsObject:@"add widget"]||[titles containsObject:@"добавить виджет"])&&([titles containsObject:@"edit pages"]||[titles containsObject:@"изменить страницы"])&&([titles containsObject:@"edit wallpaper"]||[titles containsObject:@"изменить обои"])&&([titles containsObject:@"customize"]||[titles containsObject:@"настроить"]||[titles containsObject:@"настройка"]);}
#endif
