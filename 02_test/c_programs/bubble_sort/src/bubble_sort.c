/* bubble_sort.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define N 192

static int32_t src [N];
static int32_t work[N];
static int32_t ref [N];

static int16_t w16[N];
static int8_t  w8 [N];

static uint32_t rng_state;

static uint32_t rng(void){
    uint32_t x = rng_state;
    x ^= x << 13;
    x ^= x >> 17;
    x ^= x << 5;
    rng_state = x;
    return x;
}

static void fill(void){
    uint32_t i;
    rng_state = 0xDEADBEEFu;
    for (i = 0u; i < N; i++) {

        src[i] = (int32_t)(rng() % 2000u) - 1000;
    }
    src[0]     =  2147483647;
    src[1]     = -2147483647 - 1;
    src[N - 1] =  0;
    src[N - 2] =  src[N - 3];
}

static void reset(void){
    uint32_t i;
    for (i = 0u; i < N; i++) work[i] = src[i];
}

static int is_sorted(const int32_t *a, uint32_t n){
    uint32_t i;
    for (i = 1u; i < n; i++) if (a[i - 1u] > a[i]) return 0;
    return 1;
}

static uint32_t sum_of(const int32_t *a, uint32_t n){
    uint32_t i, s = 0u;
    for (i = 0u; i < n; i++) s += (uint32_t)a[i];
    return s;
}

static uint32_t xor_of(const int32_t *a, uint32_t n){
    uint32_t i, x = 0u;
    for (i = 0u; i < n; i++) x ^= (uint32_t)a[i];
    return x;
}

static int same(const int32_t *a, const int32_t *b, uint32_t n){
    uint32_t i;
    for (i = 0u; i < n; i++) if (a[i] != b[i]) return 0;
    return 1;
}

static void bubble_sort(int32_t *a, uint32_t n){
    uint32_t i, j;
    int      swapped = 1;

    for (i = 0u; i + 1u < n && swapped; i++) {
        swapped = 0;
        for (j = 0u; j + 1u < n - i; j++) {
            if (a[j] > a[j + 1u]) {
                int32_t t = a[j];
                a[j] = a[j + 1u];
                a[j + 1u] = t;
                swapped = 1;
            }
        }
    }
}

static void insertion_sort(int32_t *a, uint32_t n){
    uint32_t i;
    for (i = 1u; i < n; i++) {
        int32_t  key = a[i];
        uint32_t j   = i;
        while (j > 0u && a[j - 1u] > key) { a[j] = a[j - 1u]; j--; }
        a[j] = key;
    }
}

static void selection_sort(int32_t *a, uint32_t n){
    uint32_t i, j;
    for (i = 0u; i + 1u < n; i++) {
        uint32_t m = i;
        for (j = i + 1u; j < n; j++) if (a[j] < a[m]) m = j;
        if (m != i) { int32_t t = a[i]; a[i] = a[m]; a[m] = t; }
    }
}

static const uint32_t ciura[] = { 701u, 301u, 132u, 57u, 23u, 10u, 4u, 1u };

static void shell_sort(int32_t *a, uint32_t n){
    uint32_t g;
    for (g = 0u; g < sizeof(ciura) / sizeof(ciura[0]); g++) {
        uint32_t gap = ciura[g], i;
        if (gap >= n) continue;
        for (i = gap; i < n; i++) {
            int32_t  key = a[i];
            uint32_t j   = i;
            while (j >= gap && a[j - gap] > key) { a[j] = a[j - gap]; j -= gap; }
            a[j] = key;
        }
    }
}

static void quick_sort(int32_t *a, int32_t lo, int32_t hi){
    while (lo < hi) {
        int32_t mid = lo + ((hi - lo) >> 1);
        int32_t p, i, j;

        if (a[mid] < a[lo])  { int32_t t = a[mid]; a[mid] = a[lo];  a[lo]  = t; }
        if (a[hi]  < a[lo])  { int32_t t = a[hi];  a[hi]  = a[lo];  a[lo]  = t; }
        if (a[hi]  < a[mid]) { int32_t t = a[hi];  a[hi]  = a[mid]; a[mid] = t; }
        p = a[mid];

        i = lo; j = hi;
        while (i <= j) {
            while (a[i] < p) i++;
            while (a[j] > p) j--;
            if (i <= j) {
                int32_t t = a[i]; a[i] = a[j]; a[j] = t;
                i++; j--;
            }
        }

        if (j - lo < hi - i) { quick_sort(a, lo, j); lo = i; }
        else                 { quick_sort(a, i, hi); hi = j; }
    }
}

static void insertion_sort16(int16_t *a, uint32_t n){
    uint32_t i;
    for (i = 1u; i < n; i++) {
        int16_t  key = a[i];
        uint32_t j   = i;
        while (j > 0u && a[j - 1u] > key) { a[j] = a[j - 1u]; j--; }
        a[j] = key;
    }
}

static void insertion_sort8(int8_t *a, uint32_t n){
    uint32_t i;
    for (i = 1u; i < n; i++) {
        int8_t   key = a[i];
        uint32_t j   = i;
        while (j > 0u && a[j - 1u] > key) { a[j] = a[j - 1u]; j--; }
        a[j] = key;
    }
}

static void show(const char *what, const int32_t *a){
    uint32_t i;
    bkf_printf("    %-10s", what);
    for (i = 0u; i < 8u; i++) bkf_printf(" %6d", a[i]);
    bkf_printf("  ...");
    for (i = N - 4u; i < N; i++) bkf_printf(" %6d", a[i]);
    bkf_printf("\n");
}

static int check_sort(const char *name, uint32_t sum0, uint32_t xor0){
    int ok = 1;

    if (!is_sorted(work, N))          { bkf_printf("    %s%s: NOT SORTED%s\n",
                                                    C_RED, name, C_RESET); ok = 0; }
    if (sum_of(work, N) != sum0)      { bkf_printf("    %s%s: sum changed 0x%08x -> 0x%08x%s\n",
                                                    C_RED, name, sum0, sum_of(work, N),
                                                    C_RESET); ok = 0; }
    if (xor_of(work, N) != xor0)      { bkf_printf("    %s%s: xor changed 0x%08x -> 0x%08x%s\n",
                                                    C_RED, name, xor0, xor_of(work, N),
                                                    C_RESET); ok = 0; }
    if (!same(work, ref, N))          { bkf_printf("    %s%s: differs from the reference%s\n",
                                                    C_RED, name, C_RESET); ok = 0; }

    bkf_checks++;
    if (ok) bkf_printf("  %s[ OK ]%s %s\n", C_GREEN, C_RESET, name);
    else    bkf_errors++;
    return ok;
}

int main(void){
    bkf_stamp_t t;
    uint32_t     sum0, xor0, i;

    bkf_banner("bubble_sort");

    fill();
    sum0 = sum_of(src, N);
    xor0 = xor_of(src, N);

    bkf_printf("  %u signed 32 bit values, sum 0x%08x, xor 0x%08x\n\n", (unsigned)N,
                sum0, xor0);
    show("unsorted", src);

    reset();
    bkf_tic(&t); insertion_sort(work, N); bkf_toc(&t);
    for (i = 0u; i < N; i++) ref[i] = work[i];
    show("sorted", ref);
    bkf_printf("\n");
    check_sort("insertion sort  ", sum0, xor0);
    bkf_report_time("insertion", &t);

    reset();
    bkf_tic(&t); bubble_sort(work, N); bkf_toc(&t);
    check_sort("bubble sort     ", sum0, xor0);
    bkf_report_time("bubble", &t);

    reset();
    bkf_tic(&t); selection_sort(work, N); bkf_toc(&t);
    check_sort("selection sort  ", sum0, xor0);
    bkf_report_time("selection", &t);

    reset();
    bkf_tic(&t); shell_sort(work, N); bkf_toc(&t);
    check_sort("shell sort      ", sum0, xor0);
    bkf_report_time("shell", &t);

    reset();
    bkf_tic(&t); quick_sort(work, 0, (int32_t)N - 1); bkf_toc(&t);
    check_sort("quicksort       ", sum0, xor0);
    bkf_report_time("quicksort", &t);

    {
        int32_t rev[N];
        int ok = 1;
        for (i = 0u; i < N; i++) rev[i] = ref[N - 1u - i];
        for (i = 0u; i < N; i++) work[i] = rev[i];
        quick_sort(work, 0, (int32_t)N - 1);
        if (!same(work, ref, N)) ok = 0;

        for (i = 0u; i < N; i++) work[i] = ref[i];
        quick_sort(work, 0, (int32_t)N - 1);
        if (!same(work, ref, N)) ok = 0;

        for (i = 0u; i < N; i++) work[i] = rev[i];
        bubble_sort(work, N);
        if (!same(work, ref, N)) ok = 0;

        bkf_check_u32("sorted and reversed input", (uint32_t)ok, 1u);
    }

    {
        int sorted16 = 1, sorted8 = 1;
        uint32_t s16 = 0u, s8 = 0u, r16 = 0u, r8 = 0u;

        rng_state = 0xC0FFEEu;
        for (i = 0u; i < N; i++) {
            w16[i] = (int16_t)(rng() & 0xFFFFu);
            w8 [i] = (int8_t) (rng() & 0xFFu);
            r16   += (uint32_t)(uint16_t)w16[i];
            r8    += (uint32_t)(uint8_t) w8 [i];
        }

        insertion_sort16(w16, N);
        insertion_sort8 (w8,  N);

        for (i = 1u; i < N; i++) {
            if (w16[i - 1u] > w16[i]) sorted16 = 0;
            if (w8 [i - 1u] > w8 [i]) sorted8  = 0;
        }
        for (i = 0u; i < N; i++) {
            s16 += (uint32_t)(uint16_t)w16[i];
            s8  += (uint32_t)(uint8_t) w8 [i];
        }

        bkf_check_u32("int16 sorted            ", (uint32_t)sorted16, 1u);
        bkf_check_u32("int16 multiset kept     ", s16, r16);
        bkf_check_u32("int8  sorted            ", (uint32_t)sorted8,  1u);
        bkf_check_u32("int8  multiset kept     ", s8,  r8);

        bkf_check_u32("int8  negatives first   ", (uint32_t)(w8[0] < 0), 1u);
        bkf_check_u32("int8  positives last    ", (uint32_t)(w8[N - 1] >= 0), 1u);
        bkf_check_u32("int16 negatives first   ", (uint32_t)(w16[0] < 0), 1u);
        bkf_check_u32("int16 positives last    ", (uint32_t)(w16[N - 1] >= 0), 1u);
    }

    return bkf_summary("bubble_sort");
}
