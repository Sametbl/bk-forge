/* zicsr.S : BK-Forge SoC test program */
.section .text
.global _start

_start:

    li      x28, 1
    li      x5,  0xAAAA5555
    csrrw   x0,  mscratch, x5
    li      x5,  0x5555AAAA
    csrrw   x18, mscratch, x5
    csrrw   x19, mscratch, x0

    li      x28, 2
    li      x5,  0x0F0F0F0F
    csrrw   x0,  mscratch, x5
    li      x5,  0xF0F00000
    csrrs   x20, mscratch, x5
    csrrw   x21, mscratch, x0

    li      x28, 3
    li      x5,  0xFFFFFFFF
    csrrw   x0,  mscratch, x5
    li      x5,  0x0000FFFF
    csrrc   x22, mscratch, x5
    csrrw   x23, mscratch, x0

    li      x28, 103
    li      x5,  0x0F0F0F0F
    csrrw   x0,  mscratch, x5
    li      x5,  0xFFFFFFFF
    csrrs   x24, mscratch, x5
    csrrc   x25, mscratch, x5
    csrrw   x26, mscratch, x0

    li      x28, 104
    li      x5,  0x0000FF00
    csrrw   x0,  mscratch, x5
    li      x6,  0x000000FF
    csrrs   x27, mscratch, x6
    csrrc   x0,  mscratch, x6
    csrrw   x29, mscratch, x0

    li      x28, 4
    csrrwi  x0,  mscratch, 0
    csrrwi  x0,  mscratch, 1
    csrrwi  x0,  mscratch, 16
    csrrwi  x18, mscratch, 31
    csrrw   x19, mscratch, x0

    li      x28, 5
    li      x5,  0x0000001F
    csrrw   x0,  mscratch, x5
    csrrsi  x20, mscratch, 16
    csrrsi  x0,  mscratch, 1
    csrrw   x21, mscratch, x0

    li      x28, 6
    li      x5,  0x0000001F
    csrrw   x0,  mscratch, x5
    csrrci  x22, mscratch, 1
    csrrci  x0,  mscratch, 31
    csrrw   x23, mscratch, x0

    li      x28, 7
    li      x5,  0x12345678
    csrrw   x0,  mscratch, x5
    csrrs   x18, mscratch, x0
    csrrw   x19, mscratch, x0

    li      x28, 8
    li      x5,  0x0BADF00D
    csrrw   x0,  mscratch, x5
    csrrc   x20, mscratch, x0
    csrrw   x21, mscratch, x0

    li      x28, 9
    li      x5,  0x87654321
    csrrw   x0,  mscratch, x5
    csrrsi  x22, mscratch, 0
    csrrci  x23, mscratch, 0
    csrrw   x24, mscratch, x0

    li      x28, 10
    li      x5,  0xDEADBEEF
    csrrw   x0,  mscratch, x5
    csrrw   x25, mscratch, x0

    li      x28, 11
    csrrwi  x0,  mscratch, 15
    csrrwi  x0,  mscratch, 15
    csrrw   x26, mscratch, x0

    li      x28, 111
    li      x5,  0x00FF00FF
    csrrw   x0,  mscratch, x5
    li      x6,  0xFF0000FF
    csrrs   x0,  mscratch, x6
    csrrw   x27, mscratch, x0

    li      x28, 12
    li      x5,  0x11112222
    csrrw   x0,  mscratch, x5
    li      x18, 0x3333CCCC
    csrrw   x18, mscratch, x18
    csrrw   x19, mscratch, x0

    li      x28, 13
    li      x5,  0x0000AAAA
    csrrw   x0,  mscratch, x5
    li      x20, 0x55550000
    csrrs   x20, mscratch, x20
    csrrw   x21, mscratch, x0

    li      x28, 14
    li      x5,  0xCAFEBABE
    csrrw   x0,  mtval, x5
    csrrw   x22, mtval, x0
    li      x5,  0xCAFEBABE
    csrrw   x0,  mtval, x5
    li      x6,  0x00001111
    csrrs   x23, mtval, x6
    li      x6,  0x00000110
    csrrc   x24, mtval, x6
    csrrw   x25, mtval, x0

    li      x28, 15
    csrrwi  x0,  mtval, 31
    csrrwi  x26, mtval, 8
    csrrsi  x27, mtval, 16
    csrrci  x29, mtval, 8
    csrrw   x30, mtval, x0

    li      x28, 16
    li      x5,  0x12340000
    csrrw   x0,  mscratch, x5
    li      x5,  0x0000ABCD
    csrrw   x0,  mtval, x5
    csrrw   x31, mscratch, x0
    csrrw   x18, mtval, x0

done:
    li      x28, 0x600D0000
park:
    j       park
