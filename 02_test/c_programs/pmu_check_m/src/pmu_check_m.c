/* pmu_check_m.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define MCOUNTINHIBIT   0x320
#define MCYCLECFG       0x321
#define MINSTRETCFG     0x322
#define MCYCLECFGH      0x721
#define MINSTRETCFGH    0x722
#define SCOUNTOVF       0xDA0
#define MIDELEG         0x303

#define EV_CYCLE        0x01
#define EV_INSTRET      0x02
#define EV_ALU          0x03
#define EV_LOAD         0x04
#define EV_STORE        0x05
#define EV_ATOMIC       0x06
#define EV_BRANCH       0x07
#define EV_JUMP         0x08
#define EV_MISPREDICT   0x09
#define EV_MUL          0x0A
#define EV_DIV          0x0B
#define EV_FPU          0x0C
#define EV_CSR          0x0D
#define EV_EXCEPTION    0x0E
#define EV_INTERRUPT    0x0F
#define EV_FETCH_EMPTY  0x10
#define EV_ISSUE_STALL  0x11
#define EV_ITLB_MISS    0x13
#define EV_DTLB_MISS    0x14
#define EV_PTW_ACCESS   0x15
#define EV_ICACHE_MISS  0x16
#define EV_DCACHE_MISS  0x17
#define EV_DCACHE_WB    0x18
#define EV_UNCACHED     0x19
#define EV_IMEM_REQ     0x1A
#define EV_DMEM_REQ     0x1B
#define EV_NUM          0x1C

#define EVH_OF          (1u << 31)
#define EVH_MINH        (1u << 30)
#define EVH_SINH        (1u << 29)
#define EVH_UINH        (1u << 28)

#define MIP_LCOFI       (1u << 13)
#define NUM_CNT         8u
#define HPM_MASK        (((1u << NUM_CNT) - 1u) << 3)

#define STR_(x)         #x
#define XSTR(x)         STR_(x)
#define CSRR(n)        ({ uint32_t __v; __asm__ volatile ("csrr %0, " XSTR(n) : "=r"(__v)); __v; })
#define CSRW(n, v)      __asm__ volatile ("csrw " XSTR(n) ", %0" :: "r"((uint32_t)(v)) : "memory")

#define FOR_EACH_CNT(X) X(3) X(4) X(5) X(6) X(7) X(8) X(9) X(10)

static void evt_write(unsigned n, uint32_t id, uint32_t flags)
{
    switch (n) {
#define C(i) case i: CSRW(0x320 + i, id); CSRW(0x720 + i, flags); break;
    FOR_EACH_CNT(C)
#undef C
    default: break;
    }
}

static uint32_t evt_read(unsigned n)
{
    switch (n) {
#define C(i) case i: return CSRR(0x320 + i);
    FOR_EACH_CNT(C)
#undef C
    default: return 0xDEADu;
    }
}

static uint32_t evth_read(unsigned n)
{
    switch (n) {
#define C(i) case i: return CSRR(0x720 + i);
    FOR_EACH_CNT(C)
#undef C
    default: return 0xDEADu;
    }
}

static void cnt_write(unsigned n, uint64_t v)
{
    switch (n) {
#define C(i) case i: CSRW(0xB00 + i, 0u); CSRW(0xB80 + i, (uint32_t)(v >> 32)); CSRW(0xB00 + i, (uint32_t)v); break;
    FOR_EACH_CNT(C)
#undef C
    default: break;
    }
}

static uint64_t cnt_read(unsigned n)
{
    uint32_t lo = 0, hi = 0;
    switch (n) {
#define C(i) case i: hi = CSRR(0xB80 + i); lo = CSRR(0xB00 + i); break;
    FOR_EACH_CNT(C)
#undef C
    default: break;
    }
    return ((uint64_t)hi << 32) | lo;
}

static uint64_t rd_mcycle(void)   { uint32_t h = CSRR(0xB80), l = CSRR(0xB00); return ((uint64_t)h << 32) | l; }
static uint64_t rd_minstret(void) { uint32_t h = CSRR(0xB82), l = CSRR(0xB02); return ((uint64_t)h << 32) | l; }

static void pmu_setup(const uint32_t ev[NUM_CNT], uint32_t flags)
{
    CSRW(MCOUNTINHIBIT, 0xFFFFFFFFu);
    for (unsigned i = 0; i < NUM_CNT; i++) {
        evt_write(3 + i, ev[i], flags);
        cnt_write(3 + i, 0);
    }
    CSRW(0xB00, 0); CSRW(0xB80, 0);
    CSRW(0xB02, 0); CSRW(0xB82, 0);
}

static void pmu_collect(uint64_t out[NUM_CNT])
{
    for (unsigned i = 0; i < NUM_CNT; i++) out[i] = cnt_read(3 + i);
}

volatile uint32_t g_m_traps, g_m_cause, g_m_lcofi, g_m_illegal, g_m_ecalls;
volatile uint32_t g_lcofi_evh, g_lcofi_mip;

void m_trap_handler(void) __attribute__((interrupt("machine"), aligned(4)));
void m_trap_handler(void)
{
    uint32_t cause = CSR_READ(mcause);
    g_m_traps++;
    g_m_cause = cause;
    if (cause == 0x8000000Du) {
        g_m_lcofi++;
        g_lcofi_evh = CSRR(0x723);
        g_lcofi_mip = CSR_READ(mip) & MIP_LCOFI;
        CSRW(MCOUNTINHIBIT, 0xFFFFFFFFu);
        CSR_CLEAR(mip, MIP_LCOFI);
        return;
    }
    uint32_t epc = CSR_READ(mepc);
    uint16_t lo  = *(volatile uint16_t *)(uintptr_t)epc;
    if (cause == 2u) g_m_illegal++;
    if (cause == 11u) g_m_ecalls++;
    CSR_WRITE(mepc, epc + (((lo & 0x3u) == 0x3u) ? 4u : 2u));
}

#define LOOP_N  200u
static volatile uint32_t g_buf[64];

static void loop_mix(void)
{
    __asm__ volatile (
        "mv    t0, %0\n\t"
        "mv    t2, %1\n\t"
        "li    t3, -1\n\t"
        "csrw  0x320, zero\n\t"
        "1:\n\t"
        "lw    t1, 0(t2)\n\t"
        "sw    t1, 4(t2)\n\t"
        "addi  t0, t0, -1\n\t"
        "bnez  t0, 1b\n\t"
        "csrw  0x320, t3\n\t"
        : : "r"(LOOP_N), "r"(&g_buf[0]) : "t0", "t1", "t2", "t3", "memory");
}

static void loop_muldiv_jump(void)
{
    __asm__ volatile (
        "mv    t0, %0\n\t"
        "li    t1, 7\n\t"
        "li    t2, 3\n\t"
        "li    t3, -1\n\t"
        "csrw  0x320, zero\n\t"
        "1:\n\t"
        "mul   t4, t1, t2\n\t"
        "div   t5, t4, t2\n\t"
        "jal   ra, 2f\n\t"
        "addi  t0, t0, -1\n\t"
        "bnez  t0, 1b\n\t"
        "j     3f\n\t"
        "2:\n\t"
        "ret\n\t"
        "3:\n\t"
        "csrw  0x320, t3\n\t"
        : : "r"(LOOP_N) : "t0", "t1", "t2", "t3", "t4", "t5", "ra", "memory");
}

#define BIG_WORDS   (32768u / 4u)
static volatile uint32_t g_big_a[BIG_WORDS] __attribute__((aligned(64)));
static volatile uint32_t g_big_b[BIG_WORDS] __attribute__((aligned(64)));

static void loop_cache(void)
{

    __asm__ volatile (
        "mv    t0, %0\n\t"
        "mv    t2, %1\n\t"
        "li    t3, -1\n\t"
        "csrw  0x320, zero\n\t"
        "1:\n\t"
        "sw    t0, 0(t2)\n\t"
        "addi  t2, t2, 16\n\t"
        "addi  t0, t0, -1\n\t"
        "bnez  t0, 1b\n\t"
        "mv    t0, %0\n\t"
        "mv    t2, %2\n\t"
        "2:\n\t"
        "lw    t1, 0(t2)\n\t"
        "addi  t2, t2, 16\n\t"
        "addi  t0, t0, -1\n\t"
        "bnez  t0, 2b\n\t"
        "csrw  0x320, t3\n\t"
        : : "r"(BIG_WORDS / 4u), "r"(&g_big_a[0]), "r"(&g_big_b[0]) : "t0", "t1", "t2", "t3", "memory");
}

static void loop_uncached(void)
{
    __asm__ volatile (
        "mv    t0, %0\n\t"
        "mv    t2, %1\n\t"
        "li    t3, -1\n\t"
        "csrw  0x320, zero\n\t"
        "1:\n\t"
        "lw    t1, 0(t2)\n\t"
        "addi  t0, t0, -1\n\t"
        "bnez  t0, 1b\n\t"
        "csrw  0x320, t3\n\t"
        : : "r"(LOOP_N), "r"(UART0_BASE_ADDR + 0x018u) : "t0", "t1", "t2", "t3", "memory");
}

static int in_range(const char *what, uint64_t got, uint64_t lo, uint64_t hi)
{
    int ok = (got >= lo) && (got <= hi);
    bkf_check_u32(what, ok ? 1u : 0u, 1u);
    if (!ok) bkf_printf("      got %llu, expected %llu .. %llu\n", (unsigned long long)got,
                         (unsigned long long)lo, (unsigned long long)hi);
    return ok;
}

#ifdef NEG_CONTROL
#define NEG_ADD 1u
#else
#define NEG_ADD 0u
#endif

int main(void)
{
    uint64_t r[NUM_CNT];

    bkf_printf("\n  pmu_check_m : Zihpm, Machine mode only, %u counters\n", NUM_CNT);

    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&m_trap_handler);

    CSRW(MCOUNTINHIBIT, 0xFFFFFFFFu);
    bkf_check_u32("mcountinhibit: CY, IR and the 8 counters", CSRR(MCOUNTINHIBIT), (0x5u | HPM_MASK) + NEG_ADD);
    evt_write(3, 0xFFu, 0);
    bkf_check_u32("mhpmevent3: an unknown event ID reads back 0 (WARL)", evt_read(3), 0u);
    evt_write(3, EV_DMEM_REQ, 0);
    bkf_check_u32("mhpmevent3: a known event ID reads back", evt_read(3), EV_DMEM_REQ);
    evt_write(3, 0, 0);
    cnt_write(4, 0x123456789ABCDEF0ull);
    bkf_check_u64("mhpmcounter4 / 4h: 64-bit write and read back", cnt_read(4), 0x123456789ABCDEF0ull);
    CSRW(0xB0B, 0x55u); CSRW(0x32B, EV_CYCLE);
    bkf_check_u32("mhpmcounter11 (absent) reads zero", CSRR(0xB0B) | CSRR(0x32B), 0u);
    bkf_check_u32("mhpmcounter31 (absent) reads zero", CSRR(0xB1F) | CSRR(0xB9F), 0u);
    CSR_SET(mie, MIP_LCOFI);
    bkf_check_u32("mie.LCOFIE writable", CSR_READ(mie) & MIP_LCOFI, MIP_LCOFI);
    CSR_CLEAR(mie, MIP_LCOFI);
    CSR_SET(mip, MIP_LCOFI);
    bkf_check_u32("mip.LCOFIP writable by software", CSR_READ(mip) & MIP_LCOFI, MIP_LCOFI);
    CSR_CLEAR(mip, MIP_LCOFI);
    bkf_check_u32("mip.LCOFIP cleared by software", CSR_READ(mip) & MIP_LCOFI, 0u);

    {
        const uint32_t ev[NUM_CNT] = { EV_INSTRET, EV_LOAD, EV_STORE, EV_BRANCH,
                                       EV_ALU, EV_CYCLE, EV_MISPREDICT, EV_JUMP };
        pmu_setup(ev, 0);
        loop_mix();
        pmu_collect(r);
        uint64_t ir = rd_minstret(), cy = rd_mcycle();
        bkf_check_u64("loop: instret event == minstret over the same window", r[0], ir);
        in_range      ("loop: minstret = 4 per iteration (+ window edges)", ir, 4u * LOOP_N, 4u * LOOP_N + 2u);
        bkf_check_u64("loop: loads", r[1], LOOP_N);
        bkf_check_u64("loop: stores", r[2], LOOP_N);
        bkf_check_u64("loop: conditional branches", r[3], LOOP_N);
        bkf_check_u64("loop: ALU instructions", r[4], LOOP_N);
        bkf_check_u64("loop: cycle event == mcycle over the same window", r[5], cy);
        in_range      ("loop: mispredictions (at least the loop exit)", r[6], 1u, LOOP_N / 4u);
        bkf_check_u64("loop: no jumps", r[7], 0u);
        bkf_printf("      loop: %llu instructions in %llu cycles\n", (unsigned long long)ir, (unsigned long long)cy);
    }
    {
        const uint32_t ev[NUM_CNT] = { EV_MUL, EV_DIV, EV_JUMP, EV_BRANCH,
                                       EV_INSTRET, EV_EXCEPTION, EV_CSR, EV_ISSUE_STALL };
        pmu_setup(ev, 0);
        loop_muldiv_jump();
        pmu_collect(r);
        bkf_check_u64("mul/div/call loop: multiplies", r[0], LOOP_N);
        bkf_check_u64("mul/div/call loop: divides", r[1], LOOP_N);
        bkf_check_u64("mul/div/call loop: jumps (jal + ret per iteration, one j)", r[2], 2u * LOOP_N + 1u);
        bkf_check_u64("mul/div/call loop: conditional branches", r[3], LOOP_N);
        bkf_check_u64("mul/div/call loop: instret event == minstret", r[4], rd_minstret());
        bkf_check_u64("mul/div/call loop: no exceptions", r[5], 0u);
        in_range      ("mul/div/call loop: CSR instructions are only the window edges", r[6], 0u, 2u);
        in_range      ("mul/div/call loop: the divide stalls its consumer", r[7], 1u, 1000000u);
    }
    {
        const uint32_t ev[NUM_CNT] = { EV_EXCEPTION, EV_CSR, EV_INTERRUPT, EV_INSTRET,
                                       EV_FETCH_EMPTY, EV_IMEM_REQ, EV_DMEM_REQ, EV_ATOMIC };
        pmu_setup(ev, 0);
        g_m_ecalls = 0;
        CSRW(MCOUNTINHIBIT, 0);
        for (unsigned i = 0; i < 10; i++) __asm__ volatile ("ecall" ::: "memory");
        {
            uint32_t tmp;
            __asm__ volatile ("amoadd.w %0, %1, (%2)" : "=r"(tmp) : "r"(1u), "r"(&g_buf[8]) : "memory");
            __asm__ volatile ("amoswap.w %0, %1, (%2)" : "=r"(tmp) : "r"(1u), "r"(&g_buf[8]) : "memory");
        }
        CSRW(MCOUNTINHIBIT, 0xFFFFFFFFu);
        pmu_collect(r);
        bkf_check_u32("ecall handler ran 10 times", g_m_ecalls, 10u);
        bkf_check_u64("exceptions taken: the 10 ecalls", r[0], 10u);
        in_range      ("CSR instructions: at least 3 per handler run", r[1], 30u, 400u);
        bkf_check_u64("no interrupts", r[2], 0u);
        in_range      ("fetch-empty cycles after each trap redirect", r[4], 10u, 100000u);
        in_range      ("instruction fetch requests", r[5], 10u, 1000000u);
        in_range      ("data requests", r[6], 10u, 1000000u);
        bkf_check_u64("atomics: amoadd + amoswap", r[7], 2u);
    }

    {
        const uint32_t ev[NUM_CNT] = { EV_DCACHE_MISS, EV_DCACHE_WB, EV_UNCACHED, EV_ICACHE_MISS,
                                       EV_DMEM_REQ, EV_LOAD, EV_STORE, EV_ITLB_MISS };
        pmu_setup(ev, 0);
        loop_cache();
        pmu_collect(r);

        in_range("D-cache: one refill per line", r[0], 2u * (BIG_WORDS / 4u) - 528u, 2u * (BIG_WORDS / 4u) + 16u);
        in_range("D-cache: the dirty lines of a are written back", r[1], (BIG_WORDS / 4u) - 528u, BIG_WORDS / 4u + 528u);
        bkf_check_u64("D-cache loop: no uncached accesses", r[2], 0u);
        bkf_check_u64("D-cache loop: loads", r[5], BIG_WORDS / 4u);
        bkf_check_u64("D-cache loop: stores", r[6], BIG_WORDS / 4u);
        in_range      ("D-cache loop: every load / store reached the D-cache", r[4], BIG_WORDS / 2u, BIG_WORDS / 2u + 4u);
        bkf_check_u64("bare mode: no page walks", r[7], 0u);
        bkf_printf("      D-cache: %llu refills, %llu write backs; I-cache: %llu refills\n",
                    (unsigned long long)r[0], (unsigned long long)r[1], (unsigned long long)r[3]);

        pmu_setup(ev, 0);
        loop_uncached();
        pmu_collect(r);
        bkf_check_u64("uncached UART reads", r[2], LOOP_N);
        bkf_check_u64("uncached loop: no D-cache refills", r[0], 0u);
    }

    {
        const uint32_t ev[NUM_CNT] = { EV_INSTRET, EV_INSTRET, EV_LOAD, EV_LOAD,
                                       EV_NUM, EV_NUM, EV_NUM, EV_NUM };
        pmu_setup(ev, 0);
        evt_write(4, EV_INSTRET, EVH_MINH);
        evt_write(6, EV_LOAD,    EVH_MINH);
        loop_mix();
        pmu_collect(r);
        bkf_check_u64("MINH counter (instret) stays zero in Machine mode", r[1], 0u);
        bkf_check_u64("MINH counter (load) stays zero in Machine mode", r[3], 0u);
        bkf_check_u64("the unfiltered load counter counted the loop", r[2], LOOP_N);

        pmu_setup(ev, 0);
        CSRW(MCOUNTINHIBIT, ~(1u << 3));
        for (volatile unsigned i = 0; i < 50; i++) { g_buf[1] = g_buf[0] + i; }
        CSRW(MCOUNTINHIBIT, 0xFFFFFFFFu);
        pmu_collect(r);
        in_range      ("only the enabled counter counted (instret, counter 3)", r[0], 100u, 100000u);
        bkf_check_u64("an inhibited counter did not move (counter 4)", r[1], 0u);
        bkf_check_u64("an inhibited counter did not move (counter 5)", r[2], 0u);

        pmu_setup(ev, 0);
        uint32_t a = CSRR(0xB00);
        CSRW(MCOUNTINHIBIT, 0xFFFFFFFBu);
        CSRW(MCYCLECFGH, EVH_MINH);
        for (volatile unsigned i = 0; i < 10; i++) { }
        uint32_t b = CSRR(0xB00);
        CSRW(MCYCLECFGH, 0);
        CSRW(MCOUNTINHIBIT, 0xFFFFFFFFu);
        bkf_check_u32("mcyclecfg.MINH: mcycle does not move in Machine mode", b - a, 0u);
    }

    {
        const uint32_t ev[NUM_CNT] = { EV_CYCLE, EV_NUM, EV_NUM, EV_NUM, EV_NUM, EV_NUM, EV_NUM, EV_NUM };
        pmu_setup(ev, 0);
        cnt_write(3, 0xFFFFFFFFFFFFFF00ull);
        g_m_lcofi = 0;
        CSR_SET(mie, MIP_LCOFI);
        CSR_SET(mstatus, 1u << 3);
        CSRW(MCOUNTINHIBIT, 0);
        for (volatile unsigned i = 0; i < 400 && g_m_lcofi == 0; i++) { }
        CSR_CLEAR(mstatus, 1u << 3);
        bkf_check_u32("overflow raised exactly one LCOFI in Machine mode", g_m_lcofi, 1u);
        bkf_check_u32("mcause was interrupt 13", g_m_cause, 0x8000000Du);
        bkf_check_u32("mip.LCOFIP was pending in the handler", g_lcofi_mip, MIP_LCOFI);
        bkf_check_u32("mhpmevent3h.OF was set", g_lcofi_evh & EVH_OF, EVH_OF);
        in_range      ("the counter wrapped to a small value", cnt_read(3), 1u, 4000u);

        cnt_write(3, 0xFFFFFFFFFFFFFF00ull);
        g_m_lcofi = 0;
        CSR_SET(mstatus, 1u << 3);
        CSRW(MCOUNTINHIBIT, 0);
        for (volatile unsigned i = 0; i < 400; i++) { }
        CSRW(MCOUNTINHIBIT, 0xFFFFFFFFu);
        CSR_CLEAR(mstatus, 1u << 3);
        bkf_check_u32("a wrap with OF already set raises no LCOFI", g_m_lcofi, 0u);
        bkf_check_u32("... and leaves mip.LCOFIP clear", CSR_READ(mip) & MIP_LCOFI, 0u);
        evt_write(3, EV_CYCLE, 0);
        bkf_check_u32("mhpmevent3h.OF cleared by the write", evth_read(3) & EVH_OF, 0u);
        evt_write(3, 0, 0);
        CSR_CLEAR(mie, MIP_LCOFI);
    }

    {
        const uint32_t ev[NUM_CNT] = { EV_INSTRET, EV_ISSUE_STALL, EV_CYCLE, EV_NUM,
                                       EV_NUM, EV_NUM, EV_NUM, EV_NUM };
        pmu_setup(ev, 0);
        loop_mix();
        loop_muldiv_jump();
        pmu_collect(r);
        in_range("a window of work retires at most 1 instruction per cycle", r[0], 1u, r[2]);
        in_range("issue stalls never exceed the cycles", r[1], 0u, r[2]);
        bkf_printf("      %llu instructions in %llu cycles\n",
                    (unsigned long long)r[0], (unsigned long long)r[2]);
    }

    return bkf_summary("pmu_check_m");
}
