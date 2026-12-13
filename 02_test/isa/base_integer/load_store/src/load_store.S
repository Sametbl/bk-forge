/* load_store.S : BK-Forge SoC test program */
.section .text
.global _start
_start:

    LUI   x30, 0x80012

main_start:

    ADDI  x1,  x0,  -1
    SB    x1,  0(x30)
    LB    x2,  0(x30)
    LBU   x3,  0(x30)

    ADDI  x4,  x0,  127
    SB    x4,  8(x30)
    LB    x5,  8(x30)
    LBU   x6,  8(x30)

    ADDI  x7,  x0,  -1
    SH    x7,  16(x30)
    LH    x8,  16(x30)
    LHU   x9,  16(x30)

    ADDI  x10, x0,  -1
    SRLI  x10, x10, 17
    SH    x10, 24(x30)
    LH    x11, 24(x30)
    LHU   x12, 24(x30)

    ADDI  x13, x0,  -1
    SW    x13, 32(x30)
    LW    x14, 32(x30)

    ADDI  x15, x0,  -1
    SRLI  x15, x15, 1
    SW    x15, 40(x30)
    LW    x16, 40(x30)

    SW    x0,  48(x30)
    LW    x17, 48(x30)

    ADDI  x18, x0,  -1
    SW    x18, 56(x30)
    LW    x0,  56(x30)

    SW    x0,  64(x30)
    LW    x19, 64(x30)
    LBU   x20, 64(x30)
    LHU   x21, 64(x30)
    LB    x22, 64(x30)
    LH    x23, 64(x30)

    ADDI  x24, x0,  0x80
    SB    x24, 72(x30)
    LB    x25, 72(x30)
    LBU   x26, 72(x30)

    ADDI  x27, x0,  1
    SLLI  x27, x27, 15
    SH    x27, 80(x30)
    LH    x28, 80(x30)
    LHU   x29, 80(x30)

    ADDI  x1,  x0,  -1
    SW    x1,  88(x30)
    SB    x0,  88(x30)
    LW    x2,  88(x30)

    SW    x1,  96(x30)
    SB    x0,  99(x30)
    LW    x3,  96(x30)

    SW    x1,  104(x30)
    SH    x0,  106(x30)
    LW    x4,  104(x30)

    SW    x1,  112(x30)
    SH    x0,  112(x30)
    LW    x5,  112(x30)

    SW    x1,  120(x30)
    SB    x0,  121(x30)
    LW    x6,  120(x30)

    ADDI  x1,  x0,  4
    SLLI  x1,  x1,  8
    ADDI  x2,  x0,  3
    OR    x1,  x1,  x2
    SLLI  x1,  x1,  8
    ADDI  x2,  x0,  2
    OR    x1,  x1,  x2
    SLLI  x1,  x1,  8
    ADDI  x2,  x0,  1
    OR    x1,  x1,  x2
    SW    x1,  128(x30)

    LB    x3,  128(x30)
    LB    x4,  129(x30)
    LB    x5,  130(x30)
    LB    x6,  131(x30)

    LBU   x7,  128(x30)
    LBU   x8,  131(x30)

    LH    x9,  128(x30)
    LH    x10, 130(x30)

    LW    x11, 128(x30)

    ADDI  x12, x0,  0xA
    ADDI  x13, x0,  0xB
    ADDI  x14, x0,  0xC
    ADDI  x15, x0,  0xD
    SB    x12, 132(x30)
    SB    x13, 133(x30)
    SB    x14, 134(x30)
    SB    x15, 135(x30)
    LW    x16, 132(x30)

    ADDI  x17, x0,  0x22
    SLLI  x17, x17, 8
    ADDI  x18, x0,  0x11
    OR    x17, x17, x18
    ADDI  x19, x0,  0x44
    SLLI  x19, x19, 8
    ADDI  x20, x0,  0x33
    OR    x19, x19, x20
    SH    x17, 136(x30)
    SH    x19, 138(x30)
    LW    x21, 136(x30)

    ADDI  x1,  x0,  77
    SW    x1,  144(x30)
    ADDI  x2,  x0,  -3
    SB    x2,  148(x30)

    LW    x3,  144(x30)
    ADDI  x4,  x3,  1

    SW    x30, 160(x30)
    ADDI  x5,  x0,  99
    SW    x5,  0(x30)
    LW    x6,  160(x30)
    LW    x7,  0(x6)

    LB    x8,  148(x30)
    ADDI  x9,  x8,  3

    LW    x10, 144(x30)
    ADDI  x11, x0,  0
    ADDI  x12, x10, 1

    LW    x13, 144(x30)
    ADDI  x14, x0,  0
    ADDI  x15, x0,  0
    ADDI  x16, x13, 1

    ADDI  x17, x0,  55
    SW    x17, 152(x30)
    LW    x18, 144(x30)
    LW    x18, 152(x30)

    LW    x19, 144(x30)
    ADDI  x20, x19, 1
    LW    x19, 152(x30)

    LW    x21, 144(x30)
    ADDI  x22, x21, 1
    ADDI  x23, x22, 1
    ADDI  x24, x23, 1

    ADDI  x25, x0,  21
    SW    x25, 156(x30)
    LW    x26, 156(x30)
    ADD   x27, x26, x26

    ADDI  x1,  x0,  111
    SW    x1,  168(x30)
    LW    x2,  168(x30)

    ADDI  x3,  x30, 176
    ADDI  x4,  x0,  222
    SW    x4,  0(x3)
    LW    x5,  176(x30)

    ADDI  x6,  x30, 184
    ADD   x8,  x6,  x0
    SW    x8,  0(x8)
    LW    x9,  184(x30)

    ADDI  x10, x30, 192
    ADDI  x11, x0,  333
    SW    x11, 0(x10)
    ADDI  x10, x0,  0
    LW    x12, 192(x30)

    ADDI  x13, x0,  1
    ADDI  x14, x0,  2
    SW    x13, 200(x30)
    SW    x14, 208(x30)
    LW    x15, 200(x30)
    LW    x16, 208(x30)

    ADDI  x17, x0,  555
    ADDI  x18, x0,  0
    SW    x17, 216(x30)
    LW    x19, 216(x30)

    ADDI  x20, x0,  666
    ADDI  x21, x0,  0
    ADDI  x22, x0,  0
    SW    x20, 224(x30)
    LW    x23, 224(x30)

    ADDI  x24, x30, 232
    ADDI  x25, x0,  0
    ADDI  x26, x0,  444
    SW    x26, 0(x24)
    LW    x27, 232(x30)

    ADDI  x1,  x0,  123
    SW    x1,  240(x30)
    LW    x2,  240(x30)

    ADDI  x3,  x0,  789
    SH    x3,  248(x30)
    LH    x4,  248(x30)

    ADDI  x5,  x0,  100
    SB    x5,  256(x30)
    LB    x6,  256(x30)

    ADDI  x7,  x0,  321
    SW    x7,  264(x30)
    ADDI  x8,  x0,  0
    LW    x9,  264(x30)

    ADDI  x10, x0,  654
    SW    x10, 272(x30)
    ADDI  x11, x0,  0
    ADDI  x12, x0,  0
    LW    x13, 272(x30)

    ADDI  x14, x0,  111
    SW    x14, 280(x30)
    ADDI  x15, x0,  222
    SW    x15, 288(x30)
    LW    x16, 280(x30)
    LW    x17, 288(x30)

    ADDI  x18, x0,  -1
    SW    x18, 296(x30)
    ADDI  x19, x0,  9
    SW    x19, 296(x30)
    LB    x20, 296(x30)
    LB    x21, 299(x30)

    ADDI  x22, x0,  -1
    SW    x22, 304(x30)
    ADDI  x23, x0,  0
    SH    x23, 304(x30)
    LW    x24, 304(x30)

    ADDI  x25, x0,  -1
    SW    x25, 312(x30)
    SB    x0,  313(x30)
    LW    x26, 312(x30)

    ADDI  x1,  x0,  10
    SW    x1,  320(x30)
    LW    x2,  320(x30)
    ADDI  x3,  x2,  5
    SW    x3,  320(x30)
    LW    x4,  320(x30)

    ADDI  x5,  x0,  2
    SLLI  x6,  x5,  2
    ADD   x7,  x30, x6
    ADDI  x8,  x0,  77
    SW    x8,  328(x7)
    LW    x9,  336(x30)

    ADDI  x10, x0,  50
    SW    x10, 344(x30)
    LW    x11, 344(x30)
    SLTI  x12, x11, 100

    ADDI  x13, x0,  7
    SW    x13, 352(x30)
    ADDI  x14, x0,  8
    SW    x14, 356(x30)
    LW    x15, 352(x30)
    LW    x16, 356(x30)
    ADD   x17, x15, x16
    SW    x17, 360(x30)
    LW    x18, 360(x30)

    ADDI  x19, x0,  10
    ADDI  x20, x0,  20
    ADDI  x21, x0,  30
    ADDI  x22, x0,  40
    SB    x19, 368(x30)
    SB    x20, 369(x30)
    SB    x21, 370(x30)
    SB    x22, 371(x30)
    LBU   x23, 368(x30)
    LBU   x24, 369(x30)
    ADD   x25, x23, x24
    LBU   x26, 370(x30)
    ADD   x27, x25, x26
    LBU   x28, 371(x30)
    ADD   x29, x27, x28
    SW    x29, 372(x30)
    LW    x31, 372(x30)

_end:
    J _end
