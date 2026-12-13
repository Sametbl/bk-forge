/* core_csr.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define CLINT_MSIP          MMIO32(CLINT_BASE_ADDR + 0x0000u)
#define CLINT_MTIMECMP_LO   MMIO32(CLINT_BASE_ADDR + 0x4000u)
#define CLINT_MTIMECMP_HI   MMIO32(CLINT_BASE_ADDR + 0x4004u)
#define CLINT_MTIME_LO      MMIO32(CLINT_BASE_ADDR + 0xBFF8u)
#define CLINT_MTIME_HI      MMIO32(CLINT_BASE_ADDR + 0xBFFCu)
#define MIE_MSIE            (1u << 3)
#define LOG_MAX             16u

volatile uint32_t g_n;
volatile uint32_t g_cause[LOG_MAX];
volatile uint32_t g_mtval[LOG_MAX];
volatile uint32_t g_mepc[LOG_MAX];
volatile uint32_t g_where[LOG_MAX];

static inline void log_trap(uint32_t where)
{
    uint32_t cause = CSR_READ(mcause);
    uint32_t i = g_n;
    if (i < LOG_MAX) { g_cause[i] = cause; g_mtval[i] = CSR_READ(mtval); g_mepc[i] = CSR_READ(mepc); g_where[i] = where; }
    g_n = i + 1u;
    if (cause & 0x80000000u) {
        if ((cause & 0x1Fu) == 3u) CLINT_MSIP = 0u;
    }
    else CSR_WRITE(mepc, CSR_READ(mepc) + 4u);
}

void trap_default(void) __attribute__((interrupt("machine"), aligned(4)));
void trap_a(void)       __attribute__((interrupt("machine"), aligned(4)));
void trap_b(void)       __attribute__((interrupt("machine"), aligned(4)));
void vec_exc(void)      __attribute__((interrupt("machine"), aligned(4)));
void vec_msi(void)      __attribute__((interrupt("machine"), aligned(4)));
void vec_other(void)    __attribute__((interrupt("machine"), aligned(4)));
void trap_default(void) { log_trap(0u); }
void trap_a(void)       { log_trap(1u); }
void trap_b(void)       { log_trap(2u); }
void vec_exc(void)      { log_trap(10u); }
void vec_msi(void)      { log_trap(13u); }
void vec_other(void)    { log_trap(99u); }

__asm__ (
    ".section .text\n"
    ".balign 256\n"
    ".globl vec_table\n"
    "vec_table:\n"
    ".option push\n.option norvc\n"
    "j vec_exc\n j vec_other\n j vec_other\n j vec_msi\n"
    "j vec_other\n j vec_other\n j vec_other\n j vec_other\n"
    "j vec_other\n j vec_other\n j vec_other\n j vec_other\n"
    "j vec_other\n j vec_other\n j vec_other\n j vec_other\n"
    ".option pop\n"
);
extern char vec_table[];

static void reset_log(void)
{
    uint32_t i;
    g_n = 0u;
    for (i = 0u; i < LOG_MAX; i++) { g_cause[i] = 0xFFFFFFFFu; g_mtval[i] = 0xFFFFFFFFu; g_mepc[i] = 0u; g_where[i] = 0xFFFFu; }
}

volatile uint32_t r_mstatus, r_misa, r_mie, r_mip, r_mtvec, r_mscratch, r_mepc, r_mcause, r_mtval, r_inhibit, r_mhartid;
volatile uint32_t r_mvendorid, r_marchid, r_mimpid, r_mconfigptr, r_mcycle, r_minstret, r_mcycleh, r_minstreth, r_mstatush;
volatile uint32_t r_pmpcfg[4], r_pmpaddr[16];
volatile uint32_t r_inhibit_all;

#define RD_PMPADDR(n)  __asm__ volatile ("csrr %0, pmpaddr" #n : "=r"(r_pmpaddr[n]))
#define RD_PMPCFG(n)   __asm__ volatile ("csrr %0, pmpcfg" #n : "=r"(r_pmpcfg[n]))

static void snapshot_reset_state(void)
{
    r_mcycle = CSR_READ(mcycle); r_minstret = CSR_READ(minstret);
    r_mstatus = CSR_READ(mstatus); r_misa = CSR_READ(misa); r_mie = CSR_READ(mie); r_mip = CSR_READ(mip);
    r_mtvec = CSR_READ(mtvec); r_mscratch = CSR_READ(mscratch); r_mepc = CSR_READ(mepc); r_mcause = CSR_READ(mcause);
    r_mtval = CSR_READ(mtval); r_inhibit = CSR_READ(mcountinhibit); r_mhartid = CSR_READ(mhartid);
    r_mvendorid = CSR_READ(mvendorid); r_marchid = CSR_READ(marchid); r_mimpid = CSR_READ(mimpid);
    r_mconfigptr = CSR_READ(mconfigptr); r_mcycleh = CSR_READ(mcycleh); r_minstreth = CSR_READ(minstreth);
    r_mstatush = CSR_READ(mstatush);
    RD_PMPCFG(0); RD_PMPCFG(1); RD_PMPCFG(2); RD_PMPCFG(3);
    RD_PMPADDR(0); RD_PMPADDR(1); RD_PMPADDR(2); RD_PMPADDR(3); RD_PMPADDR(4); RD_PMPADDR(5); RD_PMPADDR(6); RD_PMPADDR(7);
    RD_PMPADDR(8); RD_PMPADDR(9); RD_PMPADDR(10); RD_PMPADDR(11); RD_PMPADDR(12); RD_PMPADDR(13); RD_PMPADDR(14); RD_PMPADDR(15);
}

#define NOP10 "nop\n nop\n nop\n nop\n nop\n nop\n nop\n nop\n nop\n nop\n"

static uint32_t delta_plain(void)
{
    uint32_t a, b;
    __asm__ volatile (".option push\n.option norvc\n csrr %0, minstret\n" NOP10 " csrr %1, minstret\n.option pop" : "=r"(a), "=r"(b));
    return b - a;
}
static uint32_t delta_taken(void)
{
    uint32_t a, b;
    __asm__ volatile (".option push\n.option norvc\n csrr %0, minstret\n beq zero, zero, 1f\n nop\n nop\n nop\n 1: nop\n csrr %1, minstret\n.option pop" : "=r"(a), "=r"(b));
    return b - a;
}
static uint32_t delta_nottaken(void)
{
    uint32_t a, b;
    __asm__ volatile (".option push\n.option norvc\n csrr %0, minstret\n bne zero, zero, 1f\n nop\n 1: nop\n csrr %1, minstret\n.option pop" : "=r"(a), "=r"(b));
    return b - a;
}
volatile uint32_t g_word = 7u;
static uint32_t delta_mul_div_ls(void)
{
    uint32_t a, b, x = 12345u, y = 77u, t;
    __asm__ volatile (".option push\n.option norvc\n csrr %0, minstret\n mul %3, %2, %2\n div %3, %2, %4\n rem %3, %2, %4\n lw %3, 0(%5)\n sw %3, 0(%5)\n csrr %1, minstret\n.option pop"
                      : "=&r"(a), "=&r"(b), "+r"(x), "=&r"(t) : "r"(y), "r"(&g_word) : "memory");
    return b - a;
}

int main(void)
{
    uint32_t a, b, c, d, i;

    snapshot_reset_state();
    bkf_printf("\n  core_csr : reset state, counters, mepc/mret, mtvec\n");

    bkf_printf("  reset values: mvendorid %x marchid %x mimpid %x misa %x mstatus %x\n", r_mvendorid, r_marchid, r_mimpid, r_misa, r_mstatus);
#ifdef NEG_CONTROL
    bkf_check_u32("mstatus reset (negative control: wrong on purpose)", r_mstatus, 0x00001801u);
#else
    bkf_check_u32("mstatus reset: MPP=11, MIE=0, FS=Off", r_mstatus, 0x00001800u);
#endif
    bkf_check_u32("misa", r_misa, 0x40001125u);
    bkf_check_u32("mie reset", r_mie, 0u);
    bkf_check_u32("mip reset (nothing pending)", r_mip, 0u);
    bkf_check_u32("mtvec reset", r_mtvec, 0u);
    bkf_check_u32("mscratch reset", r_mscratch, 0u);
    bkf_check_u32("mepc reset", r_mepc, 0u);
    bkf_check_u32("mcause reset", r_mcause, 0u);
    bkf_check_u32("mtval reset", r_mtval, 0u);
    bkf_check_u32("mcountinhibit reset", r_inhibit, 0u);
    bkf_check_u32("mhartid", r_mhartid, 0u);
    bkf_check_u32("mconfigptr", r_mconfigptr, 0u);
    bkf_check_u32("mstatush", r_mstatush, 0u);
    bkf_check_u32("mcycleh reset", r_mcycleh, 0u);
    bkf_check_u32("minstreth reset", r_minstreth, 0u);
    bkf_check_u32("mcycle is a small count since reset", r_mcycle < 200000u, 1u);
    bkf_check_u32("minstret is a small count since reset", r_minstret < 200000u, 1u);
    bkf_check_u32("minstret counts fewer than cycles", r_minstret <= r_mcycle, 1u);
    for (i = 0u; i < 4u; i++)  { if (r_pmpcfg[i]  != 0u) bkf_printf("  pmpcfg%u = %x\n", i, r_pmpcfg[i]);   }
    for (i = 0u; i < 16u; i++) { if (r_pmpaddr[i] != 0u) bkf_printf("  pmpaddr%u = %x\n", i, r_pmpaddr[i]); }
    bkf_check_u32("pmpcfg0..3 reset", r_pmpcfg[0] | r_pmpcfg[1] | r_pmpcfg[2] | r_pmpcfg[3], 0u);
    c = 0u; for (i = 0u; i < 16u; i++) c |= r_pmpaddr[i];
    bkf_check_u32("pmpaddr0..15 reset", c, 0u);

    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_default);
    reset_log();
    __asm__ volatile ("csrr zero, fcsr");
    bkf_check_u32("fcsr access with FS=Off traps", g_n, 1u);
    bkf_check_u32("it is an illegal instruction", g_cause[0], 2u);
    CSR_SET(mstatus, 0x2000u);
    reset_log();
    __asm__ volatile ("csrr %0, fcsr" : "=r"(a));
    bkf_check_u32("fcsr readable with FS=Initial, reset value 0", a | g_n, 0u);

    bkf_printf("  counters\n");
    CSR_WRITE(mcountinhibit, 0u);
    bkf_check_u32("csrr + 10 nops retire 11", delta_plain(), 11u);
    bkf_check_u32("taken branch: wrong path instructions not counted", delta_taken(), 3u);
    bkf_check_u32("not taken branch: csrr, bne, nop, nop retire", delta_nottaken(), 4u);
    bkf_check_u32("mul, div, rem, lw, sw: 6 retired", delta_mul_div_ls(), 6u);

    CSR_WRITE(mcountinhibit, 0xFFFFFFFFu);
    r_inhibit_all = CSR_READ(mcountinhibit);

    bkf_check_u32("mcountinhibit: CY and IR, plus the PMU counters when the core has them", r_inhibit_all, (r_inhibit_all == 0x7FDu) ? 0x7FDu : 0x5u);
    a = CSR_READ(mcycle); __asm__ volatile (NOP10); b = CSR_READ(mcycle);
    bkf_check_u32("mcycle frozen by mcountinhibit.CY", b - a, 0u);
    a = CSR_READ(minstret); __asm__ volatile (NOP10); b = CSR_READ(minstret);
    bkf_check_u32("minstret frozen by mcountinhibit.IR", b - a, 0u);
    CSR_WRITE(mcountinhibit, 0x1u);
    a = CSR_READ(mcycle); b = CSR_READ(minstret); __asm__ volatile (NOP10); c = CSR_READ(mcycle); d = CSR_READ(minstret);
    bkf_check_u32("CY inhibited alone: mcycle frozen", c - a, 0u);
    bkf_check_u32("CY inhibited alone: minstret runs", d - b >= 11u, 1u);
    CSR_WRITE(mcountinhibit, 0x4u);
    a = CSR_READ(mcycle); b = CSR_READ(minstret); __asm__ volatile (NOP10); c = CSR_READ(mcycle); d = CSR_READ(minstret);
    bkf_check_u32("IR inhibited alone: minstret frozen", d - b, 0u);
    bkf_check_u32("IR inhibited alone: mcycle runs", c - a >= 10u, 1u);
    CSR_WRITE(mcountinhibit, 0u);
    a = CSR_READ(mcycle); __asm__ volatile (NOP10); b = CSR_READ(mcycle);
    bkf_check_u32("both released: mcycle runs again", b - a >= 10u, 1u);

    CSR_WRITE(mcycleh, 5u); CSR_WRITE(mcycle, 0xFFFFFF00u);
    for (i = 0u; i < 100000u; i++) { a = CSR_READ(mcycle); if (a < 0xFFFFFF00u) break; }
    b = CSR_READ(mcycleh);
    bkf_check_u32("mcycle low rolled over", i < 100000u, 1u);
    bkf_check_u32("writing mcycle low did not carry; the roll over incremented mcycleh (5 -> 6)", b, 6u);
    bkf_check_u32("mcycle low restarted small", a < 0x100u, 1u);
    CSR_WRITE(minstret, 0xFFFFFFF0u); CSR_WRITE(minstreth, 9u);
    for (i = 0u; i < 100u; i++) { if (CSR_READ(minstret) < 0xFFFFFFF0u) break; }
    bkf_check_u32("minstret low rolled over", i < 100u, 1u);
    bkf_check_u32("minstreth incremented by the roll over (9 -> 10)", CSR_READ(minstreth), 10u);
    CSR_WRITE(minstreth, 0u);
    __asm__ volatile (".option push\n.option norvc\n li %2, 100\n csrw minstret, %2\n csrr %0, minstret\n csrr %1, minstret\n.option pop" : "=r"(a), "=r"(b), "=r"(c));
    bkf_check_u32("minstret keeps counting after a write (next read is one more)", b - a, 1u);

    bkf_check_u32("csrw minstret: the written value wins, the write does not count itself", a, 100u);
    __asm__ volatile (".option push\n.option norvc\n li %2, 1000\n csrw mcycle, %2\n csrr %0, mcycle\n li %2, 7\n csrw minstreth, %2\n csrr %1, minstreth\n.option pop" : "=r"(a), "=r"(b), "=r"(c));
    bkf_check_u32("csrw mcycle,1000: the next read is 1000 plus the few cycles since", (a >= 1000u) && (a < 1020u), 1u);
    bkf_check_u32("csrw minstreth,7: the next read is 7", b, 7u);
    CSR_WRITE(minstreth, 0u);

    bkf_printf("  shadows\n");
    __asm__ volatile (".option push\n.option norvc\n csrr %0, instret\n csrr %1, minstret\n csrr %2, instret\n.option pop" : "=r"(a), "=r"(b), "=r"(c));
    bkf_check_u32("instret = minstret, one instruction apart", (b - a == 1u) && (c - b == 1u), 1u);
    __asm__ volatile (".option push\n.option norvc\n csrr %0, mcycle\n csrr %1, cycle\n csrr %2, mcycle\n.option pop" : "=r"(a), "=r"(b), "=r"(c));
    bkf_check_u32("cycle lies between two mcycle reads", (b - a) <= (c - a), 1u);
    bkf_check_u32("cycle is close to mcycle", (c - a) < 20u, 1u);
    CSR_WRITE(mcycle, 0u); CSR_WRITE(mcycleh, 0x12u); CSR_WRITE(minstret, 0u); CSR_WRITE(minstreth, 0x34u);
    bkf_check_u32("cycleh = mcycleh", CSR_READ(cycleh), CSR_READ(mcycleh));
    bkf_check_u32("cycleh value", CSR_READ(cycleh), 0x12u);
    bkf_check_u32("instreth = minstreth", CSR_READ(instreth), 0x34u);
    CSR_WRITE(mcycleh, 0u); CSR_WRITE(minstreth, 0u);
    a = CSR_READ(time); b = CLINT_MTIME_LO; c = CSR_READ(time); d = CLINT_MTIME_LO;
    bkf_check_u32("time follows the CLINT mtime (time <= mtime read after)", (int32_t)(b - a) >= 0, 1u);
    bkf_check_u32("mtime read between two time reads", (int32_t)(b - a) <= (int32_t)(c - a), 1u);
    bkf_check_u32("time advances", (int32_t)(c - a) > 0, 1u);
    bkf_check_u32("timeh = mtime high", CSR_READ(timeh), CLINT_MTIME_HI);
    reset_log();
    __asm__ volatile ("csrw cycle, zero");
    __asm__ volatile ("csrw instret, zero");
    __asm__ volatile ("csrw time, zero");
    __asm__ volatile ("csrw cycleh, zero");
    __asm__ volatile ("csrs instreth, %0" :: "r"(1));
    bkf_check_u32("five writes to read only shadows: five traps", g_n, 5u);
    bkf_check_u32("all illegal instruction (2)", (g_cause[0] == 2u) && (g_cause[1] == 2u) && (g_cause[2] == 2u) && (g_cause[3] == 2u) && (g_cause[4] == 2u), 1u);
    reset_log();
    __asm__ volatile ("csrrs %0, cycle, zero" : "=r"(a));
    __asm__ volatile ("csrrs %0, instreth, zero" : "=r"(a));
    bkf_check_u32("csrrs rd, shadow, x0 is a read and legal", g_n, 0u);

    bkf_printf("  mepc and mret\n");
    for (i = 0u; i < 3u; i++) {
        uint32_t seen_mie = 9u, seen_mpie = 9u, ok = 0u, st;
        CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_default);
        __asm__ volatile (
            ".option push\n.option norvc\n"
            "la   t0, 1f\n"
            "li   t1, 0x1880\n"
            "csrw mstatus, t1\n"
            "csrw mepc, t0\n"
            "mret\n"
            "li   %[ok], 0\n"
            "j    2f\n"
            "1: li %[ok], 1\n"
            "2:\n"
            "csrr %[st], mstatus\n"
            ".option pop\n"
            : [ok] "=&r"(ok), [st] "=&r"(st) :: "t0", "t1");
        seen_mie = (st >> 3) & 1u; seen_mpie = (st >> 7) & 1u;
        bkf_check_u32("mret goes to the mepc written just before", ok, 1u);
        bkf_check_u32("mret used MPIE=1 written two instructions earlier: MIE=1", seen_mie, 1u);
        bkf_check_u32("mret sets MPIE=1", seen_mpie, 1u);
        CSR_CLEAR(mstatus, MSTATUS_MIE);

        __asm__ volatile (
            ".option push\n.option norvc\n"
            "la   t0, 3f\n"
            "csrw mepc, t0\n"
            "li   t1, 0x1800\n"
            "csrw mstatus, t1\n"
            "mret\n"
            "li   %[ok], 0\n"
            "j    4f\n"
            "3: li %[ok], 1\n"
            "4:\n"
            "csrr %[st], mstatus\n"
            ".option pop\n"
            : [ok] "=&r"(ok), [st] "=&r"(st) :: "t0", "t1");
        bkf_check_u32("mret after csrw mstatus reaches the target", ok, 1u);
        bkf_check_u32("mret used MPIE=0 written just before: MIE=0", (st >> 3) & 1u, 0u);
    }

    bkf_printf("  mtvec\n");
    reset_log();
    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_a);
    __asm__ volatile ("ecall");
    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_b);
    __asm__ volatile ("ecall");
    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_a);
    __asm__ volatile ("ecall");
    __asm__ volatile (".option push\n.option norvc\n csrw mtvec, %0\n ecall\n.option pop" :: "r"((uint32_t)(uintptr_t)&trap_b));
    bkf_check_u32("four ecalls, four traps", g_n, 4u);
    bkf_check_u32("ecall cause 11 every time", (g_cause[0] == 11u) && (g_cause[1] == 11u) && (g_cause[2] == 11u) && (g_cause[3] == 11u), 1u);
    bkf_check_u32("first ecall to handler A", g_where[0], 1u);
    bkf_check_u32("second ecall to the new handler B", g_where[1], 2u);
    bkf_check_u32("third ecall to A again", g_where[2], 1u);
    bkf_check_u32("csrw mtvec directly before ecall: new handler B", g_where[3], 2u);
    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_a);
    bkf_check_u32("mtvec reads back its value (direct mode)", CSR_READ(mtvec), (uint32_t)(uintptr_t)&trap_a);

    reset_log();
    CSR_WRITE(mtvec, ((uint32_t)(uintptr_t)vec_table) | 1u);
    bkf_check_u32("mtvec reads back BASE|MODE=1", CSR_READ(mtvec), ((uint32_t)(uintptr_t)vec_table) | 1u);
    __asm__ volatile ("ecall");
    bkf_check_u32("vectored mode: an exception goes to BASE (slot 0)", g_where[0], 10u);
    CSR_SET(mie, MIE_MSIE);
    CLINT_MSIP = 1u;
    CSR_SET(mstatus, MSTATUS_MIE);
    for (i = 0u; i < 1000u && g_n < 2u; i++) { }
    CSR_CLEAR(mstatus, MSTATUS_MIE);
    bkf_check_u32("vectored mode: MSI goes to BASE + 4*3 (slot 3)", g_where[1], 13u);
    bkf_check_u32("vectored mode: mcause 0x80000003", g_cause[1], 0x80000003u);
    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&trap_a);
    reset_log();
    CLINT_MSIP = 1u;
    CSR_SET(mstatus, MSTATUS_MIE);
    for (i = 0u; i < 1000u && g_n < 1u; i++) { }
    CSR_CLEAR(mstatus, MSTATUS_MIE);
    bkf_check_u32("direct mode again: the interrupt goes to BASE", g_where[0], 1u);
    bkf_check_u32("direct mode again: mcause 0x80000003", g_cause[0], 0x80000003u);
    CSR_CLEAR(mie, MIE_MSIE);

    return bkf_summary("core_csr");
}
