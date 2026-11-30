#define _POSIX_C_SOURCE 200809L

#include <limits.h>
#include <stdio.h>
#include <string.h>
#include <unistd.h>

int main(void) {
    char script[PATH_MAX];
    ssize_t length = readlink("/proc/self/exe", script, sizeof(script) - sizeof(".sh"));
    if (length < 0 || (size_t)length >= sizeof(script) - sizeof(".sh")) {
        fputs("Cannot locate the SuperTux launcher.\n", stderr);
        return 1;
    }
    memcpy(script + length, ".sh", sizeof(".sh"));
    execl("/bin/sh", "sh", script, (char *)NULL);
    perror(script);
    return 1;
}
