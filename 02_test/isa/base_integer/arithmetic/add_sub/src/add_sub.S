/* add_sub.S : BK-Forge SoC test program */
.section .text
.global _start
_start:

    ADDI  x1,  x0,  0
    ADDI  x2,  x0,  1
    ADDI  x3,  x0,  2

    ADDI  x4,  x0,  4
    ADDI  x5,  x0,  8
    ADDI  x6,  x0,  16
    ADDI  x7,  x0,  1024

    ADDI  x8,  x0,  2047

    ADDI  x9,  x0,  2046
    ADDI  x10, x0,  2045

    ADDI  x11, x0,  -1

    ADDI  x12, x0,  -2

    ADDI  x13, x0,  -2048

    ADDI  x14, x0,  -2047
    ADDI  x15, x0,  -1025
    ADDI  x16, x0,  -1024

    ADDI  x17, x8,  0

    ADDI  x18, x8,  -1

    ADDI  x19, x8,  -2048
    ADDI  x20, x2,  -2048

    ADDI  x21, x13, 2047
    ADDI  x22, x13, 2048-1
    ADDI  x23, x11, 1

    ADDI  x24, x13, -2048
    ADDI  x25, x11, -1

    ADDI  x26, x8,  2047

    ADDI  x0,  x0,  0
    ADDI  x0,  x8,  2047
    ADDI  x0,  x11, -2048

    ADDI  x27, x0,  0
    ADDI  x28, x0,  7

    ADDI  x29, x0,  0
    ADDI  x29, x29, 1
    ADDI  x29, x29, 1
    ADDI  x29, x29, 1
    ADDI  x29, x29, 1
    ADDI  x29, x29, 1
    ADDI  x29, x29, 1
    ADDI  x29, x29, 1
    ADDI  x29, x29, 1

    ADDI  x30, x0,  1
    ADDI  x30, x30, -2
    ADDI  x30, x30, 2
    ADDI  x30, x30, -2
    ADDI  x30, x30, 2

    ADDI  x31, x0,  100
    ADDI  x1,  x31, 1
    ADDI  x2,  x31, 2
    ADDI  x3,  x31, 3
    ADDI  x4,  x31, 4
    ADDI  x5,  x31, 5

    ADDI  x6,  x0,  10
    ADDI  x7,  x0,  6
    ADDI  x8,  x6,  5

    ADDI  x9,  x0,  15
    ADDI  x10, x0,  99
    ADDI  x11, x9,  1

    ADDI  x12, x0,  111
    ADDI  x12, x0,  222

    ADDI  x13, x0,  1
    ADDI  x13, x0,  2
    ADDI  x13, x0,  3

    ADDI  x14, x0,  5
    ADDI  x15, x14, 5
    ADDI  x15, x0,  77

    ADDI  x16, x0,  55
    ADDI  x17, x16, 5
    ADDI  x16, x0,  0

    ADDI  x18, x0,  9
    ADDI  x19, x18, 1
    ADDI  x18, x19, 1

    ADDI  x20, x0,  1
    ADDI  x21, x20, 1
    ADDI  x22, x21, 1
    ADDI  x23, x22, 1
    ADDI  x24, x23, 1
    ADDI  x25, x24, 1
    ADDI  x26, x25, 1
    ADDI  x27, x26, 1
    ADDI  x28, x27, 1
    ADDI  x29, x28, 1
    ADDI  x30, x29, 1
    ADDI  x31, x30, 1

    ADDI  x1,  x0,  0
    ADDI  x2,  x0,  1
    ADDI  x1,  x2,  1
    ADDI  x2,  x1,  1
    ADDI  x1,  x2,  1
    ADDI  x2,  x1,  1
    ADDI  x1,  x2,  1
    ADDI  x2,  x1,  1

    ADDI  x1,  x0,  0
    ADDI  x2,  x0,  1

    ADDI  x3,  x0,  -1

    LUI   x5,  0x80000

    ADDI  x4,  x5,  -1

    ADDI  x6,  x5,  1
    ADDI  x7,  x4,  -1

    LUI   x8,  0xAAAAB
    ADDI  x8,  x8,  -1366

    LUI   x9,  0x55555
    ADDI  x9,  x9,  0x555

    LUI   x10, 0xDEADC
    ADDI  x10, x10, -273

    LUI   x11, 0x00010
    ADDI  x11, x11, -1

    LUI   x12, 0xFFFF0

    ADD   x13, x0,  x0

    ADD   x14, x0,  x3

    ADD   x15, x3,  x0

    ADD   x16, x2,  x2
    ADD   x17, x3,  x3
    ADD   x18, x5,  x5
    ADD   x19, x4,  x4

    ADD   x20, x4,  x2

    ADD   x21, x3,  x2

    ADD   x22, x5,  x3

    ADD   x23, x4,  x5

    ADD   x24, x8,  x9

    ADD   x25, x8,  x8

    ADD   x26, x9,  x9

    ADD   x27, x11, x12

    ADD   x28, x11, x2

    ADD   x0,  x10, x2

    ADD   x29, x0,  x0
    ADD   x30, x0,  x10

    ADDI  x31, x0,  10
    ADD   x31, x31, x2

    ADDI  x13, x0,  20
    ADD   x13, x2,  x13

    ADDI  x14, x0,  3
    ADD   x14, x14, x14
    ADD   x14, x14, x14
    ADD   x14, x14, x14
    ADD   x14, x14, x14

    ADDI  x15, x0,  7
    ADDI  x16, x0,  9
    ADD   x17, x15, x16

    ADDI  x18, x0,  100
    ADDI  x19, x0,  200
    ADD   x20, x19, x18

    ADDI  x21, x0,  5
    ADD   x22, x21, x21

    ADDI  x23, x0,  1
    ADDI  x24, x0,  2
    ADDI  x25, x0,  4
    ADD   x23, x25, x24

    ADDI  x26, x0,  1000
    ADD   x27, x26, x2
    ADD   x28, x26, x2
    ADD   x29, x26, x2
    ADD   x30, x26, x2

    ADD   x31, x2,  x2
    ADD   x31, x4,  x2
    ADD   x31, x3,  x3

    ADDI  x13, x0,  40
    ADD   x15, x13, x2
    ADDI  x13, x0,  0

    SUB   x14, x2,  x2
    SUB   x15, x3,  x3
    SUB   x16, x4,  x4
    SUB   x17, x5,  x5
    SUB   x18, x10, x10

    SUB   x19, x10, x0

    SUB   x20, x0,  x2
    SUB   x21, x0,  x3
    SUB   x22, x0,  x10

    SUB   x23, x0,  x5

    SUB   x24, x0,  x0

    ADDI  x25, x0,  200
    ADDI  x26, x0,  50
    SUB   x27, x25, x26

    SUB   x28, x26, x25

    SUB   x29, x25, x3

    SUB   x30, x3,  x25

    ADDI  x31, x0,  -200
    SUB   x13, x31, x3

    SUB   x14, x4,  x3

    SUB   x15, x5,  x2

    SUB   x16, x4,  x5

    SUB   x17, x5,  x4

    SUB   x18, x1,  x2

    LUI   x19, 0x00010
    SUB   x20, x19, x2

    SUB   x21, x5,  x2

    SUB   x22, x8,  x9
    SUB   x23, x9,  x8

    SUB   x24, x12, x11
    SUB   x25, x11, x12

    SUB   x0,  x4,  x5

    SUB   x26, x0,  x0
    SUB   x27, x10, x0

    ADDI  x28, x0,  100
    SUB   x28, x28, x2
    SUB   x28, x28, x2
    SUB   x28, x28, x2

    ADDI  x29, x0,  50
    ADDI  x30, x0,  3
    SUB   x29, x30, x29

    ADDI  x31, x0,  777
    SUB   x31, x31, x31

    ADDI  x13, x0,  20
    ADDI  x14, x0,  8
    SUB   x15, x13, x14

    ADDI  x16, x0,  8
    ADDI  x17, x0,  20
    SUB   x18, x17, x16

    ADDI  x19, x0,  1000
    SUB   x20, x19, x2
    SUB   x21, x19, x2
    SUB   x22, x19, x2
    SUB   x23, x19, x2

    SUB   x24, x25, x2
    SUB   x24, x4,  x2
    SUB   x24, x0,  x2

    ADDI  x25, x0,  30
    SUB   x26, x25, x2
    ADDI  x25, x0,  0

    ADDI  x29, x0,  300
    ADDI  x30, x0,  100
    ADD   x27, x29, x30
    SUB   x28, x29, x30

    ADD   x31, x10, x8
    SUB   x31, x31, x8

    LUI   x1,  0

    LUI   x2,  0x00001

    LUI   x3,  0x7FFFF

    LUI   x4,  0x80000

    LUI   x5,  0xFFFFF

    LUI   x6,  0x00002
    LUI   x7,  0x00004
    LUI   x8,  0x00010
    LUI   x9,  0x00100
    LUI   x10, 0x01000
    LUI   x11, 0x10000
    LUI   x12, 0x40000
    LUI   x13, 0x80000

    LUI   x14, 0xAAAAA
    LUI   x15, 0x55555

    LUI   x0,  0xFFFFF

    ADDI  x16, x0,  0
    ADD   x17, x0,  x0

    LUI   x18, 0x12345
    LUI   x19, 0x12345

    SUB   x20, x18, x19

    LUI   x21, 0x12345
    ADDI  x22, x21, 0x678

    LUI   x23, 0x12346
    ADDI  x24, x23, -1348

    LUI   x25, 0x00010
    ADDI  x26, x25, -1

    LUI   x27, 0x00001
    ADDI  x28, x27, -2048

    LUI   x29, 0x00003
    SUB   x30, x29, x2

    LUI   x31, 0x00005
    ADD   x1,  x31, x31

    LUI   x2,  0x00007
    ADDI  x3,  x2,  1
    ADDI  x4,  x2,  2
    ADDI  x5,  x2,  3
    ADDI  x6,  x2,  4

    LUI   x7,  0x00004
    LUI   x7,  0x00005

    LUI   x8,  0x00006
    ADDI  x8,  x0,  42

    ADDI  x9,  x0,  42
    LUI   x9,  0x00006

    LUI   x10, 0x00008
    ADDI  x11, x10, 1
    LUI   x10, 0x00009

    LUI   x12, 0x0000A
    ADD   x13, x12, x12
    LUI   x12, 0x0000B

    LUI   x14, 0x00001
    ADD   x15, x14, x14
    LUI   x16, 0x00002
    ADD   x17, x15, x16
    LUI   x18, 0x00004
    SUB   x19, x18, x17

    AUIPC x20, 0

    AUIPC x21, 0
    SUB   x22, x21, x20

    AUIPC x23, 0
    AUIPC x24, 0
    SUB   x25, x24, x23
    SUB   x26, x24, x20

    AUIPC x27, 0x00000
    AUIPC x28, 0x00001
    SUB   x29, x28, x27

    AUIPC x30, 0x00000
    AUIPC x31, 0x80000
    SUB   x1,  x31, x30

    AUIPC x2,  0x00000
    AUIPC x3,  0xFFFFF
    SUB   x4,  x3,  x2

    AUIPC x5,  0x00000
    AUIPC x6,  0x7FFFF
    SUB   x7,  x6,  x5

    AUIPC x0,  0xABCDE

    ADDI  x8,  x0,  0
    ADD   x9,  x0,  x0
    SUB   x10, x0,  x0

    AUIPC x11, 0x00002
    ADDI  x12, x11, 0x678
    AUIPC x13, 0
    SUB   x14, x12, x13

    AUIPC x15, 0x00004
    ADDI  x16, x15, -5
    AUIPC x17, 0
    SUB   x18, x16, x17

    ADDI  x19, x0,  16
    AUIPC x20, 0
    ADD   x21, x20, x19
    AUIPC x22, 0
    SUB   x23, x21, x22

    AUIPC x24, 0
    AUIPC x25, 0
    SUB   x26, x25, x24

    AUIPC x27, 0
    AUIPC x28, 0
    SUB   x29, x28, x27
    SUB   x30, x28, x27
    SUB   x31, x28, x27
    SUB   x1,  x28, x27

    AUIPC x2,  0
    AUIPC x2,  0
    AUIPC x3,  0
    SUB   x4,  x3,  x2

    AUIPC x5,  0
    ADDI  x5,  x0,  99

    AUIPC x6,  0x00001
    LUI   x6,  0x00001

    AUIPC x7,  0
    AUIPC x8,  0
    SUB   x9,  x8,  x7
    AUIPC x7,  0

    AUIPC x10, 0
    AUIPC x11, 0
    AUIPC x12, 0
    AUIPC x13, 0
    AUIPC x14, 0
    SUB   x15, x11, x10
    SUB   x16, x12, x10
    SUB   x17, x13, x10
    SUB   x18, x14, x10
    SUB   x19, x14, x11
    SUB   x20, x14, x12
    SUB   x21, x14, x13

    AUIPC x22, 0x00003
    LUI   x23, 0x00003
    SUB   x24, x22, x23
    AUIPC x25, 0
    SUB   x26, x25, x24

    ADDI  x1,  x0,  1
    ADDI  x2,  x0,  -1

    ADDI  x3,  x0,  1
    ADD   x4,  x3,  x1
    ADDI  x5,  x0,  3
    ADD   x6,  x5,  x1
    ADDI  x7,  x0,  7
    ADD   x8,  x7,  x1

    ADDI  x9,  x0,  15
    ADD   x10, x9,  x1

    ADDI  x11, x0,  255
    ADD   x12, x11, x1

    LUI   x13, 0x00001
    ADDI  x14, x13, -1
    ADD   x15, x14, x1

    LUI   x16, 0x00010
    ADDI  x17, x16, -1
    ADD   x18, x17, x1

    LUI   x19, 0x01000
    ADDI  x20, x19, -1
    ADD   x21, x20, x1

    LUI   x22, 0x40000
    ADDI  x23, x22, -1
    ADD   x24, x23, x1

    LUI   x25, 0x80000
    ADDI  x26, x25, -1
    ADD   x27, x26, x1

    ADD   x28, x2,  x1

    ADD   x29, x2,  x2

    LUI   x30, 0xAAAAB
    ADDI  x30, x30, -1366
    LUI   x31, 0x55555
    ADDI  x31, x31, 0x555
    ADD   x3,  x30, x31

    ADD   x4,  x3,  x1

    SUB   x5,  x10, x1
    SUB   x6,  x12, x1
    SUB   x7,  x15, x1
    SUB   x8,  x18, x1
    SUB   x9,  x21, x1
    SUB   x11, x24, x1

    SUB   x12, x27, x1

    SUB   x13, x0,  x1

    LUI   x14, 0x00001
    LUI   x15, 0x00002
    LUI   x16, 0x00008
    LUI   x17, 0x00080
    LUI   x18, 0x00800
    LUI   x19, 0x08000
    LUI   x20, 0x80000
    ADD   x21, x14, x1
    ADD   x22, x15, x1
    ADD   x23, x16, x1
    ADD   x24, x17, x1
    ADD   x25, x18, x1
    ADD   x26, x19, x1
    ADD   x27, x20, x1

    ADD   x28, x14, x15
    ADD   x28, x28, x16
    ADD   x28, x28, x17
    ADD   x28, x28, x18
    ADD   x28, x28, x19
    ADD   x28, x28, x20

    SUB   x28, x28, x20
    SUB   x28, x28, x19
    SUB   x28, x28, x18
    SUB   x28, x28, x17
    SUB   x28, x28, x16
    SUB   x28, x28, x15
    SUB   x28, x28, x14

    ADDI  x1,  x0,  1

    ADDI  x2,  x0,  100
    ADD   x3,  x2,  x2

    ADDI  x4,  x0,  16
    ADDI  x5,  x0,  32
    ADD   x6,  x5,  x4

    ADDI  x7,  x0,  64
    ADDI  x8,  x0,  128
    ADD   x9,  x7,  x8

    ADDI  x10, x0,  256
    ADDI  x11, x0,  0
    ADDI  x12, x0,  512
    ADD   x13, x12, x10

    ADDI  x14, x0,  1024
    ADDI  x15, x0,  0
    ADDI  x16, x0,  2047
    ADD   x17, x14, x16

    ADDI  x18, x0,  11
    ADDI  x19, x0,  22
    ADDI  x20, x0,  0
    ADD   x21, x19, x18

    ADDI  x22, x0,  33
    ADDI  x23, x0,  44
    ADDI  x24, x0,  0
    ADD   x25, x22, x23

    ADDI  x26, x0,  55
    ADDI  x27, x0,  66
    ADD   x28, x26, x26

    ADDI  x29, x0,  77
    ADDI  x30, x0,  0
    ADDI  x31, x0,  0
    ADD   x2,  x29, x29

    ADDI  x3,  x0,  10
    ADDI  x4,  x0,  3
    SUB   x5,  x3,  x4

    ADDI  x6,  x0,  3
    ADDI  x7,  x0,  10
    SUB   x8,  x6,  x7

    ADDI  x9,  x0,  10
    ADDI  x10, x0,  0
    ADDI  x11, x0,  3
    SUB   x12, x9,  x11

    ADDI  x13, x0,  3
    ADDI  x14, x0,  0
    ADDI  x15, x0,  10
    SUB   x16, x13, x15

    LUI   x17, 0x00001
    ADD   x18, x17, x1
    ADD   x19, x17, x1
    ADD   x20, x17, x1
    ADD   x21, x17, x1

    LUI   x22, 0x00002
    ADD   x23, x22, x22
    SUB   x24, x22, x22

    ADDI  x25, x0,  500
    ADD   x26, x25, x1
    ADD   x27, x25, x1
    ADD   x28, x25, x1
    ADD   x29, x26, x27

    ADDI  x1,  x0,  11
    ADDI  x1,  x0,  22
    ADDI  x1,  x0,  33
    ADDI  x1,  x0,  44
    ADDI  x1,  x0,  55

    ADDI  x2,  x0,  10
    ADDI  x3,  x2,  0
    ADDI  x2,  x0,  20
    ADDI  x4,  x2,  0
    ADDI  x2,  x0,  30
    ADDI  x5,  x2,  0
    ADDI  x2,  x0,  40
    ADDI  x6,  x2,  0
    ADDI  x2,  x0,  50
    ADDI  x7,  x2,  0

    ADDI  x8,  x0,  100
    ADD   x9,  x8,  x8
    ADDI  x8,  x0,  200

    ADDI  x10, x0,  7
    ADD   x10, x10, x10
    ADD   x10, x10, x10
    SUB   x10, x10, x10

    ADDI  x11, x0,  1
    ADDI  x12, x0,  10
    ADDI  x11, x0,  2
    ADDI  x12, x0,  20
    ADDI  x11, x0,  3
    ADDI  x12, x0,  30
    ADD   x13, x11, x12

    ADDI  x14, x0,  60
    ADD   x15, x14, x14
    ADDI  x14, x0,  70
    ADD   x16, x14, x14

    ADDI  x17, x0,  1
    ADD   x17, x17, x17
    ADD   x17, x17, x17
    ADD   x17, x17, x17
    ADD   x17, x17, x17
    ADD   x17, x17, x17
    ADD   x17, x17, x17
    ADD   x17, x17, x17

    LUI   x18, 0x40000
    ADD   x18, x18, x18
    ADD   x18, x18, x18

    ADDI  x19, x0,  5
    ADD   x20, x19, x19
    LUI   x19, 0x00001
    ADD   x21, x19, x19
    AUIPC x19, 0
    SUB   x22, x19, x19
    ADDI  x19, x0,  9
    ADD   x23, x19, x19

    ADDI  x24, x0,  1000
    ADDI  x24, x0,  5
    ADD   x25, x24, x0

    ADDI  x26, x0,  2000
    ADDI  x26, x0,  6
    ADDI  x27, x0,  0
    ADD   x28, x26, x0

    ADDI  x29, x0,  100
    ADDI  x29, x0,  200
    ADDI  x29, x0,  7
    ADD   x30, x29, x0

    ADDI  x31, x0,  1000
    ADDI  x31, x0,  1
    ADDI  x1,  x0,  10
    SUB   x2,  x1,  x31

    ADDI  x3,  x0,  500
    ADDI  x4,  x0,  600
    ADDI  x3,  x0,  3
    ADDI  x4,  x0,  4
    ADD   x5,  x3,  x4

    ADDI  x6,  x0,  700
    ADDI  x7,  x0,  800
    ADDI  x7,  x0,  8
    ADDI  x6,  x0,  6
    SUB   x8,  x6,  x7

    LUI   x9,  0x0FFFF
    ADDI  x9,  x0,  9
    ADD   x10, x9,  x0

    AUIPC x11, 0
    ADDI  x11, x0,  11
    ADD   x12, x11, x0

    ADDI  x13, x0,  13
    LUI   x13, 0x00003
    ADD   x14, x13, x0

    ADDI  x0,  x0,  2047
    ADDI  x0,  x0,  -2048
    ADD   x0,  x1,  x1
    SUB   x0,  x0,  x1
    LUI   x0,  0xFFFFF
    AUIPC x0,  0xFFFFF

    ADDI  x15, x0,  0
    ADD   x16, x0,  x0
    SUB   x17, x0,  x0

    ADDI  x0,  x0,  1234
    ADDI  x18, x0,  0
    ADDI  x19, x0,  0
    ADDI  x20, x0,  0
    ADDI  x21, x0,  0

    ADDI  x0,  x0,  1
    ADDI  x0,  x0,  2
    ADDI  x0,  x0,  3
    ADDI  x0,  x0,  4
    ADDI  x0,  x0,  5
    ADDI  x0,  x0,  6
    ADDI  x0,  x0,  7
    ADDI  x0,  x0,  8
    ADD   x22, x0,  x0

    ADDI  x23, x0,  777
    ADD   x0,  x23, x23
    ADD   x24, x0,  x23

    ADDI  x25, x0,  50
    ADDI  x0,  x0,  60
    ADDI  x26, x25, 0

    ADDI  x27, x0,  123
    SUB   x28, x27, x0
    SUB   x29, x0,  x27
    ADD   x30, x0,  x27

    ADD   x0,  x0,  x0
    SUB   x0,  x0,  x0
    ADDI  x0,  x0,  0
    ADDI  x31, x0,  0

    ADDI  x1,  x0,  1
    ADDI  x2,  x1,  1
    ADDI  x3,  x0,  1
    ADDI  x4,  x3,  1
    ADDI  x5,  x0,  0
    ADDI  x6,  x0,  1
    ADDI  x7,  x6,  1
    ADDI  x8,  x0,  0
    ADDI  x9,  x0,  0
    ADDI  x10, x0,  1
    ADDI  x11, x10, 1

    ADDI  x12, x0,  3
    SUB   x13, x0,  x12
    ADDI  x14, x0,  0
    ADDI  x15, x0,  3
    SUB   x16, x0,  x15

    ADDI  x17, x0,  9
    ADD   x18, x17, x17
    ADDI  x19, x0,  0
    ADDI  x20, x0,  9
    ADD   x21, x20, x20

    ADDI  x22, x0,  111
    ADDI  x22, x0,  222
    ADDI  x23, x0,  0
    ADDI  x24, x0,  333
    ADDI  x24, x0,  444

    LUI   x25, 0x00007
    ADDI  x25, x0,  25
    ADDI  x26, x0,  0
    ADDI  x27, x0,  27
    LUI   x27, 0x00007

    AUIPC x28, 0
    ADDI  x28, x0,  28
    ADDI  x29, x0,  0
    ADDI  x30, x0,  30
    AUIPC x30, 0
    AUIPC x31, 0
    SUB   x1,  x31, x30

    ADDI  x2,  x0,  60
    ADD   x3,  x2,  x2
    ADDI  x2,  x0,  0

    ADDI  x0,  x0,  99
    ADDI  x4,  x0,  0
    ADDI  x5,  x0,  0
    ADD   x0,  x3,  x3
    ADD   x6,  x0,  x0

    ADDI  x7,  x0,  71
    ADDI  x8,  x0,  82
    ADDI  x9,  x0,  93
    ADDI  x10, x0,  104
    ADDI  x11, x0,  115
    ADDI  x12, x0,  126
    ADDI  x13, x0,  137
    ADDI  x14, x0,  148

    ADDI  x15, x0,  1
    ADD   x16, x15, x15
    ADD   x17, x16, x16
    ADD   x18, x17, x17
    ADD   x19, x18, x18
    ADD   x20, x19, x19
    ADD   x21, x20, x20
    ADD   x22, x21, x21

    ADDI  x23, x0,  1
    ADD   x24, x23, x23
    ADDI  x25, x0,  100
    ADD   x26, x24, x24
    ADDI  x27, x0,  200
    ADD   x28, x26, x26
    ADDI  x29, x0,  300
    ADD   x30, x28, x28

    ADDI  x1,  x0,  1
    ADDI  x9,  x0,  900
    ADD   x2,  x1,  x1
    ADDI  x10, x0,  901
    ADD   x3,  x2,  x2
    ADDI  x11, x0,  902
    ADD   x4,  x3,  x3
    ADDI  x12, x0,  903
    ADD   x5,  x4,  x4
    ADDI  x13, x0,  904
    ADD   x6,  x5,  x5
    ADDI  x14, x0,  905
    ADD   x7,  x6,  x6
    ADDI  x15, x0,  906
    ADD   x8,  x7,  x7

    ADDI  x16, x0,  1
    ADDI  x17, x0,  3
    ADD   x18, x16, x16
    ADD   x19, x17, x17
    ADD   x20, x18, x18
    ADD   x21, x19, x19
    ADD   x22, x20, x20
    ADD   x23, x21, x21
    SUB   x24, x23, x22

    ADDI  x25, x0,  1
    ADDI  x26, x0,  2
    ADDI  x27, x0,  4
    ADDI  x28, x0,  8
    ADDI  x29, x0,  16
    ADDI  x30, x0,  32
    ADDI  x31, x0,  64
    ADDI  x1,  x0,  128
    ADD   x2,  x25, x26
    ADD   x3,  x27, x28
    ADD   x4,  x29, x30
    ADD   x5,  x31, x1
    ADD   x6,  x2,  x3
    ADD   x7,  x4,  x5
    ADD   x8,  x6,  x7

    SUB   x9,  x8,  x25
    SUB   x10, x9,  x26
    SUB   x11, x10, x27
    SUB   x12, x11, x28
    SUB   x13, x12, x29
    SUB   x14, x13, x30
    SUB   x15, x14, x31
    SUB   x16, x15, x1

    ADDI  x17, x0,  1
    ADDI  x17, x0,  2
    ADDI  x17, x0,  3
    ADDI  x17, x0,  4
    ADDI  x17, x0,  5
    ADDI  x17, x0,  6
    ADDI  x17, x0,  7
    ADDI  x17, x0,  8
    ADD   x18, x17, x0

    ADDI  x19, x0,  1000
    ADD   x20, x19, x0
    ADD   x21, x19, x0
    ADD   x22, x19, x0
    ADD   x23, x19, x0
    ADD   x24, x19, x0
    ADD   x25, x19, x0
    ADDI  x19, x0,  0

    ADDI  x1,  x0,  257
    ADDI  x2,  x0,  258
    ADDI  x3,  x0,  259
    ADDI  x4,  x0,  260
    ADDI  x5,  x0,  261
    ADDI  x6,  x0,  262
    ADDI  x7,  x0,  263
    ADDI  x8,  x0,  264
    ADDI  x9,  x0,  265
    ADDI  x10, x0,  266
    ADDI  x11, x0,  267
    ADDI  x12, x0,  268
    ADDI  x13, x0,  269
    ADDI  x14, x0,  270
    ADDI  x15, x0,  271
    ADDI  x16, x0,  272
    ADDI  x17, x0,  273
    ADDI  x18, x0,  274
    ADDI  x19, x0,  275
    ADDI  x20, x0,  276
    ADDI  x21, x0,  277
    ADDI  x22, x0,  278
    ADDI  x23, x0,  279
    ADDI  x24, x0,  280
    ADDI  x25, x0,  281
    ADDI  x26, x0,  282
    ADDI  x27, x0,  283
    ADDI  x28, x0,  284
    ADDI  x29, x0,  285
    ADDI  x30, x0,  286
    ADDI  x31, x0,  287

    ADDI  x2,  x1,  -256
    ADDI  x3,  x2,  0
    ADDI  x4,  x3,  1
    ADDI  x5,  x4,  1
    ADDI  x6,  x5,  1
    ADDI  x7,  x6,  1
    ADDI  x8,  x7,  1
    ADDI  x9,  x8,  1
    ADDI  x10, x9,  1
    ADDI  x11, x10, 1
    ADDI  x12, x11, 1
    ADDI  x13, x12, 1
    ADDI  x14, x13, 1
    ADDI  x15, x14, 1
    ADDI  x16, x15, 1
    ADDI  x17, x16, 1
    ADDI  x18, x17, 1
    ADDI  x19, x18, 1
    ADDI  x20, x19, 1
    ADDI  x21, x20, 1
    ADDI  x22, x21, 1
    ADDI  x23, x22, 1
    ADDI  x24, x23, 1
    ADDI  x25, x24, 1
    ADDI  x26, x25, 1
    ADDI  x27, x26, 1
    ADDI  x28, x27, 1
    ADDI  x29, x28, 1
    ADDI  x30, x29, 1
    ADDI  x31, x30, 1

    ADDI  x1,  x0,  0
    ADD   x1,  x1,  x2
    ADD   x1,  x1,  x3
    ADD   x1,  x1,  x4
    ADD   x1,  x1,  x5
    ADD   x1,  x1,  x6
    ADD   x1,  x1,  x7
    ADD   x1,  x1,  x8
    ADD   x1,  x1,  x9
    ADD   x1,  x1,  x10
    ADD   x1,  x1,  x11
    ADD   x1,  x1,  x12
    ADD   x1,  x1,  x13
    ADD   x1,  x1,  x14
    ADD   x1,  x1,  x15
    ADD   x1,  x1,  x16
    ADD   x1,  x1,  x17
    ADD   x1,  x1,  x18
    ADD   x1,  x1,  x19
    ADD   x1,  x1,  x20
    ADD   x1,  x1,  x21
    ADD   x1,  x1,  x22
    ADD   x1,  x1,  x23
    ADD   x1,  x1,  x24
    ADD   x1,  x1,  x25
    ADD   x1,  x1,  x26
    ADD   x1,  x1,  x27
    ADD   x1,  x1,  x28
    ADD   x1,  x1,  x29
    ADD   x1,  x1,  x30
    ADD   x1,  x1,  x31

    ADDI  x1,  x0,  1000
    ADDI  x2,  x0,  7
    ADD   x3,  x1,  x2
    SUB   x4,  x1,  x2

    ADD   x5,  x2,  x1
    SUB   x6,  x2,  x1

    SUB   x7,  x0,  x1
    ADD   x8,  x0,  x1
    ADD   x9,  x7,  x8

    ADDI  x10, x1,  7
    ADD   x11, x1,  x2
    SUB   x12, x10, x11

    LUI   x13, 0x00021
    AUIPC x14, 0x00021
    SUB   x15, x14, x13
    AUIPC x16, 0
    SUB   x17, x16, x15

    LUI   x18, 0
    ADDI  x19, x0,  0
    SUB   x20, x18, x19

    LUI   x21, 0x00001
    ADDI  x22, x21, 0
    ADD   x23, x21, x0
    SUB   x24, x21, x0
    SUB   x25, x22, x23
    SUB   x26, x23, x24

    LUI   x1,  0x12345
    ADDI  x2,  x1,  0x678
    ADDI  x3,  x0,  -1
    ADD   x4,  x2,  x3
    SUB   x5,  x2,  x4
    LUI   x6,  0x80000
    ADD   x7,  x6,  x3
    SUB   x8,  x7,  x6
    ADD   x9,  x8,  x8
    SUB   x10, x9,  x8
    AUIPC x11, 0
    ADDI  x12, x11, 2047
    AUIPC x13, 0
    SUB   x14, x12, x13
    ADDI  x15, x0,  -2048
    ADD   x16, x15, x15
    SUB   x17, x0,  x16
    LUI   x18, 0x00001
    SUB   x19, x17, x18
    ADDI  x20, x0,  2047
    ADD   x21, x20, x20
    ADD   x22, x21, x20
    SUB   x23, x22, x21
    SUB   x24, x23, x20
    LUI   x25, 0xFFFFF
    ADDI  x26, x25, -1
    ADDI  x27, x25, 2047
    SUB   x28, x27, x26
    ADD   x29, x28, x28
    ADD   x30, x29, x29
    ADD   x31, x30, x30
    SUB   x31, x31, x30
    SUB   x31, x31, x29
    SUB   x31, x31, x28
    SUB   x31, x31, x28

    LUI   x1,  0xDEADC
    ADDI  x1,  x1,  -273
    LUI   x2,  0xC0FFF
    ADDI  x2,  x2,  -493
    ADD   x3,  x1,  x2
    SUB   x4,  x1,  x2
    SUB   x5,  x2,  x1

    LUI   x6,  0xCAFEC
    ADDI  x6,  x6,  -1346
    LUI   x7,  0x8BADF
    ADDI  x7,  x7,  13
    ADD   x8,  x6,  x7
    SUB   x9,  x6,  x7
    SUB   x10, x7,  x6

    LUI   x11, 0x6A09E
    ADDI  x11, x11, 1639
    LUI   x12, 0x3C6EF
    ADDI  x12, x12, 882
    ADD   x13, x11, x12
    SUB   x14, x11, x12
    SUB   x15, x12, x11

    LUI   x16, 0x9E378
    ADDI  x16, x16, -1607
    LUI   x17, 0x4A387
    ADDI  x17, x17, -794
    ADD   x18, x16, x17
    SUB   x19, x16, x17
    SUB   x20, x17, x16

    LUI   x21, 0xF0E1D
    ADDI  x21, x21, 707
    LUI   x22, 0x0F1E3
    ADDI  x22, x22, -708
    ADD   x23, x21, x22
    SUB   x24, x21, x22
    SUB   x25, x22, x21

    LUI   x26, 0xFEEE0
    ADDI  x26, x26, -1330
    LUI   x27, 0x1BADB
    ADDI  x27, x27, 2
    ADD   x28, x26, x27
    SUB   x29, x26, x27
    SUB   x30, x27, x26

    ADD   x31, x1,  x2
    SUB   x31, x31, x2
    SUB   x31, x31, x1

    SUB   x30, x1,  x2
    ADD   x30, x30, x2

    ADDI  x28, x0,  0
    ADD   x28, x28, x1
    ADD   x28, x28, x2
    ADD   x28, x28, x6
    ADD   x28, x28, x7
    ADD   x28, x28, x11
    ADD   x28, x28, x16

    SUB   x28, x28, x16
    SUB   x28, x28, x11
    SUB   x28, x28, x7
    SUB   x28, x28, x6
    SUB   x28, x28, x2
    SUB   x28, x28, x1

_end:
    J _end
