#import "../RuntimeGuard.h"
#include <assert.h>
#include <stdio.h>

typedef struct { unsigned short columns, rows; } FixtureGrid;
typedef struct { unsigned int columns, rows; } WrongGrid;
@interface Fixture : NSObject
- (BOOL)isEditing;
- (id)cellInfo:(FixtureGrid)grid options:(NSUInteger)options;
- (void)setFrame:(CGRect)rect;
- (void)setFlag:(BOOL)flag;
- (void)indices:(NSUInteger)first other:(NSUInteger)second;
- (id)wrongGrid:(WrongGrid)grid options:(NSUInteger)options;
- (id)wrongOptions:(FixtureGrid)grid options:(id)options;
- (NSInteger)wrongReturn;
@end
@implementation Fixture
- (BOOL)isEditing { return YES; }
- (id)cellInfo:(FixtureGrid)grid options:(NSUInteger)options { return self; }
- (void)setFrame:(CGRect)rect {}
- (void)setFlag:(BOOL)flag {}
- (void)indices:(NSUInteger)first other:(NSUInteger)second {}
- (id)wrongGrid:(WrongGrid)grid options:(NSUInteger)options { return self; }
- (id)wrongOptions:(FixtureGrid)grid options:(id)options { return self; }
- (NSInteger)wrongReturn { return 0; }
@end
@interface InheritedFixture : Fixture @end
@implementation InheritedFixture @end

int main(void) { @autoreleasepool {
    EVType gridArgs[] = {EVGrid, EVUnsigned};
    EVType rectArgs[] = {EVRect}, boolArgs[] = {EVBool};
    EVType indexArgs[] = {EVUnsigned, EVUnsigned};
    assert(!EVMethodMatches(Nil, @selector(isEditing), NO, EVBool, NULL, 0));
    SEL missing = NSSelectorFromString(@"absentOriginal");
    assert(!EVMethodMatches(Fixture.class, missing, NO, EVBool, NULL, 0));
    assert(!class_getInstanceMethod(Fixture.class, missing));
    assert(EVMethodMatches(Fixture.class, @selector(isEditing), NO, EVBool, NULL, 0));
    assert(EVMethodMatches(InheritedFixture.class, @selector(isEditing), NO, EVBool, NULL, 0));
    assert(!EVMethodMatches(Fixture.class, @selector(isEditing), YES, EVBool, NULL, 0));
    assert(EVMethodMatches(Fixture.class, @selector(cellInfo:options:), NO, EVObject, gridArgs, 2));
    assert(!EVMethodMatches(Fixture.class, @selector(wrongGrid:options:), NO, EVObject, gridArgs, 2));
    assert(!EVMethodMatches(Fixture.class, @selector(wrongOptions:options:), NO, EVObject, gridArgs, 2));
    assert(!EVMethodMatches(Fixture.class, @selector(wrongReturn), NO, EVBool, NULL, 0));
    assert(!EVMethodMatches(Fixture.class, @selector(cellInfo:options:), NO, EVObject, gridArgs, 1));
    assert(EVMethodMatches(Fixture.class, @selector(setFrame:), NO, EVVoid, rectArgs, 1));
    assert(EVMethodMatches(Fixture.class, @selector(setFlag:), NO, EVVoid, boolArgs, 1));
    assert(EVMethodMatches(Fixture.class, @selector(indices:other:), NO, EVVoid, indexArgs, 2));
    assert(!EVMethodMatches(Fixture.class, @selector(indices:other:), NO, EVVoid, gridArgs, 2));
    assert(!EVTypeMatches("@?", EVObject));
    assert(!EVTypeMatches("{SameSize=I}", EVGrid));
    assert(!EVTypeMatches("{Wrong=ss}", EVGrid));
    assert(EVTypeMatches("{SBHIconGridSize=SS}", EVGrid));
    assert(EVTypeMatches("r{OtherName=SS}", EVGrid));
    puts("Runtime guard: missing, inherited, class/instance and ABI mismatch cases passed.");
} return 0; }
