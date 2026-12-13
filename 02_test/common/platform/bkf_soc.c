/* bkf_soc.c : BK-Forge SoC test support */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define NO_LOOP_IDIOM __attribute__((optimize("no-tree-loop-distribute-patterns")))

NO_LOOP_IDIOM void *memcpy(void *dst, const void *src, size_t n){
    unsigned char       *d = (unsigned char *)dst;
    const unsigned char *s = (const unsigned char *)src;
    while (n--) *d++ = *s++;
    return dst;
}

NO_LOOP_IDIOM void *memset(void *dst, int c, size_t n){
    unsigned char *d = (unsigned char *)dst;
    while (n--) *d++ = (unsigned char)c;
    return dst;
}

NO_LOOP_IDIOM void *memmove(void *dst, const void *src, size_t n){
    unsigned char       *d = (unsigned char *)dst;
    const unsigned char *s = (const unsigned char *)src;

    if (d == s || n == 0u) return dst;

    if (d > s && d < s + n) {
        d += n;
        s += n;
        while (n--) *--d = *--s;
    }
    else {
        while (n--) *d++ = *s++;
    }
    return dst;
}

NO_LOOP_IDIOM int memcmp(const void *a, const void *b, size_t n){
    const unsigned char *x = (const unsigned char *)a;
    const unsigned char *y = (const unsigned char *)b;
    while (n--) {
        if (*x != *y) return (int)*x - (int)*y;
        x++; y++;
    }
    return 0;
}

NO_LOOP_IDIOM size_t strlen(const char *s){
    const char *p = s;
    while (*p) p++;
    return (size_t)(p - s);
}

NO_LOOP_IDIOM int strcmp(const char *a, const char *b){
    while (*a && (*a == *b)) { a++; b++; }
    return (int)(unsigned char)*a - (int)(unsigned char)*b;
}

uint64_t bkf_rd_cycle(void){
    uint32_t hi0, lo, hi1;
    do {
        hi0 = CSR_READ(mcycleh);
        lo  = CSR_READ(mcycle);
        hi1 = CSR_READ(mcycleh);
    } while (hi0 != hi1);
    return ((uint64_t)hi1 << 32) | (uint64_t)lo;
}

uint64_t bkf_rd_instret(void){
    uint32_t hi0, lo, hi1;
    do {
        hi0 = CSR_READ(minstreth);
        lo  = CSR_READ(minstret);
        hi1 = CSR_READ(minstreth);
    } while (hi0 != hi1);
    return ((uint64_t)hi1 << 32) | (uint64_t)lo;
}

void uart0_init(void){
    UART0_CR   = 0u;
    UART0_ICR  = 0xFFFFFFFFu;
    UART0_IMSC = 0u;
    UART0_IBRD = UART_IBRD;
    UART0_FBRD = UART_FBRD;
    UART0_LCRH = UART_LCRH_WLEN_8 | UART_LCRH_FEN;
    UART0_CR   = UART_CR_UARTEN | UART_CR_TXE | UART_CR_RXE;
}

void uart0_putc(char c){
    while (UART0_FR & UART_FR_TXFF) {   }
    UART0_DR = (uint32_t)(uint8_t)c;
}

void uart0_puts(const char *s){
    while (*s) uart0_putc(*s++);
}

void uart0_flush(void){
    while (!(UART0_FR & UART_FR_TXFE)) {   }
    while (  UART0_FR & UART_FR_BUSY ) {   }
}

static volatile uint32_t timer0_tick_hi = 0u;

void timer0_init(void){
    TIMER0_CR1   = 0u;
    TIMER0_CR2   = 0u;
    TIMER0_SMCR  = 0u;
    TIMER0_IMSC  = 0u;
    TIMER0_ICR   = 0xFFFFFFFFu;
    TIMER0_CCMR0 = 0u;
    TIMER0_CCMR1 = 0u;
    TIMER0_CCER  = 0u;
    TIMER0_PSC   = 0u;
    TIMER0_PSCF  = 0u;
    TIMER0_RCR   = 0u;
    TIMER0_ARR   = 0xFFFFFFFFu;
    TIMER0_EGR   = TIMER_EGR_UG;
    TIMER0_ICR   = 0xFFFFFFFFu;
    timer0_tick_hi = 0u;
    TIMER0_CR1   = TIMER_CR1_CEN;
}

uint64_t timer0_ticks(void){
    uint32_t lo, hi;

    for (;;) {
        if (TIMER0_RIS & TIMER_INT_OVF) {
            TIMER0_ICR = TIMER_INT_OVF;
            timer0_tick_hi++;
        }

        hi = timer0_tick_hi;
        lo = TIMER0_CNT;

        if (!(TIMER0_RIS & TIMER_INT_OVF)) break;
    }

    return ((uint64_t)hi << 32) | (uint64_t)lo;
}

void bkf_platform_init(void){
    uart0_init();
    timer0_init();
}

void bkf_halt(void){
    int i;

    for (i = 0; i < 4; i++) uart0_putc('\n');
    uart0_flush();

    *SIM_HALT_ADDR = SIM_HALT_MAGIC;

    for (;;) {   }
}

void bkf_tic(bkf_stamp_t *s){
    s->instret = bkf_rd_instret();
    s->cycles  = bkf_rd_cycle();
    s->ticks   = timer0_ticks();
}

void bkf_toc(bkf_stamp_t *s){
    uint64_t t = timer0_ticks();
    uint64_t c = bkf_rd_cycle();
    uint64_t i = bkf_rd_instret();

    s->ticks   = t - s->ticks;
    s->cycles  = c - s->cycles;
    s->instret = i - s->instret;
}

void bkf_report_time(const char *what, const bkf_stamp_t *d){
    uint64_t ns_per_tick_x1000 = (1000000000ull * 1000ull) / (uint64_t)CLOCK_FREQ_HZ;
    uint64_t ns_x1000          = d->ticks * ns_per_tick_x1000;
    uint64_t us                = ns_x1000 / 1000000ull;
    uint64_t us_frac           = (ns_x1000 / 1000ull) % 1000ull;

    uint64_t ipc_x1000 = (d->cycles != 0ull) ? (d->instret * 1000ull) / d->cycles : 0ull;

    bkf_printf("  %-24s  %10llu ticks  %10llu cycles  %10llu instr  "
                "IPC %llu.%03llu  %llu.%03llu us\n",
                what,
                (unsigned long long)d->ticks,
                (unsigned long long)d->cycles,
                (unsigned long long)d->instret,
                (unsigned long long)(ipc_x1000 / 1000ull),
                (unsigned long long)(ipc_x1000 % 1000ull),
                (unsigned long long)us,
                (unsigned long long)us_frac);
}

uint32_t bkf_checks = 0u;
uint32_t bkf_errors = 0u;

void bkf_banner(const char *test_name){
    bkf_printf("\n%s", C_CYAN);
    bkf_printf("==========================================================================\n");
    bkf_printf("  BK-Forge SoC test  -  %s\n", test_name);
    bkf_printf("  built %s %s with " BKF_ARCH_STR " " BKF_OPT_STR "\n", __DATE__, __TIME__);
    bkf_printf("==========================================================================%s\n\n",
                C_RESET);
}

static void check_pass(const char *what){
    bkf_checks++;
    bkf_printf("  %s[ OK ]%s %s\n", C_GREEN, C_RESET, what);
}

static void check_fail_u64(const char *what, uint64_t got, uint64_t exp){
    bkf_checks++;
    bkf_errors++;
    bkf_printf("  %s[FAIL]%s %s : got 0x%016llx  expected 0x%016llx\n",
                C_RED, C_RESET, what,
                (unsigned long long)got, (unsigned long long)exp);
}

int bkf_check_u32(const char *what, uint32_t got, uint32_t exp){
    if (got == exp) { check_pass(what); return 1; }
    bkf_checks++;
    bkf_errors++;
    bkf_printf("  %s[FAIL]%s %s : got 0x%08x (%u)  expected 0x%08x (%u)\n",
                C_RED, C_RESET, what, got, got, exp, exp);
    return 0;
}

int bkf_check_i32(const char *what, int32_t got, int32_t exp){
    if (got == exp) { check_pass(what); return 1; }
    bkf_checks++;
    bkf_errors++;
    bkf_printf("  %s[FAIL]%s %s : got %d  expected %d\n", C_RED, C_RESET, what, got, exp);
    return 0;
}

int bkf_check_u64(const char *what, uint64_t got, uint64_t exp){
    if (got == exp) { check_pass(what); return 1; }
    check_fail_u64(what, got, exp);
    return 0;
}

uint32_t bkf_f32_bits(float x){
    uint32_t b;
    memcpy(&b, &x, sizeof(b));
    return b;
}

uint64_t bkf_f64_bits(double x){
    uint64_t b;
    memcpy(&b, &x, sizeof(b));
    return b;
}

float bkf_bits_f32(uint32_t b){
    float x;
    memcpy(&x, &b, sizeof(x));
    return x;
}

double bkf_bits_f64(uint64_t b){
    double x;
    memcpy(&x, &b, sizeof(x));
    return x;
}

#if BKF_PRINTF_FLOAT

int bkf_check_f32_bits(const char *what, float got, uint32_t exp_bits){
    uint32_t got_bits = bkf_f32_bits(got);
    if (got_bits == exp_bits) { check_pass(what); return 1; }
    bkf_checks++;
    bkf_errors++;
    bkf_printf("  %s[FAIL]%s %s : got 0x%08x  expected 0x%08x\n",
                C_RED, C_RESET, what, got_bits, exp_bits);
    return 0;
}

int bkf_check_f64_bits(const char *what, double got, uint64_t exp_bits){
    uint64_t got_bits = bkf_f64_bits(got);
    if (got_bits == exp_bits) { check_pass(what); return 1; }
    check_fail_u64(what, got_bits, exp_bits);
    return 0;
}

int bkf_check_f32(const char *what, float got, float exp, float tol){
    float diff = got - exp;
    if (diff < 0.0f) diff = -diff;

    bkf_checks++;

    if (!(diff <= tol)) {
        bkf_errors++;
        bkf_printf("  %s[FAIL]%s %s : got %.9g (0x%08x)  expected %.9g  |err| > %.3g\n",
                    C_RED, C_RESET, what, (double)got, bkf_f32_bits(got),
                    (double)exp, (double)tol);
        return 0;
    }
    bkf_printf("  %s[ OK ]%s %s = %.9g\n", C_GREEN, C_RESET, what, (double)got);
    return 1;
}

int bkf_check_f64(const char *what, double got, double exp, double tol){
    double diff = got - exp;
    if (diff < 0.0) diff = -diff;

    bkf_checks++;
    if (!(diff <= tol)) {
        bkf_errors++;
        bkf_printf("  %s[FAIL]%s %s : got %.17g  expected %.17g  |err| > %.3g\n",
                    C_RED, C_RESET, what, got, exp, tol);
        return 0;
    }
    bkf_printf("  %s[ OK ]%s %s = %.17g\n", C_GREEN, C_RESET, what, got);
    return 1;
}

#endif

int bkf_summary(const char *test_name){
    bkf_printf("\n%s--------------------------------------------------------------------------%s\n",
                C_CYAN, C_RESET);
    if (bkf_errors == 0u) {
        bkf_printf("%s  %s : PASSED  -  %u checks, 0 errors%s\n",
                    C_GREEN, test_name, bkf_checks, C_RESET);
    }
    else {
        bkf_printf("%s  %s : FAILED  -  %u checks, %u ERRORS%s\n",
                    C_RED, test_name, bkf_checks, bkf_errors, C_RESET);
    }
    bkf_printf("%s--------------------------------------------------------------------------%s\n",
                C_CYAN, C_RESET);
    return (int)bkf_errors;
}
