/* dev_error_ops.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define ERR_DEV                     0x1000FF00u
#define RAM_WORD                    0x80300000u
#define MARK                        0x5A5A1234u

#define CAUSE_LOAD_ACCESS_FAULT     5u
#define CAUSE_STORE_ACCESS_FAULT    7u

#define HANDLER_LEN                 20u

volatile uint32_t g_area[8];

void trap_handler(void) __attribute__((naked, aligned(4)));

void trap_handler(void)
{
    __asm__ volatile (
        ".option push\n\t"
        ".option norvc\n\t"
        "csrrw t6, mscratch, t6\n\t"
        "sw    t0, 0(t6)\n\t"
        "sw    t1, 4(t6)\n\t"
        "csrr  t0, minstret\n\t"
        "sw    t0, 8(t6)\n\t"
        "csrr  t0, mcause\n\t"
        "sw    t0, 12(t6)\n\t"
        "csrr  t0, mepc\n\t"
        "sw    t0, 16(t6)\n\t"
        "csrr  t1, mtval\n\t"
        "sw    t1, 20(t6)\n\t"
        "lw    t1, 24(t6)\n\t"
        "addi  t1, t1, 1\n\t"
        "sw    t1, 24(t6)\n\t"
        "addi  t0, t0, 4\n\t"
        "csrw  mepc, t0\n\t"
        "lw    t0, 0(t6)\n\t"
        "lw    t1, 4(t6)\n\t"
        "csrrw t6, mscratch, t6\n\t"
        "mret\n\t"
        ".option pop\n\t");
}

static void arm(void)
{
    for (int i = 0; i < 7; i++) g_area[i] = 0u;
    g_area[3] = 0xFFFFFFFFu;
}

#define PROBE(ACCESS, RD_CON, RD)                                 \
    __asm__ volatile (                                            \
        ".option push\n\t"                                        \
        ".option norvc\n\t"                                       \
        "la    %4, 1f\n\t"                                        \
        "csrr  %0, minstret\n\t"                                  \
        "1: " ACCESS "\n\t"                                             \
        "addi  %2, %2, 1\n\t"                                     \
        "csrr  %1, minstret\n\t"                                  \
        ".option pop\n\t"                                         \
        : "=&r" (m0), "=&r" (m1), "+&r" (cnt), RD_CON (RD), "=&r" (pc) \
        : "r" (addr), "r" (data)                                  \
        : "memory")

static uint32_t first_probe = 1u;

static void check_probe(const char *name, uint32_t pc, uint32_t m0, uint32_t m1, uint32_t cnt,
                        uint32_t rd_ok, uint32_t cause, uint32_t extra)
{
    uint32_t want_h  = 4u;
    uint32_t want_d  = 1u + HANDLER_LEN + 1u + extra;
#ifdef NEG_CONTROL
    if (first_probe) want_h = 5u;
#endif
    first_probe = 0u;
    bkf_printf("  %s\n", name);
    bkf_check_u32("  one trap",                       g_area[6], 1u);
    bkf_check_u32("  cause",                          g_area[3] & 0x1Fu, cause);
    bkf_check_u32("  mepc is the access",             g_area[4], pc);
    bkf_check_u32("  mtval is the address",           g_area[5], ERR_DEV);
    bkf_check_u32("  destination keeps its marker",   rd_ok, 1u);
    bkf_check_u32("  access not retired (handler)",   g_area[2] - m0, want_h);
    bkf_check_u32("  retired in the whole probe",     m1 - m0, want_d);
    bkf_check_u32("  next instruction ran once",      cnt, 1u);
}

int main(void)
{
    uint32_t m0, m1, cnt, rd, addr, data, pc;
    float    fd, fmark;
    uint32_t mark_bits = MARK;

    bkf_printf("\n  dev_error_ops : every load and store answered with a bus error\n");
    CSR_WRITE(mscratch, (uint32_t)(uintptr_t)g_area);
    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_handler);
    CSR_CLEAR(mstatus, 0x6000u);
    CSR_SET(mstatus, 0x2000u);
    __builtin_memcpy(&fmark, &mark_bits, 4);
    *(volatile uint32_t *)(uintptr_t)RAM_WORD = 0x12345678u;

    arm(); cnt = 0u; rd = MARK; addr = RAM_WORD; data = 0u;
    PROBE("lw    %3, 0(%5)", "+&r", rd);
    bkf_check_u32("calibration: RAM load, no trap",        g_area[6], 0u);
    bkf_check_u32("calibration: rd got the data",          rd, 0x12345678u);
    bkf_check_u32("calibration: a retired load counts",    m1 - m0, 3u);

    addr = ERR_DEV; data = 0x77u;

#define LOAD_CASE(NAME, INSN)                                                              \
    arm(); cnt = 0u; rd = MARK;                                                            \
    PROBE(INSN " %3, 0(%5)", "+&r", rd);                                                   \
    check_probe(NAME, pc, m0, m1, cnt, (rd == MARK), CAUSE_LOAD_ACCESS_FAULT, 0u)

    LOAD_CASE("LW",  "lw ");
    LOAD_CASE("LH",  "lh ");
    LOAD_CASE("LB",  "lb ");
    LOAD_CASE("LBU", "lbu");
    LOAD_CASE("LHU", "lhu");

#define STORE_CASE(NAME, INSN)                                                             \
    arm(); cnt = 0u; rd = MARK;                                                            \
    PROBE(INSN " %6, 0(%5)", "+&r", rd);                                                   \
    check_probe(NAME, pc, m0, m1, cnt, (rd == MARK), CAUSE_STORE_ACCESS_FAULT, 0u)

    STORE_CASE("SW", "sw ");
    STORE_CASE("SH", "sh ");
    STORE_CASE("SB", "sb ");

    arm(); cnt = 0u; fd = fmark;
    PROBE("flw   %3, 0(%5)", "+&f", fd);
    check_probe("FLW", pc, m0, m1, cnt, (__builtin_memcmp(&fd, &mark_bits, 4) == 0), CAUSE_LOAD_ACCESS_FAULT, 0u);
    arm(); cnt = 0u; fd = fmark;
    PROBE("fsw   %3, 0(%5)", "+&f", fd);
    check_probe("FSW", pc, m0, m1, cnt, (__builtin_memcmp(&fd, &mark_bits, 4) == 0), CAUSE_STORE_ACCESS_FAULT, 0u);

    arm(); cnt = 0u; rd = MARK;
    PROBE("amoadd.w %3, %6, (%5)", "+&r", rd);
    check_probe("AMOADD.W", pc, m0, m1, cnt, (rd == MARK), CAUSE_STORE_ACCESS_FAULT, 0u);
    arm(); cnt = 0u; rd = MARK;
    PROBE("amoswap.w %3, %6, (%5)", "+&r", rd);
    check_probe("AMOSWAP.W", pc, m0, m1, cnt, (rd == MARK), CAUSE_STORE_ACCESS_FAULT, 0u);
    arm(); cnt = 0u; rd = MARK;
    PROBE("lr.w  %3, (%5)", "+&r", rd);
    check_probe("LR.W", pc, m0, m1, cnt, (rd == MARK), CAUSE_LOAD_ACCESS_FAULT, 0u);

    cnt = 0u; rd = MARK;
    PROBE("sc.w  %3, %6, (%5)", "+&r", rd);
    bkf_printf("  SC.W after the failed LR.W\n");
    bkf_check_u32("  no new trap (still one)",        g_area[6], 1u);
    bkf_check_u32("  rd = 1 (store conditional failed)", rd, 1u);
    bkf_check_u32("  SC.W retired once",              m1 - m0, 3u);

    (void)fd; (void)pc;
    return bkf_summary("dev_error_ops");
}
