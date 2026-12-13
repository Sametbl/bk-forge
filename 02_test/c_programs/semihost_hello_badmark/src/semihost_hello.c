/* semihost_hello.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"
#include "semihost.h"

#define SH_EXIT_CODE    (42u)

volatile int sh_r_write0 = 99;
volatile int sh_r_writec = 99;
volatile int sh_r_printf = 99;
volatile int sh_r_exit   = 99;

#ifdef SH_BAD_MARKER

int sh_bad_call(int op, const void *param);
extern const char sh_bad_ebreak[];

__asm__(
    "    .section .text.semihost_bad, \"ax\", @progbits\n"
    "    .option push\n"
    "    .option norvc\n"
    "    .balign 16\n"
    "    .globl  sh_bad_call\n"
    "    .type   sh_bad_call, @function\n"
    "sh_bad_call:\n"
    "    nop\n"
    "    .globl  sh_bad_ebreak\n"
    "sh_bad_ebreak:\n"
    "    ebreak\n"
    "    srai    x0, x0, 7\n"
    "    ret\n"
    "    .size   sh_bad_call, . - sh_bad_call\n"
    "    .option pop\n"
    "    .previous\n"
);

void semihost_trap_other(void){
    bkf_printf("\n  semihost_hello (bad marker)\n");
    bkf_check_u32("trap cause is breakpoint", CSR_READ(mcause), 3u);
    bkf_check_u32("trap is at the bad ebreak", CSR_READ(mepc), (uint32_t)(uintptr_t)sh_bad_ebreak);
    bkf_summary("semihost_hello");
    bkf_halt();
}

int main(void){
    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&semihost_trap_entry);
    sh_r_write0 = sh_bad_call(SEMIHOST_SYS_WRITE0, "SH-HELLO: string written with SYS_WRITE0\n");
    bkf_printf("\n  bad marker call returned, it must not\n");
    bkf_check_u32("the bad call must not return", 0u, 1u);
    bkf_summary("semihost_hello");
    return 0;
}

#else

int main(void){
    int expect;

    CSR_WRITE(mtvec, (uint32_t)(uintptr_t)&semihost_trap_entry);
    bkf_printf("\n  semihost_hello : printf and exit through the debugger\n");

    sh_r_write0 = semihost_write0("SH-HELLO: string written with SYS_WRITE0\n");
    sh_r_writec = semihost_writec('C');
    sh_r_printf = semihost_printf("\nSH-NUM: n=%d hex=%x str=%s\n", 12345, 0xBEEFu, "ok");
#ifdef SH_EXIT_PLAIN
    sh_r_exit   = semihost_exit(0u);
#else
    sh_r_exit   = semihost_exit_extended(SH_EXIT_CODE);
#endif

    expect = (sh_r_write0 == -1) ? -1 : 0;
#ifdef NEG_CONTROL
    expect = 0;
#endif
    bkf_printf("  no exit through the debugger: answers %d %d %d %d\n", sh_r_write0, sh_r_writec, sh_r_printf, sh_r_exit);
    bkf_check_i32("SYS_WRITE0 answer", sh_r_write0, expect);
    bkf_check_i32("SYS_WRITEC answer", sh_r_writec, expect);
    bkf_check_i32("SYS_WRITE (printf) answer", sh_r_printf, expect);
    if (expect == -1) bkf_check_i32("SYS_EXIT answer", sh_r_exit, -1);
    return bkf_summary("semihost_hello");
}

#endif
