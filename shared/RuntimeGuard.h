#ifndef EVOLUTION_RUNTIME_GUARD_H
#define EVOLUTION_RUNTIME_GUARD_H
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import <objc/runtime.h>
#include <string.h>

typedef NS_ENUM(unsigned char, EVType) {
    EVVoid, EVObject, EVBool, EVUnsigned, EVGrid, EVRect, EVInteger, EVBlock
};

static inline const char *EVUnqualified(const char *type) {
    if (!type) return "";
    while (*type && strchr("rnNoORV", *type)) type++;
    return type;
}

static inline BOOL EVTypeMatches(const char *raw, EVType expected) {
    const char *type = EVUnqualified(raw);
    switch (expected) {
        case EVVoid: return strcmp(type, "v") == 0;
        case EVObject: return type[0] == '@' && type[1] != '?';
        case EVBlock: return strcmp(type, "@?") == 0;
        case EVBool: return strcmp(type, "B") == 0 || strcmp(type, "c") == 0;
        case EVUnsigned: return strcmp(type, @encode(NSUInteger)) == 0;
        case EVInteger: return strcmp(type, @encode(NSUInteger)) == 0 || strcmp(type, @encode(NSInteger)) == 0;
        case EVRect: return strcmp(type, @encode(CGRect)) == 0;
        case EVGrid: {
            // Names differ across SpringBoard releases; the two ushort fields
            // and their layout must still match exactly. Size alone is unsafe.
            const char *fields = type[0] == '{' ? strchr(type, '=') : NULL;
            return fields && strcmp(fields + 1, "SS}") == 0;
        }
    }
    return NO;
}

static inline BOOL EVMethodMatches(Class cls, SEL selector, BOOL classMethod,
                                   EVType result, const EVType *args, NSUInteger count) {
    if (!cls || !selector) return NO;
    Method method = classMethod ? class_getClassMethod(cls, selector)
                                : class_getInstanceMethod(cls, selector);
    if (!method || method_getNumberOfArguments(method) != count + 2) return NO;
    @try {
        NSMethodSignature *signature = [NSMethodSignature signatureWithObjCTypes:method_getTypeEncoding(method)];
        if (!EVTypeMatches(signature.methodReturnType, result)) return NO;
        for (NSUInteger i = 0; i < count; i++) {
            if (!EVTypeMatches([signature getArgumentTypeAtIndex:i + 2], args[i])) return NO;
        }
        return YES;
    } @catch (NSException *exception) {
        return NO;
    }
}
#endif
