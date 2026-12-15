#include <stdio.h>
#include <string.h>
#include <CoreFoundation/CoreFoundation.h>
typedef struct __IOHIDEventSystemClient *IOHIDEventSystemClientRef;
typedef struct __IOHIDServiceClient *IOHIDServiceClientRef;
typedef struct __IOHIDEvent *IOHIDEventRef;
extern IOHIDEventSystemClientRef IOHIDEventSystemClientCreate(CFAllocatorRef);
extern int IOHIDEventSystemClientSetMatching(IOHIDEventSystemClientRef, CFDictionaryRef);
extern CFArrayRef IOHIDEventSystemClientCopyServices(IOHIDEventSystemClientRef);
extern CFTypeRef IOHIDServiceClientCopyProperty(IOHIDServiceClientRef, CFStringRef);
extern IOHIDEventRef IOHIDServiceClientCopyEvent(IOHIDServiceClientRef, int64_t, int32_t, int64_t);
extern double IOHIDEventGetFloatValue(IOHIDEventRef, int32_t);
int main(int argc, char **argv) {
  int verbose = argc > 1;
  int page = 0xff00, usage = 5;
  CFNumberRef p = CFNumberCreate(NULL, kCFNumberIntType, &page), u = CFNumberCreate(NULL, kCFNumberIntType, &usage);
  const void *k[] = {CFSTR("PrimaryUsagePage"), CFSTR("PrimaryUsage")}, *v[] = {p, u};
  CFDictionaryRef m = CFDictionaryCreate(NULL, k, v, 2, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
  IOHIDEventSystemClientRef c = IOHIDEventSystemClientCreate(kCFAllocatorDefault);
  IOHIDEventSystemClientSetMatching(c, m);
  CFArrayRef s = IOHIDEventSystemClientCopyServices(c);
  if (!s) { printf("no sensors\n"); return 1; }
  double cpu_max = -1, cpu_sum = 0, all_max = -1; int cpu_n = 0;
  for (CFIndex i = 0; i < CFArrayGetCount(s); i++) {
    IOHIDServiceClientRef sc = (IOHIDServiceClientRef)CFArrayGetValueAtIndex(s, i);
    CFStringRef name = IOHIDServiceClientCopyProperty(sc, CFSTR("Product"));
    IOHIDEventRef e = IOHIDServiceClientCopyEvent(sc, 15, 0, 0);
    if (!name || !e) continue;
    double t = IOHIDEventGetFloatValue(e, 15 << 16);
    char buf[128]; CFStringGetCString(name, buf, sizeof buf, kCFStringEncodingUTF8);
    if (t > 0 && t < 150) {
      if (verbose) printf("%s %.1f\n", buf, t);
      if (t > all_max) all_max = t;
      if (strstr(buf, "tdie") || strstr(buf, "PMU tdev") || strstr(buf, "SOC")) { cpu_sum += t; cpu_n++; if (t > cpu_max) cpu_max = t; }
    }
  }
  printf("soc_max=%.1f soc_avg=%.1f all_max=%.1f n=%d\n", cpu_max, cpu_n ? cpu_sum / cpu_n : -1, all_max, cpu_n);
  return 0;
}
