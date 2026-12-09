#import "../GridInfo.h"
#include <assert.h>
#include <stdio.h>
@interface GridFixture:NSObject<NSCopying>
@property(nonatomic,strong) NSMutableDictionary *forward,*reverse;
@property NSUInteger numberOfUsedRows,numberOfUsedColumns;
- (void)clearAllIconAndGridCellIndexes;
- (void)setIconIndex:(NSUInteger)icon forGridCellIndex:(NSUInteger)cell;
- (void)setGridCellIndex:(NSUInteger)cell forIconIndex:(NSUInteger)icon;
@end
@implementation GridFixture
- (instancetype)init{if((self=[super init])){_forward=[NSMutableDictionary new];_reverse=[NSMutableDictionary new];}return self;}
- (id)copyWithZone:(NSZone *)zone{GridFixture *copy=[GridFixture new];copy.forward=[self.forward mutableCopy];copy.reverse=[self.reverse mutableCopy];copy.numberOfUsedRows=self.numberOfUsedRows;copy.numberOfUsedColumns=self.numberOfUsedColumns;return copy;}
- (void)clearAllIconAndGridCellIndexes{[self.forward removeAllObjects];[self.reverse removeAllObjects];}
- (void)setIconIndex:(NSUInteger)icon forGridCellIndex:(NSUInteger)cell{assert(cell<24&&icon<3);self.forward[@(cell)]=@(icon);}
- (void)setGridCellIndex:(NSUInteger)cell forIconIndex:(NSUInteger)icon{assert(cell<24&&icon<3);self.reverse[@(icon)]=@(cell);}
@end
int main(void){@autoreleasepool{GridFixture *original=[GridFixture new];original.forward[@0]=@42;original.reverse[@42]=@0;original.numberOfUsedRows=6;original.numberOfUsedColumns=4;ICSize sizes[]={{2,1},{1,1},{4,1}};unsigned positions[]={0,2,4};GridFixture *copy=ICCopyGridInfo(original,(ICGrid){4,6},sizes,3,positions);assert(copy&&copy!=original);assert(original.forward.count==1&&[original.forward[@0]integerValue]==42&&original.numberOfUsedRows==6);assert(copy.forward.count==7&&copy.reverse.count==3&&copy.numberOfUsedRows==2&&copy.numberOfUsedColumns==4);assert([copy.reverse[@2]integerValue]==4);unsigned invalid[]={3,2,4};assert(!ICCopyGridInfo(original,(ICGrid){4,6},sizes,3,invalid));assert(!ICCopyGridInfo(original,(ICGrid){4,6},sizes,257,positions));assert(!ICCopyGridInfo([NSObject new],(ICGrid){4,6},sizes,3,positions));puts("IconCustom: copied grid, unchanged native object, forward/reverse maps, used bounds and invalid layouts passed.");}return 0;}
