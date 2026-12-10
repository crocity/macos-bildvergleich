// Rueckfall: dyld-Cache mit Apples dsc_extractor.bundle (Xcode) auspacken. 10.12.2026.
#include <dlfcn.h>
#include <stdio.h>
typedef int (*extract_t)(const char*, const char*, void (^)(unsigned, unsigned));
int main(int c, char** v) {
    if (c < 4) { fprintf(stderr, "dsc <bundle> <cache> <ziel>\n"); return 2; }
    void* h = dlopen(v[1], RTLD_LAZY); if (!h) { fprintf(stderr, "dlopen: %s\n", dlerror()); return 3; }
    extract_t f = (extract_t)dlsym(h, "dyld_shared_cache_extract_dylibs_progress");
    if (!f) { fprintf(stderr, "dlsym fehlt\n"); return 4; }
    return f(v[2], v[3], ^(unsigned a, unsigned b) { if (a % 500 == 0) fprintf(stderr, "%u/%u\n", a, b); });
}
