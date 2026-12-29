#import <Foundation/Foundation.h>
#include <stdio.h>

int main(void) {
    @autoreleasepool {
        char input[256];
        NSString *name = @"world";
        if (fgets(input, sizeof(input), stdin)) {
            name = [[NSString stringWithUTF8String:input]
                stringByTrimmingCharactersInSet:[NSCharacterSet newlineCharacterSet]];
        }
        printf("hello, %s\n", [name UTF8String]);
    }
    return 0;
}
