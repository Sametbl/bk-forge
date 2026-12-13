/* crt0.S : BK-Forge SoC test program */
    .section .text.init, "ax", @progbits
    .align 2

    .globl  _start
    .globl  _mystart
    .type   _start, @function

_start:
_mystart:

    li      x1,  0
    li      x2,  0
    li      x3,  0
    li      x4,  0
    li      x5,  0
    li      x6,  0
    li      x7,  0
    li      x8,  0
    li      x9,  0
    li      x10, 0
    li      x11, 0
    li      x12, 0
    li      x13, 0
    li      x14, 0
    li      x15, 0
    li      x16, 0
    li      x17, 0
    li      x18, 0
    li      x19, 0
    li      x20, 0
    li      x21, 0
    li      x22, 0
    li      x23, 0
    li      x24, 0
    li      x25, 0
    li      x26, 0
    li      x27, 0
    li      x28, 0
    li      x29, 0
    li      x30, 0
    li      x31, 0

    .option push
    .option norelax
    la      gp, __global_pointer$
    .option pop

    la      sp, _stack_top
    andi    sp, sp, -16

#ifdef __riscv_flen
    li      t0, 0x2000
    csrs    mstatus, t0

#if __riscv_flen >= 64
    fcvt.d.w f0,  x0
    fcvt.d.w f1,  x0
    fcvt.d.w f2,  x0
    fcvt.d.w f3,  x0
    fcvt.d.w f4,  x0
    fcvt.d.w f5,  x0
    fcvt.d.w f6,  x0
    fcvt.d.w f7,  x0
    fcvt.d.w f8,  x0
    fcvt.d.w f9,  x0
    fcvt.d.w f10, x0
    fcvt.d.w f11, x0
    fcvt.d.w f12, x0
    fcvt.d.w f13, x0
    fcvt.d.w f14, x0
    fcvt.d.w f15, x0
    fcvt.d.w f16, x0
    fcvt.d.w f17, x0
    fcvt.d.w f18, x0
    fcvt.d.w f19, x0
    fcvt.d.w f20, x0
    fcvt.d.w f21, x0
    fcvt.d.w f22, x0
    fcvt.d.w f23, x0
    fcvt.d.w f24, x0
    fcvt.d.w f25, x0
    fcvt.d.w f26, x0
    fcvt.d.w f27, x0
    fcvt.d.w f28, x0
    fcvt.d.w f29, x0
    fcvt.d.w f30, x0
    fcvt.d.w f31, x0
#else
    fmv.w.x f0,  x0
    fmv.w.x f1,  x0
    fmv.w.x f2,  x0
    fmv.w.x f3,  x0
    fmv.w.x f4,  x0
    fmv.w.x f5,  x0
    fmv.w.x f6,  x0
    fmv.w.x f7,  x0
    fmv.w.x f8,  x0
    fmv.w.x f9,  x0
    fmv.w.x f10, x0
    fmv.w.x f11, x0
    fmv.w.x f12, x0
    fmv.w.x f13, x0
    fmv.w.x f14, x0
    fmv.w.x f15, x0
    fmv.w.x f16, x0
    fmv.w.x f17, x0
    fmv.w.x f18, x0
    fmv.w.x f19, x0
    fmv.w.x f20, x0
    fmv.w.x f21, x0
    fmv.w.x f22, x0
    fmv.w.x f23, x0
    fmv.w.x f24, x0
    fmv.w.x f25, x0
    fmv.w.x f26, x0
    fmv.w.x f27, x0
    fmv.w.x f28, x0
    fmv.w.x f29, x0
    fmv.w.x f30, x0
    fmv.w.x f31, x0
#endif

    fscsr   x0
#endif

#ifdef __riscv_vector
    li      t0, 0x0200
    csrs    mstatus, t0
#endif

    la      a0, _data_lma
    la      a1, _data_start
    la      a2, _data_end

copy_data_loop:
    beq     a1, a2, copy_data_done
    lw      a3, 0(a0)
    sw      a3, 0(a1)
    addi    a0, a0, 4
    addi    a1, a1, 4
    j       copy_data_loop
copy_data_done:

    la      a0, _bss_start
    la      a1, _bss_end

zero_bss_loop:
    beq     a0, a1, zero_bss_done
    sw      zero, 0(a0)
    addi    a0, a0, 4
    j       zero_bss_loop
zero_bss_done:

    call    bkf_platform_init

    li      a0, 0
    li      a1, 0
    call    main

    call    bkf_halt

hang:
    j       hang

    .size   _start, . - _start
