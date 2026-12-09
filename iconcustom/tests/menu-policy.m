#import "../MenuPolicy.h"
#include <assert.h>
#include <stdio.h>
int main(void){@autoreleasepool{assert(ICHomeEditMenuMatches(@[@"Add Widget",@"Customize",@"Edit Wallpaper",@"Edit Pages"]));assert(ICHomeEditMenuMatches(@[@"Добавить виджет",@"Настроить",@"Изменить обои",@"Изменить страницы"]));assert(!ICHomeEditMenuMatches(@[@"Customize"]));assert(!ICHomeEditMenuMatches(@[@"Add Widget",@"Customize",@"Edit Pages"]));assert(!ICHomeEditMenuMatches(@[@"Copy",@"Share",@"Customize"]));puts("Customize menu: complete Home edit menu required; unrelated and partial menus unchanged.");}return 0;}
