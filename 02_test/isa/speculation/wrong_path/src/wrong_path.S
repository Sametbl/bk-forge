/* wrong_path.S : BK-Forge SoC test program */
    .equ SIM_HALT_ADDR,  0x1000FFF0
    .equ SIM_HALT_MAGIC, 0x000000AA
    .equ LOOP_COUNT,     64

    .section .text.boot
    .globl _start
_start:
    li      x1,  0
    li      x2,  0
    li      x3,  0
    li      x4,  0
    li      x5,  0

    li      x10, LOOP_COUNT
    la      x15, finish
    la      x16, spin
    jr      x16

finish:
    bnez    x10, fail

    li      x13, SIM_HALT_ADDR
    li      x14, SIM_HALT_MAGIC
    sw      x14, 0(x13)
halt_spin:
    j       halt_spin

fail:

    j       fail

    .section .text.edge
exit_edge:
    jr      x15
spin:
    addi    x10, x10, -1
    beqz    x10, exit_edge
    j       spin
