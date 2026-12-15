#define _GNU_SOURCE
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/sysinfo.h>
#include <sys/syscall.h>
#include <unistd.h>

const char *g_getenv(const char *variable) {
    if (!variable || strcmp(variable, "GST_V4L2_USE_LIBV4L2") == 0) {
        return NULL;
    }
    return getenv(variable);
}

int sysinfo(struct sysinfo *info) {
    int rc = (int)syscall(SYS_sysinfo, info);
    if (rc == 0 && info != NULL) {
        FILE *f = fopen("/proc/meminfo", "r");
        if (f) {
            char line[128];
            while (fgets(line, sizeof(line), f)) {
                unsigned long avail_kb = 0;
                if (sscanf(line, "MemAvailable: %lu kB", &avail_kb) == 1) {
                    unsigned long unit = info->mem_unit ? info->mem_unit : 1;
                    unsigned long avail_units = (avail_kb * 1024UL) / unit;
                    if (avail_units > info->freeram) {
                        info->freeram = avail_units;
                    }
                    break;
                }
            }
            fclose(f);
        }
    }
    return rc;
}
