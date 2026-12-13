/* start.S : BK-Forge SoC test program */
    .section .startup, "ax", @progbits
    .option push
    .option norelax
    .globl _start
_start:
    la      sp, _stack_top
    la      gp, __global_pointer$
    la      t0, boot_trap
    csrw    mtvec, t0
    csrwi   mie, 0
    csrwi   mstatus, 0
    call    boot_main

boot_trap:
    j       boot_trap
    .option pop
