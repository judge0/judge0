#include <stdio.h>
#include <string.h>

int main(void) {
    char name[256] = "world";
    if (fgets(name, sizeof(name), stdin)) {
        name[strcspn(name, "\r\n")] = '\0';
    }
    printf("hello, %s\n", name);
    return 0;
}
