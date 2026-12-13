/* c_branch.S : BK-Forge SoC test program */
    .section .text
    .global _start
_start:

    c.li    x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.li    x3, 0

    c.li    x8, 0
    c.beqz  x8, cbeqz_11_t
    c.mv    x17, x7
cbeqz_11_t:
    c.li    x18, 11
    c.li    x9, 1
    c.beqz  x9, cbeqz_11_n
    c.li    x19, 12
    c.j     cbeqz_11_d
cbeqz_11_n:
    c.mv    x20, x7
cbeqz_11_d:
    c.li    x23, 13

    c.li    x8, 1
    c.beqz  x8, cbeqz_v_1
    c.li    x24, 1
    c.j     cbeqz_v_1_d
cbeqz_v_1:
    c.mv    x25, x7
cbeqz_v_1_d:
    c.li    x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.beqz  x9, cbeqz_v_2
    c.li    x24, 2
    c.j     cbeqz_v_2_d
cbeqz_v_2:
    c.mv    x25, x7
cbeqz_v_2_d:
    c.li    x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.beqz  x10, cbeqz_v_3
    c.li    x24, 3
    c.j     cbeqz_v_3_d
cbeqz_v_3:
    c.mv    x25, x7
cbeqz_v_3_d:
    c.li    x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.beqz  x11, cbeqz_v_4
    c.li    x24, 4
    c.j     cbeqz_v_4_d
cbeqz_v_4:
    c.mv    x25, x7
cbeqz_v_4_d:
    c.li    x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.beqz  x12, cbeqz_v_5
    c.li    x24, 5
    c.j     cbeqz_v_5_d
cbeqz_v_5:
    c.mv    x25, x7
cbeqz_v_5_d:
    c.li    x13, 1
    c.beqz  x13, cbeqz_v_6
    c.li    x24, 6
    c.j     cbeqz_v_6_d
cbeqz_v_6:
    c.mv    x25, x7
cbeqz_v_6_d:
    c.li    x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.beqz  x14, cbeqz_v_7
    c.li    x24, 7
    c.j     cbeqz_v_7_d
cbeqz_v_7:
    c.mv    x25, x7
cbeqz_v_7_d:
    c.li    x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.beqz  x15, cbeqz_v_8
    c.li    x24, 8
    c.j     cbeqz_v_8_d
cbeqz_v_8:
    c.mv    x25, x7
cbeqz_v_8_d:
    c.li    x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.beqz  x8, cbeqz_v_9
    c.li    x24, 9
    c.j     cbeqz_v_9_d
cbeqz_v_9:
    c.mv    x25, x7
cbeqz_v_9_d:
    c.li    x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.beqz  x9, cbeqz_v_10
    c.li    x24, 10
    c.j     cbeqz_v_10_d
cbeqz_v_10:
    c.mv    x25, x7
cbeqz_v_10_d:

    c.li    x8, -1
    c.addi   x8, 1
    c.beqz  x8, cbeqz_z_11
    c.mv    x26, x7
cbeqz_z_11:
    c.li    x27, 1
    c.li    x8, 1
    c.addi   x8, -1
    c.beqz  x8, cbeqz_z_12
    c.mv    x26, x7
cbeqz_z_12:
    c.li    x27, 2
    c.li    x8, 1
    c.slli   x8, 31
    c.slli   x8, 1
    c.beqz  x8, cbeqz_z_13
    c.mv    x26, x7
cbeqz_z_13:
    c.li    x27, 3
    c.li    x8, -1
    c.srli   x8, 31
    c.srli   x8, 1
    c.beqz  x8, cbeqz_z_14
    c.mv    x26, x7
cbeqz_z_14:
    c.li    x27, 4
    c.li    x8, 21
    c.andi   x8, 0
    c.beqz  x8, cbeqz_z_15
    c.mv    x26, x7
cbeqz_z_15:
    c.li    x27, 5
    c.li    x8, 21
    c.mv    x9, x8
    c.xor   x8, x9
    c.beqz  x8, cbeqz_z_16
    c.mv    x26, x7
cbeqz_z_16:
    c.li    x27, 6
    c.li    x8, 21
    c.mv    x9, x8
    c.sub   x8, x9
    c.beqz  x8, cbeqz_z_17
    c.mv    x26, x7
cbeqz_z_17:
    c.li    x27, 7

    c.li    x8, 0
    c.li    x9, 9
    c.li    x10, 10
    c.li    x11, 11
    c.li    x12, 12
    c.li    x13, 13
    c.li    x14, 14
    c.li    x15, 15
    c.beqz  x8, cbeqz_oh_18
    c.mv    x29, x7
    c.j     cbeqz_oh_18_d
cbeqz_oh_18:
    c.li    x30, 8
cbeqz_oh_18_d:
    c.beqz  x9, cbeqz_oh_19
    c.li    x28, 9
    c.j     cbeqz_oh_19_d
cbeqz_oh_19:
    c.mv    x31, x7
cbeqz_oh_19_d:
    c.beqz  x10, cbeqz_oh_20
    c.li    x28, 10
    c.j     cbeqz_oh_20_d
cbeqz_oh_20:
    c.mv    x31, x7
cbeqz_oh_20_d:
    c.beqz  x11, cbeqz_oh_21
    c.li    x28, 11
    c.j     cbeqz_oh_21_d
cbeqz_oh_21:
    c.mv    x31, x7
cbeqz_oh_21_d:
    c.beqz  x12, cbeqz_oh_22
    c.li    x28, 12
    c.j     cbeqz_oh_22_d
cbeqz_oh_22:
    c.mv    x31, x7
cbeqz_oh_22_d:
    c.beqz  x13, cbeqz_oh_23
    c.li    x28, 13
    c.j     cbeqz_oh_23_d
cbeqz_oh_23:
    c.mv    x31, x7
cbeqz_oh_23_d:
    c.beqz  x14, cbeqz_oh_24
    c.li    x28, 14
    c.j     cbeqz_oh_24_d
cbeqz_oh_24:
    c.mv    x31, x7
cbeqz_oh_24_d:
    c.beqz  x15, cbeqz_oh_25
    c.li    x28, 15
    c.j     cbeqz_oh_25_d
cbeqz_oh_25:
    c.mv    x31, x7
cbeqz_oh_25_d:
    c.li    x8, 8
    c.li    x9, 0
    c.li    x10, 10
    c.li    x11, 11
    c.li    x12, 12
    c.li    x13, 13
    c.li    x14, 14
    c.li    x15, 15
    c.beqz  x8, cbeqz_oh_26
    c.li    x28, 8
    c.j     cbeqz_oh_26_d
cbeqz_oh_26:
    c.mv    x31, x7
cbeqz_oh_26_d:
    c.beqz  x9, cbeqz_oh_27
    c.mv    x29, x7
    c.j     cbeqz_oh_27_d
cbeqz_oh_27:
    c.li    x30, 9
cbeqz_oh_27_d:
    c.beqz  x10, cbeqz_oh_28
    c.li    x28, 10
    c.j     cbeqz_oh_28_d
cbeqz_oh_28:
    c.mv    x31, x7
cbeqz_oh_28_d:
    c.beqz  x11, cbeqz_oh_29
    c.li    x28, 11
    c.j     cbeqz_oh_29_d
cbeqz_oh_29:
    c.mv    x31, x7
cbeqz_oh_29_d:
    c.beqz  x12, cbeqz_oh_30
    c.li    x28, 12
    c.j     cbeqz_oh_30_d
cbeqz_oh_30:
    c.mv    x31, x7
cbeqz_oh_30_d:
    c.beqz  x13, cbeqz_oh_31
    c.li    x28, 13
    c.j     cbeqz_oh_31_d
cbeqz_oh_31:
    c.mv    x31, x7
cbeqz_oh_31_d:
    c.beqz  x14, cbeqz_oh_32
    c.li    x28, 14
    c.j     cbeqz_oh_32_d
cbeqz_oh_32:
    c.mv    x31, x7
cbeqz_oh_32_d:
    c.beqz  x15, cbeqz_oh_33
    c.li    x28, 15
    c.j     cbeqz_oh_33_d
cbeqz_oh_33:
    c.mv    x31, x7
cbeqz_oh_33_d:
    c.li    x8, 8
    c.li    x9, 9
    c.li    x10, 0
    c.li    x11, 11
    c.li    x12, 12
    c.li    x13, 13
    c.li    x14, 14
    c.li    x15, 15
    c.beqz  x8, cbeqz_oh_34
    c.li    x28, 8
    c.j     cbeqz_oh_34_d
cbeqz_oh_34:
    c.mv    x31, x7
cbeqz_oh_34_d:
    c.beqz  x9, cbeqz_oh_35
    c.li    x28, 9
    c.j     cbeqz_oh_35_d
cbeqz_oh_35:
    c.mv    x31, x7
cbeqz_oh_35_d:
    c.beqz  x10, cbeqz_oh_36
    c.mv    x29, x7
    c.j     cbeqz_oh_36_d
cbeqz_oh_36:
    c.li    x30, 10
cbeqz_oh_36_d:
    c.beqz  x11, cbeqz_oh_37
    c.li    x28, 11
    c.j     cbeqz_oh_37_d
cbeqz_oh_37:
    c.mv    x31, x7
cbeqz_oh_37_d:
    c.beqz  x12, cbeqz_oh_38
    c.li    x28, 12
    c.j     cbeqz_oh_38_d
cbeqz_oh_38:
    c.mv    x31, x7
cbeqz_oh_38_d:
    c.beqz  x13, cbeqz_oh_39
    c.li    x28, 13
    c.j     cbeqz_oh_39_d
cbeqz_oh_39:
    c.mv    x31, x7
cbeqz_oh_39_d:
    c.beqz  x14, cbeqz_oh_40
    c.li    x28, 14
    c.j     cbeqz_oh_40_d
cbeqz_oh_40:
    c.mv    x31, x7
cbeqz_oh_40_d:
    c.beqz  x15, cbeqz_oh_41
    c.li    x28, 15
    c.j     cbeqz_oh_41_d
cbeqz_oh_41:
    c.mv    x31, x7
cbeqz_oh_41_d:
    c.li    x8, 8
    c.li    x9, 9
    c.li    x10, 10
    c.li    x11, 0
    c.li    x12, 12
    c.li    x13, 13
    c.li    x14, 14
    c.li    x15, 15
    c.beqz  x8, cbeqz_oh_42
    c.li    x28, 8
    c.j     cbeqz_oh_42_d
cbeqz_oh_42:
    c.mv    x31, x7
cbeqz_oh_42_d:
    c.beqz  x9, cbeqz_oh_43
    c.li    x28, 9
    c.j     cbeqz_oh_43_d
cbeqz_oh_43:
    c.mv    x31, x7
cbeqz_oh_43_d:
    c.beqz  x10, cbeqz_oh_44
    c.li    x28, 10
    c.j     cbeqz_oh_44_d
cbeqz_oh_44:
    c.mv    x31, x7
cbeqz_oh_44_d:
    c.beqz  x11, cbeqz_oh_45
    c.mv    x29, x7
    c.j     cbeqz_oh_45_d
cbeqz_oh_45:
    c.li    x30, 11
cbeqz_oh_45_d:
    c.beqz  x12, cbeqz_oh_46
    c.li    x28, 12
    c.j     cbeqz_oh_46_d
cbeqz_oh_46:
    c.mv    x31, x7
cbeqz_oh_46_d:
    c.beqz  x13, cbeqz_oh_47
    c.li    x28, 13
    c.j     cbeqz_oh_47_d
cbeqz_oh_47:
    c.mv    x31, x7
cbeqz_oh_47_d:
    c.beqz  x14, cbeqz_oh_48
    c.li    x28, 14
    c.j     cbeqz_oh_48_d
cbeqz_oh_48:
    c.mv    x31, x7
cbeqz_oh_48_d:
    c.beqz  x15, cbeqz_oh_49
    c.li    x28, 15
    c.j     cbeqz_oh_49_d
cbeqz_oh_49:
    c.mv    x31, x7
cbeqz_oh_49_d:
    c.li    x8, 8
    c.li    x9, 9
    c.li    x10, 10
    c.li    x11, 11
    c.li    x12, 0
    c.li    x13, 13
    c.li    x14, 14
    c.li    x15, 15
    c.beqz  x8, cbeqz_oh_50
    c.li    x28, 8
    c.j     cbeqz_oh_50_d
cbeqz_oh_50:
    c.mv    x31, x7
cbeqz_oh_50_d:
    c.beqz  x9, cbeqz_oh_51
    c.li    x28, 9
    c.j     cbeqz_oh_51_d
cbeqz_oh_51:
    c.mv    x31, x7
cbeqz_oh_51_d:
    c.beqz  x10, cbeqz_oh_52
    c.li    x28, 10
    c.j     cbeqz_oh_52_d
cbeqz_oh_52:
    c.mv    x31, x7
cbeqz_oh_52_d:
    c.beqz  x11, cbeqz_oh_53
    c.li    x28, 11
    c.j     cbeqz_oh_53_d
cbeqz_oh_53:
    c.mv    x31, x7
cbeqz_oh_53_d:
    c.beqz  x12, cbeqz_oh_54
    c.mv    x29, x7
    c.j     cbeqz_oh_54_d
cbeqz_oh_54:
    c.li    x30, 12
cbeqz_oh_54_d:
    c.beqz  x13, cbeqz_oh_55
    c.li    x28, 13
    c.j     cbeqz_oh_55_d
cbeqz_oh_55:
    c.mv    x31, x7
cbeqz_oh_55_d:
    c.beqz  x14, cbeqz_oh_56
    c.li    x28, 14
    c.j     cbeqz_oh_56_d
cbeqz_oh_56:
    c.mv    x31, x7
cbeqz_oh_56_d:
    c.beqz  x15, cbeqz_oh_57
    c.li    x28, 15
    c.j     cbeqz_oh_57_d
cbeqz_oh_57:
    c.mv    x31, x7
cbeqz_oh_57_d:
    c.li    x8, 8
    c.li    x9, 9
    c.li    x10, 10
    c.li    x11, 11
    c.li    x12, 12
    c.li    x13, 0
    c.li    x14, 14
    c.li    x15, 15
    c.beqz  x8, cbeqz_oh_58
    c.li    x28, 8
    c.j     cbeqz_oh_58_d
cbeqz_oh_58:
    c.mv    x31, x7
cbeqz_oh_58_d:
    c.beqz  x9, cbeqz_oh_59
    c.li    x28, 9
    c.j     cbeqz_oh_59_d
cbeqz_oh_59:
    c.mv    x31, x7
cbeqz_oh_59_d:
    c.beqz  x10, cbeqz_oh_60
    c.li    x28, 10
    c.j     cbeqz_oh_60_d
cbeqz_oh_60:
    c.mv    x31, x7
cbeqz_oh_60_d:
    c.beqz  x11, cbeqz_oh_61
    c.li    x28, 11
    c.j     cbeqz_oh_61_d
cbeqz_oh_61:
    c.mv    x31, x7
cbeqz_oh_61_d:
    c.beqz  x12, cbeqz_oh_62
    c.li    x28, 12
    c.j     cbeqz_oh_62_d
cbeqz_oh_62:
    c.mv    x31, x7
cbeqz_oh_62_d:
    c.beqz  x13, cbeqz_oh_63
    c.mv    x29, x7
    c.j     cbeqz_oh_63_d
cbeqz_oh_63:
    c.li    x30, 13
cbeqz_oh_63_d:
    c.beqz  x14, cbeqz_oh_64
    c.li    x28, 14
    c.j     cbeqz_oh_64_d
cbeqz_oh_64:
    c.mv    x31, x7
cbeqz_oh_64_d:
    c.beqz  x15, cbeqz_oh_65
    c.li    x28, 15
    c.j     cbeqz_oh_65_d
cbeqz_oh_65:
    c.mv    x31, x7
cbeqz_oh_65_d:
    c.li    x8, 8
    c.li    x9, 9
    c.li    x10, 10
    c.li    x11, 11
    c.li    x12, 12
    c.li    x13, 13
    c.li    x14, 0
    c.li    x15, 15
    c.beqz  x8, cbeqz_oh_66
    c.li    x28, 8
    c.j     cbeqz_oh_66_d
cbeqz_oh_66:
    c.mv    x31, x7
cbeqz_oh_66_d:
    c.beqz  x9, cbeqz_oh_67
    c.li    x28, 9
    c.j     cbeqz_oh_67_d
cbeqz_oh_67:
    c.mv    x31, x7
cbeqz_oh_67_d:
    c.beqz  x10, cbeqz_oh_68
    c.li    x28, 10
    c.j     cbeqz_oh_68_d
cbeqz_oh_68:
    c.mv    x31, x7
cbeqz_oh_68_d:
    c.beqz  x11, cbeqz_oh_69
    c.li    x28, 11
    c.j     cbeqz_oh_69_d
cbeqz_oh_69:
    c.mv    x31, x7
cbeqz_oh_69_d:
    c.beqz  x12, cbeqz_oh_70
    c.li    x28, 12
    c.j     cbeqz_oh_70_d
cbeqz_oh_70:
    c.mv    x31, x7
cbeqz_oh_70_d:
    c.beqz  x13, cbeqz_oh_71
    c.li    x28, 13
    c.j     cbeqz_oh_71_d
cbeqz_oh_71:
    c.mv    x31, x7
cbeqz_oh_71_d:
    c.beqz  x14, cbeqz_oh_72
    c.mv    x29, x7
    c.j     cbeqz_oh_72_d
cbeqz_oh_72:
    c.li    x30, 14
cbeqz_oh_72_d:
    c.beqz  x15, cbeqz_oh_73
    c.li    x28, 15
    c.j     cbeqz_oh_73_d
cbeqz_oh_73:
    c.mv    x31, x7
cbeqz_oh_73_d:
    c.li    x8, 8
    c.li    x9, 9
    c.li    x10, 10
    c.li    x11, 11
    c.li    x12, 12
    c.li    x13, 13
    c.li    x14, 14
    c.li    x15, 0
    c.beqz  x8, cbeqz_oh_74
    c.li    x28, 8
    c.j     cbeqz_oh_74_d
cbeqz_oh_74:
    c.mv    x31, x7
cbeqz_oh_74_d:
    c.beqz  x9, cbeqz_oh_75
    c.li    x28, 9
    c.j     cbeqz_oh_75_d
cbeqz_oh_75:
    c.mv    x31, x7
cbeqz_oh_75_d:
    c.beqz  x10, cbeqz_oh_76
    c.li    x28, 10
    c.j     cbeqz_oh_76_d
cbeqz_oh_76:
    c.mv    x31, x7
cbeqz_oh_76_d:
    c.beqz  x11, cbeqz_oh_77
    c.li    x28, 11
    c.j     cbeqz_oh_77_d
cbeqz_oh_77:
    c.mv    x31, x7
cbeqz_oh_77_d:
    c.beqz  x12, cbeqz_oh_78
    c.li    x28, 12
    c.j     cbeqz_oh_78_d
cbeqz_oh_78:
    c.mv    x31, x7
cbeqz_oh_78_d:
    c.beqz  x13, cbeqz_oh_79
    c.li    x28, 13
    c.j     cbeqz_oh_79_d
cbeqz_oh_79:
    c.mv    x31, x7
cbeqz_oh_79_d:
    c.beqz  x14, cbeqz_oh_80
    c.li    x28, 14
    c.j     cbeqz_oh_80_d
cbeqz_oh_80:
    c.mv    x31, x7
cbeqz_oh_80_d:
    c.beqz  x15, cbeqz_oh_81
    c.mv    x29, x7
    c.j     cbeqz_oh_81_d
cbeqz_oh_81:
    c.li    x30, 15
cbeqz_oh_81_d:

    c.li    x8, 1
    c.addi  x8, -1
    c.beqz  x8, cbeqz_raw_82
    c.mv    x17, x7
cbeqz_raw_82:
    c.li    x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.li    x8, 2
    c.addi  x8, -2
    c.nop
    c.beqz  x8, cbeqz_raw_83
    c.mv    x17, x7
cbeqz_raw_83:
    c.li    x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.li    x8, 3
    c.addi  x8, -3
    c.nop
    c.nop
    c.beqz  x8, cbeqz_raw_84
    c.mv    x17, x7
cbeqz_raw_84:
    c.li    x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.li    x8, 4
    c.addi  x8, -4
    c.nop
    c.nop
    c.nop
    c.beqz  x8, cbeqz_raw_85
    c.mv    x17, x7
cbeqz_raw_85:
    c.li    x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.li    x9, 0
    c.beqz  x9, cbeqz_war_86
    c.mv    x19, x7
cbeqz_war_86:
    c.li    x9, 5
    c.li    x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    c.slli  x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    c.slli  x20, 1
    c.li    x10, 7
    c.li    x10, 0
    c.beqz  x10, cbeqz_waw_87
    c.mv    x23, x7
cbeqz_waw_87:
    c.li    x24, 1
    c.slli  x24, 1
    c.addi  x24, 1
    c.slli  x24, 1
    c.addi  x24, 1
    c.slli  x24, 1
    c.addi  x24, 1
    c.slli  x24, 1
    c.slli  x24, 1
    c.slli  x24, 1

    c.li    x8, 1
    c.bnez  x8, cbnez_21_t
    c.mv    x17, x7
cbnez_21_t:
    c.li    x18, 21
    c.li    x9, 0
    c.bnez  x9, cbnez_21_n
    c.li    x19, 22
    c.j     cbnez_21_d
cbnez_21_n:
    c.mv    x20, x7
cbnez_21_d:
    c.li    x23, 23

    c.li    x8, 1
    c.bnez  x8, cbnez_v_88
    c.mv    x25, x7
cbnez_v_88:
    c.li    x24, 1
    c.li    x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.bnez  x9, cbnez_v_89
    c.mv    x25, x7
cbnez_v_89:
    c.li    x24, 2
    c.li    x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.bnez  x10, cbnez_v_90
    c.mv    x25, x7
cbnez_v_90:
    c.li    x24, 3
    c.li    x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.bnez  x11, cbnez_v_91
    c.mv    x25, x7
cbnez_v_91:
    c.li    x24, 4
    c.li    x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.slli  x12, 1
    c.bnez  x12, cbnez_v_92
    c.mv    x25, x7
cbnez_v_92:
    c.li    x24, 5
    c.li    x13, 1
    c.bnez  x13, cbnez_v_93
    c.mv    x25, x7
cbnez_v_93:
    c.li    x24, 6
    c.li    x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.addi  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.slli  x14, 1
    c.bnez  x14, cbnez_v_94
    c.mv    x25, x7
cbnez_v_94:
    c.li    x24, 7
    c.li    x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.bnez  x15, cbnez_v_95
    c.mv    x25, x7
cbnez_v_95:
    c.li    x24, 8
    c.li    x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.bnez  x8, cbnez_v_96
    c.mv    x25, x7
cbnez_v_96:
    c.li    x24, 9
    c.li    x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.bnez  x9, cbnez_v_97
    c.mv    x25, x7
cbnez_v_97:
    c.li    x24, 10

    c.li    x8, 0
    c.li    x9, 9
    c.li    x10, 10
    c.li    x11, 11
    c.li    x12, 12
    c.li    x13, 13
    c.li    x14, 14
    c.li    x15, 15
    c.bnez  x8, cbnez_oh_98
    c.li    x28, 8
    c.j     cbnez_oh_98_d
cbnez_oh_98:
    c.mv    x30, x7
cbnez_oh_98_d:
    c.bnez  x9, cbnez_oh_99
    c.mv    x29, x7
    c.j     cbnez_oh_99_d
cbnez_oh_99:
    c.li    x31, 9
cbnez_oh_99_d:
    c.bnez  x10, cbnez_oh_100
    c.mv    x29, x7
    c.j     cbnez_oh_100_d
cbnez_oh_100:
    c.li    x31, 10
cbnez_oh_100_d:
    c.bnez  x11, cbnez_oh_101
    c.mv    x29, x7
    c.j     cbnez_oh_101_d
cbnez_oh_101:
    c.li    x31, 11
cbnez_oh_101_d:
    c.bnez  x12, cbnez_oh_102
    c.mv    x29, x7
    c.j     cbnez_oh_102_d
cbnez_oh_102:
    c.li    x31, 12
cbnez_oh_102_d:
    c.bnez  x13, cbnez_oh_103
    c.mv    x29, x7
    c.j     cbnez_oh_103_d
cbnez_oh_103:
    c.li    x31, 13
cbnez_oh_103_d:
    c.bnez  x14, cbnez_oh_104
    c.mv    x29, x7
    c.j     cbnez_oh_104_d
cbnez_oh_104:
    c.li    x31, 14
cbnez_oh_104_d:
    c.bnez  x15, cbnez_oh_105
    c.mv    x29, x7
    c.j     cbnez_oh_105_d
cbnez_oh_105:
    c.li    x31, 15
cbnez_oh_105_d:
    c.li    x8, 8
    c.li    x9, 0
    c.li    x10, 10
    c.li    x11, 11
    c.li    x12, 12
    c.li    x13, 13
    c.li    x14, 14
    c.li    x15, 15
    c.bnez  x8, cbnez_oh_106
    c.mv    x29, x7
    c.j     cbnez_oh_106_d
cbnez_oh_106:
    c.li    x31, 8
cbnez_oh_106_d:
    c.bnez  x9, cbnez_oh_107
    c.li    x28, 9
    c.j     cbnez_oh_107_d
cbnez_oh_107:
    c.mv    x30, x7
cbnez_oh_107_d:
    c.bnez  x10, cbnez_oh_108
    c.mv    x29, x7
    c.j     cbnez_oh_108_d
cbnez_oh_108:
    c.li    x31, 10
cbnez_oh_108_d:
    c.bnez  x11, cbnez_oh_109
    c.mv    x29, x7
    c.j     cbnez_oh_109_d
cbnez_oh_109:
    c.li    x31, 11
cbnez_oh_109_d:
    c.bnez  x12, cbnez_oh_110
    c.mv    x29, x7
    c.j     cbnez_oh_110_d
cbnez_oh_110:
    c.li    x31, 12
cbnez_oh_110_d:
    c.bnez  x13, cbnez_oh_111
    c.mv    x29, x7
    c.j     cbnez_oh_111_d
cbnez_oh_111:
    c.li    x31, 13
cbnez_oh_111_d:
    c.bnez  x14, cbnez_oh_112
    c.mv    x29, x7
    c.j     cbnez_oh_112_d
cbnez_oh_112:
    c.li    x31, 14
cbnez_oh_112_d:
    c.bnez  x15, cbnez_oh_113
    c.mv    x29, x7
    c.j     cbnez_oh_113_d
cbnez_oh_113:
    c.li    x31, 15
cbnez_oh_113_d:
    c.li    x8, 8
    c.li    x9, 9
    c.li    x10, 0
    c.li    x11, 11
    c.li    x12, 12
    c.li    x13, 13
    c.li    x14, 14
    c.li    x15, 15
    c.bnez  x8, cbnez_oh_114
    c.mv    x29, x7
    c.j     cbnez_oh_114_d
cbnez_oh_114:
    c.li    x31, 8
cbnez_oh_114_d:
    c.bnez  x9, cbnez_oh_115
    c.mv    x29, x7
    c.j     cbnez_oh_115_d
cbnez_oh_115:
    c.li    x31, 9
cbnez_oh_115_d:
    c.bnez  x10, cbnez_oh_116
    c.li    x28, 10
    c.j     cbnez_oh_116_d
cbnez_oh_116:
    c.mv    x30, x7
cbnez_oh_116_d:
    c.bnez  x11, cbnez_oh_117
    c.mv    x29, x7
    c.j     cbnez_oh_117_d
cbnez_oh_117:
    c.li    x31, 11
cbnez_oh_117_d:
    c.bnez  x12, cbnez_oh_118
    c.mv    x29, x7
    c.j     cbnez_oh_118_d
cbnez_oh_118:
    c.li    x31, 12
cbnez_oh_118_d:
    c.bnez  x13, cbnez_oh_119
    c.mv    x29, x7
    c.j     cbnez_oh_119_d
cbnez_oh_119:
    c.li    x31, 13
cbnez_oh_119_d:
    c.bnez  x14, cbnez_oh_120
    c.mv    x29, x7
    c.j     cbnez_oh_120_d
cbnez_oh_120:
    c.li    x31, 14
cbnez_oh_120_d:
    c.bnez  x15, cbnez_oh_121
    c.mv    x29, x7
    c.j     cbnez_oh_121_d
cbnez_oh_121:
    c.li    x31, 15
cbnez_oh_121_d:
    c.li    x8, 8
    c.li    x9, 9
    c.li    x10, 10
    c.li    x11, 0
    c.li    x12, 12
    c.li    x13, 13
    c.li    x14, 14
    c.li    x15, 15
    c.bnez  x8, cbnez_oh_122
    c.mv    x29, x7
    c.j     cbnez_oh_122_d
cbnez_oh_122:
    c.li    x31, 8
cbnez_oh_122_d:
    c.bnez  x9, cbnez_oh_123
    c.mv    x29, x7
    c.j     cbnez_oh_123_d
cbnez_oh_123:
    c.li    x31, 9
cbnez_oh_123_d:
    c.bnez  x10, cbnez_oh_124
    c.mv    x29, x7
    c.j     cbnez_oh_124_d
cbnez_oh_124:
    c.li    x31, 10
cbnez_oh_124_d:
    c.bnez  x11, cbnez_oh_125
    c.li    x28, 11
    c.j     cbnez_oh_125_d
cbnez_oh_125:
    c.mv    x30, x7
cbnez_oh_125_d:
    c.bnez  x12, cbnez_oh_126
    c.mv    x29, x7
    c.j     cbnez_oh_126_d
cbnez_oh_126:
    c.li    x31, 12
cbnez_oh_126_d:
    c.bnez  x13, cbnez_oh_127
    c.mv    x29, x7
    c.j     cbnez_oh_127_d
cbnez_oh_127:
    c.li    x31, 13
cbnez_oh_127_d:
    c.bnez  x14, cbnez_oh_128
    c.mv    x29, x7
    c.j     cbnez_oh_128_d
cbnez_oh_128:
    c.li    x31, 14
cbnez_oh_128_d:
    c.bnez  x15, cbnez_oh_129
    c.mv    x29, x7
    c.j     cbnez_oh_129_d
cbnez_oh_129:
    c.li    x31, 15
cbnez_oh_129_d:
    c.li    x8, 8
    c.li    x9, 9
    c.li    x10, 10
    c.li    x11, 11
    c.li    x12, 0
    c.li    x13, 13
    c.li    x14, 14
    c.li    x15, 15
    c.bnez  x8, cbnez_oh_130
    c.mv    x29, x7
    c.j     cbnez_oh_130_d
cbnez_oh_130:
    c.li    x31, 8
cbnez_oh_130_d:
    c.bnez  x9, cbnez_oh_131
    c.mv    x29, x7
    c.j     cbnez_oh_131_d
cbnez_oh_131:
    c.li    x31, 9
cbnez_oh_131_d:
    c.bnez  x10, cbnez_oh_132
    c.mv    x29, x7
    c.j     cbnez_oh_132_d
cbnez_oh_132:
    c.li    x31, 10
cbnez_oh_132_d:
    c.bnez  x11, cbnez_oh_133
    c.mv    x29, x7
    c.j     cbnez_oh_133_d
cbnez_oh_133:
    c.li    x31, 11
cbnez_oh_133_d:
    c.bnez  x12, cbnez_oh_134
    c.li    x28, 12
    c.j     cbnez_oh_134_d
cbnez_oh_134:
    c.mv    x30, x7
cbnez_oh_134_d:
    c.bnez  x13, cbnez_oh_135
    c.mv    x29, x7
    c.j     cbnez_oh_135_d
cbnez_oh_135:
    c.li    x31, 13
cbnez_oh_135_d:
    c.bnez  x14, cbnez_oh_136
    c.mv    x29, x7
    c.j     cbnez_oh_136_d
cbnez_oh_136:
    c.li    x31, 14
cbnez_oh_136_d:
    c.bnez  x15, cbnez_oh_137
    c.mv    x29, x7
    c.j     cbnez_oh_137_d
cbnez_oh_137:
    c.li    x31, 15
cbnez_oh_137_d:
    c.li    x8, 8
    c.li    x9, 9
    c.li    x10, 10
    c.li    x11, 11
    c.li    x12, 12
    c.li    x13, 0
    c.li    x14, 14
    c.li    x15, 15
    c.bnez  x8, cbnez_oh_138
    c.mv    x29, x7
    c.j     cbnez_oh_138_d
cbnez_oh_138:
    c.li    x31, 8
cbnez_oh_138_d:
    c.bnez  x9, cbnez_oh_139
    c.mv    x29, x7
    c.j     cbnez_oh_139_d
cbnez_oh_139:
    c.li    x31, 9
cbnez_oh_139_d:
    c.bnez  x10, cbnez_oh_140
    c.mv    x29, x7
    c.j     cbnez_oh_140_d
cbnez_oh_140:
    c.li    x31, 10
cbnez_oh_140_d:
    c.bnez  x11, cbnez_oh_141
    c.mv    x29, x7
    c.j     cbnez_oh_141_d
cbnez_oh_141:
    c.li    x31, 11
cbnez_oh_141_d:
    c.bnez  x12, cbnez_oh_142
    c.mv    x29, x7
    c.j     cbnez_oh_142_d
cbnez_oh_142:
    c.li    x31, 12
cbnez_oh_142_d:
    c.bnez  x13, cbnez_oh_143
    c.li    x28, 13
    c.j     cbnez_oh_143_d
cbnez_oh_143:
    c.mv    x30, x7
cbnez_oh_143_d:
    c.bnez  x14, cbnez_oh_144
    c.mv    x29, x7
    c.j     cbnez_oh_144_d
cbnez_oh_144:
    c.li    x31, 14
cbnez_oh_144_d:
    c.bnez  x15, cbnez_oh_145
    c.mv    x29, x7
    c.j     cbnez_oh_145_d
cbnez_oh_145:
    c.li    x31, 15
cbnez_oh_145_d:
    c.li    x8, 8
    c.li    x9, 9
    c.li    x10, 10
    c.li    x11, 11
    c.li    x12, 12
    c.li    x13, 13
    c.li    x14, 0
    c.li    x15, 15
    c.bnez  x8, cbnez_oh_146
    c.mv    x29, x7
    c.j     cbnez_oh_146_d
cbnez_oh_146:
    c.li    x31, 8
cbnez_oh_146_d:
    c.bnez  x9, cbnez_oh_147
    c.mv    x29, x7
    c.j     cbnez_oh_147_d
cbnez_oh_147:
    c.li    x31, 9
cbnez_oh_147_d:
    c.bnez  x10, cbnez_oh_148
    c.mv    x29, x7
    c.j     cbnez_oh_148_d
cbnez_oh_148:
    c.li    x31, 10
cbnez_oh_148_d:
    c.bnez  x11, cbnez_oh_149
    c.mv    x29, x7
    c.j     cbnez_oh_149_d
cbnez_oh_149:
    c.li    x31, 11
cbnez_oh_149_d:
    c.bnez  x12, cbnez_oh_150
    c.mv    x29, x7
    c.j     cbnez_oh_150_d
cbnez_oh_150:
    c.li    x31, 12
cbnez_oh_150_d:
    c.bnez  x13, cbnez_oh_151
    c.mv    x29, x7
    c.j     cbnez_oh_151_d
cbnez_oh_151:
    c.li    x31, 13
cbnez_oh_151_d:
    c.bnez  x14, cbnez_oh_152
    c.li    x28, 14
    c.j     cbnez_oh_152_d
cbnez_oh_152:
    c.mv    x30, x7
cbnez_oh_152_d:
    c.bnez  x15, cbnez_oh_153
    c.mv    x29, x7
    c.j     cbnez_oh_153_d
cbnez_oh_153:
    c.li    x31, 15
cbnez_oh_153_d:
    c.li    x8, 8
    c.li    x9, 9
    c.li    x10, 10
    c.li    x11, 11
    c.li    x12, 12
    c.li    x13, 13
    c.li    x14, 14
    c.li    x15, 0
    c.bnez  x8, cbnez_oh_154
    c.mv    x29, x7
    c.j     cbnez_oh_154_d
cbnez_oh_154:
    c.li    x31, 8
cbnez_oh_154_d:
    c.bnez  x9, cbnez_oh_155
    c.mv    x29, x7
    c.j     cbnez_oh_155_d
cbnez_oh_155:
    c.li    x31, 9
cbnez_oh_155_d:
    c.bnez  x10, cbnez_oh_156
    c.mv    x29, x7
    c.j     cbnez_oh_156_d
cbnez_oh_156:
    c.li    x31, 10
cbnez_oh_156_d:
    c.bnez  x11, cbnez_oh_157
    c.mv    x29, x7
    c.j     cbnez_oh_157_d
cbnez_oh_157:
    c.li    x31, 11
cbnez_oh_157_d:
    c.bnez  x12, cbnez_oh_158
    c.mv    x29, x7
    c.j     cbnez_oh_158_d
cbnez_oh_158:
    c.li    x31, 12
cbnez_oh_158_d:
    c.bnez  x13, cbnez_oh_159
    c.mv    x29, x7
    c.j     cbnez_oh_159_d
cbnez_oh_159:
    c.li    x31, 13
cbnez_oh_159_d:
    c.bnez  x14, cbnez_oh_160
    c.mv    x29, x7
    c.j     cbnez_oh_160_d
cbnez_oh_160:
    c.li    x31, 14
cbnez_oh_160_d:
    c.bnez  x15, cbnez_oh_161
    c.li    x28, 15
    c.j     cbnez_oh_161_d
cbnez_oh_161:
    c.mv    x30, x7
cbnez_oh_161_d:

    c.li    x11, 0
    c.addi  x11, 1
    c.bnez  x11, cbnez_raw_162
    c.mv    x17, x7
cbnez_raw_162:
    c.li    x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.li    x11, 0
    c.addi  x11, 2
    c.nop
    c.bnez  x11, cbnez_raw_163
    c.mv    x17, x7
cbnez_raw_163:
    c.li    x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.li    x11, 0
    c.addi  x11, 3
    c.nop
    c.nop
    c.bnez  x11, cbnez_raw_164
    c.mv    x17, x7
cbnez_raw_164:
    c.li    x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.li    x11, 0
    c.addi  x11, 4
    c.nop
    c.nop
    c.nop
    c.bnez  x11, cbnez_raw_165
    c.mv    x17, x7
cbnez_raw_165:
    c.li    x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.li    x12, 3
    c.bnez  x12, cbnez_war_166
    c.mv    x19, x7
cbnez_war_166:
    c.li    x12, 0
    c.li    x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    c.slli  x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    c.slli  x20, 1
    c.slli  x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    c.slli  x20, 1

    c.j     cj_31_a
    c.mv    x17, x7
cj_31_c:
    c.li    x26, 1
    c.slli  x26, 1
    c.slli  x26, 1
    c.slli  x26, 1
    c.slli  x26, 1
    c.slli  x26, 1
    c.addi  x26, 1
    c.j     cj_31_d
    c.mv    x18, x7
cj_31_b:
    c.li    x25, 1
    c.slli  x25, 1
    c.slli  x25, 1
    c.slli  x25, 1
    c.slli  x25, 1
    c.slli  x25, 1
    c.j     cj_31_c
    c.mv    x19, x7
cj_31_a:
    c.li    x24, 31
    c.j     cj_31_b
    c.mv    x20, x7
cj_31_d:
    c.li    x27, 1
    c.slli  x27, 1
    c.slli  x27, 1
    c.slli  x27, 1
    c.slli  x27, 1
    c.addi  x27, 1
    c.slli  x27, 1

    c.j     cj_32_1
cj_32_4:
    c.li    x28, 1
    c.slli  x28, 1
    c.slli  x28, 1
    c.addi  x28, 1
    c.slli  x28, 1
    c.addi  x28, 1
    c.slli  x28, 1
    c.slli  x28, 1
    c.j     cj_32_e
cj_32_2:
    c.j     cj_32_3
cj_32_1:
    c.j     cj_32_2
cj_32_3:
    c.j     cj_32_4
cj_32_e:
    c.li    x29, 1
    c.slli  x29, 1
    c.slli  x29, 1
    c.addi  x29, 1
    c.slli  x29, 1
    c.addi  x29, 1
    c.slli  x29, 1
    c.slli  x29, 1
    c.addi  x29, 1

    c.jal   cjal_41_a
cjal_41_a:
    c.mv    x17, x1
    c.nop
    c.nop
    c.jal   cjal_41_b
cjal_41_b:
    c.mv    x18, x1
    c.mv    x9, x18
    c.mv    x8, x17
    c.sub   x9, x8

    c.jal   cjal_42_a
    c.mv    x19, x7
cjal_42_b:
    c.li    x23, 1
    c.slli  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.j     cjal_42_d
cjal_42_a:
    c.li    x24, 1
    c.slli  x24, 1
    c.slli  x24, 1
    c.addi  x24, 1
    c.slli  x24, 1
    c.slli  x24, 1
    c.slli  x24, 1
    c.addi  x24, 1
    c.jal   cjal_42_b
    c.mv    x20, x7
cjal_42_d:
    c.li    x25, 1
    c.slli  x25, 1
    c.slli  x25, 1
    c.addi  x25, 1
    c.slli  x25, 1
    c.slli  x25, 1
    c.addi  x25, 1
    c.slli  x25, 1
    c.addi  x25, 1

    c.jal   cjal_43_a
cjal_43_a:
    c.jal   cjal_43_b
cjal_43_b:
    c.mv    x26, x1
    c.jal   cjal_43_c
cjal_43_c:
    c.mv    x27, x1
    c.li    x1, 0

    c.jal   cjal_d_167
cjal_d_167:
    c.mv    x28, x1
    c.jal   cjal_d_168
cjal_d_168:
    c.nop
    c.mv    x28, x1
    c.jal   cjal_d_169
cjal_d_169:
    c.nop
    c.nop
    c.mv    x28, x1
    c.jal   cjal_d_170
cjal_d_170:
    c.nop
    c.nop
    c.nop
    c.mv    x28, x1

    la      x1, cjr_r_171
    c.jr    x1
    c.mv    x17, x7
cjr_r_171:
    c.li    x18, 1
    la      x2, cjr_r_172
    c.jr    x2
    c.mv    x17, x7
cjr_r_172:
    c.li    x18, 2
    la      x3, cjr_r_173
    c.jr    x3
    c.mv    x17, x7
cjr_r_173:
    c.li    x18, 3
    la      x4, cjr_r_174
    c.jr    x4
    c.mv    x17, x7
cjr_r_174:
    c.li    x18, 4
    la      x5, cjr_r_175
    c.jr    x5
    c.mv    x17, x7
cjr_r_175:
    c.li    x18, 5
    la      x6, cjr_r_176
    c.jr    x6
    c.mv    x17, x7
cjr_r_176:
    c.li    x18, 6
    la      x7, cjr_r_177
    c.jr    x7
    c.mv    x17, x7
cjr_r_177:
    c.li    x18, 7
    la      x8, cjr_r_178
    c.jr    x8
    c.mv    x17, x7
cjr_r_178:
    c.li    x18, 8
    la      x9, cjr_r_179
    c.jr    x9
    c.mv    x17, x7
cjr_r_179:
    c.li    x18, 9
    la      x10, cjr_r_180
    c.jr    x10
    c.mv    x17, x7
cjr_r_180:
    c.li    x18, 10
    la      x11, cjr_r_181
    c.jr    x11
    c.mv    x17, x7
cjr_r_181:
    c.li    x18, 11
    la      x12, cjr_r_182
    c.jr    x12
    c.mv    x17, x7
cjr_r_182:
    c.li    x18, 12
    la      x13, cjr_r_183
    c.jr    x13
    c.mv    x17, x7
cjr_r_183:
    c.li    x18, 13
    la      x14, cjr_r_184
    c.jr    x14
    c.mv    x17, x7
cjr_r_184:
    c.li    x18, 14
    la      x15, cjr_r_185
    c.jr    x15
    c.mv    x17, x7
cjr_r_185:
    c.li    x18, 15
    la      x16, cjr_r_186
    c.jr    x16
    c.mv    x17, x7
cjr_r_186:
    c.li    x18, 16
    la      x17, cjr_r_187
    c.jr    x17
    c.mv    x17, x7
cjr_r_187:
    c.li    x18, 17
    la      x18, cjr_r_188
    c.jr    x18
    c.mv    x17, x7
cjr_r_188:
    c.li    x18, 18
    la      x19, cjr_r_189
    c.jr    x19
    c.mv    x17, x7
cjr_r_189:
    c.li    x18, 19
    la      x20, cjr_r_190
    c.jr    x20
    c.mv    x17, x7
cjr_r_190:
    c.li    x18, 20
    la      x21, cjr_r_191
    c.jr    x21
    c.mv    x17, x7
cjr_r_191:
    c.li    x18, 21
    la      x22, cjr_r_192
    c.jr    x22
    c.mv    x17, x7
cjr_r_192:
    c.li    x18, 22
    la      x23, cjr_r_193
    c.jr    x23
    c.mv    x17, x7
cjr_r_193:
    c.li    x18, 23
    la      x24, cjr_r_194
    c.jr    x24
    c.mv    x17, x7
cjr_r_194:
    c.li    x18, 24
    la      x25, cjr_r_195
    c.jr    x25
    c.mv    x17, x7
cjr_r_195:
    c.li    x18, 25
    la      x26, cjr_r_196
    c.jr    x26
    c.mv    x17, x7
cjr_r_196:
    c.li    x18, 26
    la      x27, cjr_r_197
    c.jr    x27
    c.mv    x17, x7
cjr_r_197:
    c.li    x18, 27
    la      x28, cjr_r_198
    c.jr    x28
    c.mv    x17, x7
cjr_r_198:
    c.li    x18, 28
    la      x29, cjr_r_199
    c.jr    x29
    c.mv    x17, x7
cjr_r_199:
    c.li    x18, 29
    la      x30, cjr_r_200
    c.jr    x30
    c.mv    x17, x7
cjr_r_200:
    c.li    x18, 30
    la      x31, cjr_r_201
    c.jr    x31
    c.mv    x17, x7
cjr_r_201:
    c.li    x18, 31

    c.li    x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1

    la      x8, cjr_odd_202
    c.addi  x8, 1
    c.jr    x8
    c.mv    x19, x7
cjr_odd_202:
    c.li    x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    c.slli  x20, 1
    c.slli  x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    c.slli  x20, 1
    la      x8, cjr_odd_203
    c.addi  x8, 1
    c.jr    x8
    c.mv    x19, x7
cjr_odd_203:
    c.li    x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    c.slli  x20, 1
    c.slli  x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    la      x8, cjr_odd_204
    c.addi  x8, 1
    c.jr    x8
    c.mv    x19, x7
cjr_odd_204:
    c.li    x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    c.slli  x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    c.slli  x20, 1
    c.slli  x20, 1
    la      x8, cjr_odd_205
    c.addi  x8, 1
    c.jr    x8
    c.mv    x19, x7
cjr_odd_205:
    c.li    x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    c.slli  x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    c.slli  x20, 1
    c.slli  x20, 1
    c.addi  x20, 1

    la      x9, cjr_odd2_206
    c.li    x10, 3
    c.add   x9, x10
    c.addi  x9, -2
    c.jr    x9
    c.mv    x23, x7
cjr_odd2_206:
    c.li    x24, 1
    c.slli  x24, 1
    c.addi  x24, 1
    c.slli  x24, 1
    c.slli  x24, 1
    c.addi  x24, 1
    c.slli  x24, 1
    c.addi  x24, 1
    c.slli  x24, 1
    c.addi  x24, 1

    la      x11, cjr_war_207
    c.jr    x11
    c.mv    x25, x7
cjr_war_207:
    c.li    x11, 0
    c.li    x26, 1
    c.slli  x26, 1
    c.addi  x26, 1
    c.slli  x26, 1
    c.addi  x26, 1
    c.slli  x26, 1
    c.slli  x26, 1
    c.slli  x26, 1

    la      x1, cjalr_r_208
    c.jalr  x1
    c.mv    x17, x7
cjalr_r_208:
    c.li    x18, 1
    la      x2, cjalr_r_209
    c.jalr  x2
    c.mv    x17, x7
cjalr_r_209:
    c.li    x18, 2
    la      x3, cjalr_r_210
    c.jalr  x3
    c.mv    x17, x7
cjalr_r_210:
    c.li    x18, 3
    la      x4, cjalr_r_211
    c.jalr  x4
    c.mv    x17, x7
cjalr_r_211:
    c.li    x18, 4
    la      x5, cjalr_r_212
    c.jalr  x5
    c.mv    x17, x7
cjalr_r_212:
    c.li    x18, 5
    la      x6, cjalr_r_213
    c.jalr  x6
    c.mv    x17, x7
cjalr_r_213:
    c.li    x18, 6
    la      x7, cjalr_r_214
    c.jalr  x7
    c.mv    x17, x7
cjalr_r_214:
    c.li    x18, 7
    la      x8, cjalr_r_215
    c.jalr  x8
    c.mv    x17, x7
cjalr_r_215:
    c.li    x18, 8
    la      x9, cjalr_r_216
    c.jalr  x9
    c.mv    x17, x7
cjalr_r_216:
    c.li    x18, 9
    la      x10, cjalr_r_217
    c.jalr  x10
    c.mv    x17, x7
cjalr_r_217:
    c.li    x18, 10
    la      x11, cjalr_r_218
    c.jalr  x11
    c.mv    x17, x7
cjalr_r_218:
    c.li    x18, 11
    la      x12, cjalr_r_219
    c.jalr  x12
    c.mv    x17, x7
cjalr_r_219:
    c.li    x18, 12
    la      x13, cjalr_r_220
    c.jalr  x13
    c.mv    x17, x7
cjalr_r_220:
    c.li    x18, 13
    la      x14, cjalr_r_221
    c.jalr  x14
    c.mv    x17, x7
cjalr_r_221:
    c.li    x18, 14
    la      x15, cjalr_r_222
    c.jalr  x15
    c.mv    x17, x7
cjalr_r_222:
    c.li    x18, 15
    la      x16, cjalr_r_223
    c.jalr  x16
    c.mv    x17, x7
cjalr_r_223:
    c.li    x18, 16
    la      x17, cjalr_r_224
    c.jalr  x17
    c.mv    x17, x7
cjalr_r_224:
    c.li    x18, 17
    la      x18, cjalr_r_225
    c.jalr  x18
    c.mv    x17, x7
cjalr_r_225:
    c.li    x18, 18
    la      x19, cjalr_r_226
    c.jalr  x19
    c.mv    x17, x7
cjalr_r_226:
    c.li    x18, 19
    la      x20, cjalr_r_227
    c.jalr  x20
    c.mv    x17, x7
cjalr_r_227:
    c.li    x18, 20
    la      x21, cjalr_r_228
    c.jalr  x21
    c.mv    x17, x7
cjalr_r_228:
    c.li    x18, 21
    la      x22, cjalr_r_229
    c.jalr  x22
    c.mv    x17, x7
cjalr_r_229:
    c.li    x18, 22
    la      x23, cjalr_r_230
    c.jalr  x23
    c.mv    x17, x7
cjalr_r_230:
    c.li    x18, 23
    la      x24, cjalr_r_231
    c.jalr  x24
    c.mv    x17, x7
cjalr_r_231:
    c.li    x18, 24
    la      x25, cjalr_r_232
    c.jalr  x25
    c.mv    x17, x7
cjalr_r_232:
    c.li    x18, 25
    la      x26, cjalr_r_233
    c.jalr  x26
    c.mv    x17, x7
cjalr_r_233:
    c.li    x18, 26
    la      x27, cjalr_r_234
    c.jalr  x27
    c.mv    x17, x7
cjalr_r_234:
    c.li    x18, 27
    la      x28, cjalr_r_235
    c.jalr  x28
    c.mv    x17, x7
cjalr_r_235:
    c.li    x18, 28
    la      x29, cjalr_r_236
    c.jalr  x29
    c.mv    x17, x7
cjalr_r_236:
    c.li    x18, 29
    la      x30, cjalr_r_237
    c.jalr  x30
    c.mv    x17, x7
cjalr_r_237:
    c.li    x18, 30
    la      x31, cjalr_r_238
    c.jalr  x31
    c.mv    x17, x7
cjalr_r_238:
    c.li    x18, 31

    c.li    x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1
    c.slli  x7, 1
    c.slli  x7, 1
    c.addi  x7, 1

    la      x8, cjalr_62_a
    c.jalr  x8
cjalr_62_a:
    c.mv    x19, x1
    c.nop
    la      x9, cjalr_62_b
    c.jalr  x9
cjalr_62_b:
    c.mv    x10, x1
    c.mv    x11, x19
    c.mv    x12, x10
    c.mv    x13, x11
    c.sub   x12, x13

    la      x1, cjalr_self_239
    c.jalr  x1
    c.mv    x20, x7
cjalr_self_239:
    c.li    x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.slli  x23, 1
    c.mv    x24, x1
    la      x1, cjalr_self_240
    c.jalr  x1
    c.mv    x20, x7
cjalr_self_240:
    c.li    x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.mv    x24, x1
    la      x1, cjalr_self_241
    c.jalr  x1
    c.mv    x20, x7
cjalr_self_241:
    c.li    x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.mv    x24, x1

    la      x12, cjalr_odd_242
    c.addi  x12, 1
    c.jalr  x12
    c.mv    x25, x7
cjalr_odd_242:
    c.li    x26, 1
    c.slli  x26, 1
    c.slli  x26, 1
    c.slli  x26, 1
    c.slli  x26, 1
    c.addi  x26, 1
    c.slli  x26, 1
    c.addi  x26, 1
    c.slli  x26, 1
    la      x12, cjalr_odd_243
    c.addi  x12, 1
    c.jalr  x12
    c.mv    x25, x7
cjalr_odd_243:
    c.li    x26, 1
    c.slli  x26, 1
    c.slli  x26, 1
    c.slli  x26, 1
    c.slli  x26, 1
    c.addi  x26, 1
    c.slli  x26, 1
    c.addi  x26, 1
    c.slli  x26, 1
    c.addi  x26, 1
    la      x12, cjalr_odd_244
    c.addi  x12, 1
    c.jalr  x12
    c.mv    x25, x7
cjalr_odd_244:
    c.li    x26, 1
    c.slli  x26, 1
    c.slli  x26, 1
    c.slli  x26, 1
    c.addi  x26, 1
    c.slli  x26, 1
    c.slli  x26, 1
    c.slli  x26, 1

    la      x13, cjalr_raw_245
    c.jalr  x13
    c.mv    x27, x7
cjalr_raw_245:
    c.li    x28, 1
    c.slli  x28, 1
    c.slli  x28, 1
    c.addi  x28, 1
    c.slli  x28, 1
    c.slli  x28, 1
    c.slli  x28, 1
    c.slli  x28, 1
    c.addi  x28, 1
    la      x13, cjalr_raw_246
    c.nop
    c.jalr  x13
    c.mv    x27, x7
cjalr_raw_246:
    c.li    x28, 1
    c.slli  x28, 1
    c.slli  x28, 1
    c.addi  x28, 1
    c.slli  x28, 1
    c.slli  x28, 1
    c.slli  x28, 1
    c.addi  x28, 1
    c.slli  x28, 1
    la      x13, cjalr_raw_247
    c.nop
    c.nop
    c.jalr  x13
    c.mv    x27, x7
cjalr_raw_247:
    c.li    x28, 1
    c.slli  x28, 1
    c.slli  x28, 1
    c.addi  x28, 1
    c.slli  x28, 1
    c.slli  x28, 1
    c.slli  x28, 1
    c.addi  x28, 1
    c.slli  x28, 1
    c.addi  x28, 1
    la      x13, cjalr_raw_248
    c.nop
    c.nop
    c.nop
    c.jalr  x13
    c.mv    x27, x7
cjalr_raw_248:
    c.li    x28, 1
    c.slli  x28, 1
    c.slli  x28, 1
    c.addi  x28, 1
    c.slli  x28, 1
    c.slli  x28, 1
    c.addi  x28, 1
    c.slli  x28, 1
    c.slli  x28, 1

    c.li    x8, 0
    c.li    x9, 0
    c.li    x10, 0
    c.li    x11, 0
    c.li    x12, 0
    c.li    x13, 0
    c.li    x14, 0
    la      x16, beqzp_lad
    la      x21, beqzp_next
    la      x22, beqzp_done
    c.li    x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
beqzp_drv:
    c.jr    x16
beqzp_next:
    c.addi  x16, 2
    c.addi  x15, -1
    c.bnez  x15, beqzp_drv
    c.jr    x22
beqzp_lad:
    .hword 0xCC7D
    .hword 0xCCF5
    .hword 0xCD6D
    .hword 0xCDE5
    .hword 0xCA7D
    .hword 0xCAF5
    .hword 0xCB6D
    .hword 0xC865
    .hword 0xC4FD
    .hword 0xC575
    .hword 0xC5ED
    .hword 0xC665
    .hword 0xC2FD
    .hword 0xC375
    .hword 0xC06D
    .hword 0xC0E5
    .hword 0xCD79
    .hword 0xCDF1
    .hword 0xCE69
    .hword 0xCEE1
    .hword 0xCB79
    .hword 0xC871
    .hword 0xC8E9
    .hword 0xC961
    .hword 0xC5F9
    .hword 0xC671
    .hword 0xC6E9
    .hword 0xC761
    .hword 0xC079
    .hword 0xC0F1
    .hword 0xC169
    .hword 0xC1E1
    .hword 0xCE5D
    .hword 0xCED5
    .hword 0xCF4D
    .hword 0xCC45
    .hword 0xC8DD
    .hword 0xC955
    .hword 0xC9CD
    .hword 0xCA45
    .hword 0xC6DD
    .hword 0xC755
    .hword 0xC44D
    .hword 0xC4C5
    .hword 0xC15D
    .hword 0xC1D5
    .hword 0xC24D
    .hword 0xC2C5
    .hword 0xCF59
    .hword 0xCC51
    .hword 0xCCC9
    .hword 0xCD41
    .hword 0xC9D9
    .hword 0xCA51
    .hword 0xCAC9
    .hword 0xCB41
    .hword 0xC459
    .hword 0xC4D1
    .hword 0xC549
    .hword 0xC5C1
    .hword 0xC259
    .hword 0xC2D1
    .hword 0xC349
    .hword 0xC041
    .hword 0xCCBD
    .hword 0xCD35
    .hword 0xCDAD
    .hword 0xCE25
    .hword 0xCABD
    .hword 0xCB35
    .hword 0xC82D
    .hword 0xC8A5
    .hword 0xC53D
    .hword 0xC5B5
    .hword 0xC62D
    .hword 0xC6A5
    .hword 0xC33D
    .hword 0xC035
    .hword 0xC0AD
    .hword 0xC125
    .hword 0xCDB9
    .hword 0xCE31
    .hword 0xCEA9
    .hword 0xCF21
    .hword 0xC839
    .hword 0xC8B1
    .hword 0xC929
    .hword 0xC9A1
    .hword 0xC639
    .hword 0xC6B1
    .hword 0xC729
    .hword 0xC421
    .hword 0xC0B9
    .hword 0xC131
    .hword 0xC1A9
    .hword 0xC221
    .hword 0xCE9D
    .hword 0xCF15
    .hword 0xCC0D
    .hword 0xCC85
    .hword 0xC91D
    .hword 0xC995
    .hword 0xCA0D
    .hword 0xCA85
    .hword 0xC71D
    .hword 0xC415
    .hword 0xC48D
    .hword 0xC505
    .hword 0xC19D
    .hword 0xC215
    .hword 0xC28D
    .hword 0xC305
    .hword 0xCC19
    .hword 0xCC91
    .hword 0xCD09
    .hword 0xCD81
    .hword 0xCA19
    .hword 0xCA91
    .hword 0xCB09
    .hword 0xC801
    .hword 0xC499
    .hword 0xC511
    .hword 0xC589
    .hword 0xC601
    .hword 0xC299
    .hword 0xC311
    .hword 0xC009
beqzp_pad:
    c.jr    x21
beqzp_done:
    c.li    x17, 1
    c.slli  x17, 1
    c.slli  x17, 1
    c.slli  x17, 1
    c.slli  x17, 1
    c.addi  x17, 1
    c.slli  x17, 1
    c.addi  x17, 1
    c.slli  x17, 1
    c.addi  x17, 1

    c.li    x9, 0
    c.li    x10, 0
    c.li    x11, 0
    c.li    x12, 0
    c.li    x13, 0
    c.li    x14, 0
    c.li    x15, 0
    la      x16, beqzn_lad
    la      x21, beqzn_next
    la      x22, beqzn_done
    c.li    x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
beqzn_drv:
    c.jr    x16
beqzn_next:
    c.addi  x16, 2
    c.addi  x8, -1
    c.bnez  x8, beqzn_drv
    c.jr    x22
beqzn_pad:
    c.jr    x21
beqzn_lad:
    .hword 0xDCFD
    .hword 0xDD75
    .hword 0xDDED
    .hword 0xDE65
    .hword 0xDAFD
    .hword 0xDB75
    .hword 0xDBED
    .hword 0xD8E5
    .hword 0xD57D
    .hword 0xD5F5
    .hword 0xD66D
    .hword 0xD6E5
    .hword 0xD37D
    .hword 0xD3F5
    .hword 0xD0ED
    .hword 0xD165
    .hword 0xDDF9
    .hword 0xDE71
    .hword 0xDEE9
    .hword 0xDF61
    .hword 0xDBF9
    .hword 0xD8F1
    .hword 0xD969
    .hword 0xD9E1
    .hword 0xD679
    .hword 0xD6F1
    .hword 0xD769
    .hword 0xD7E1
    .hword 0xD0F9
    .hword 0xD171
    .hword 0xD1E9
    .hword 0xD261
    .hword 0xDEDD
    .hword 0xDF55
    .hword 0xDFCD
    .hword 0xDCC5
    .hword 0xD95D
    .hword 0xD9D5
    .hword 0xDA4D
    .hword 0xDAC5
    .hword 0xD75D
    .hword 0xD7D5
    .hword 0xD4CD
    .hword 0xD545
    .hword 0xD1DD
    .hword 0xD255
    .hword 0xD2CD
    .hword 0xD345
    .hword 0xDFD9
    .hword 0xDCD1
    .hword 0xDD49
    .hword 0xDDC1
    .hword 0xDA59
    .hword 0xDAD1
    .hword 0xDB49
    .hword 0xDBC1
    .hword 0xD4D9
    .hword 0xD551
    .hword 0xD5C9
    .hword 0xD641
    .hword 0xD2D9
    .hword 0xD351
    .hword 0xD3C9
    .hword 0xD0C1
    .hword 0xDD3D
    .hword 0xDDB5
    .hword 0xDE2D
    .hword 0xDEA5
    .hword 0xDB3D
    .hword 0xDBB5
    .hword 0xD8AD
    .hword 0xD925
    .hword 0xD5BD
    .hword 0xD635
    .hword 0xD6AD
    .hword 0xD725
    .hword 0xD3BD
    .hword 0xD0B5
    .hword 0xD12D
    .hword 0xD1A5
    .hword 0xDE39
    .hword 0xDEB1
    .hword 0xDF29
    .hword 0xDFA1
    .hword 0xD8B9
    .hword 0xD931
    .hword 0xD9A9
    .hword 0xDA21
    .hword 0xD6B9
    .hword 0xD731
    .hword 0xD7A9
    .hword 0xD4A1
    .hword 0xD139
    .hword 0xD1B1
    .hword 0xD229
    .hword 0xD2A1
    .hword 0xDF1D
    .hword 0xDF95
    .hword 0xDC8D
    .hword 0xDD05
    .hword 0xD99D
    .hword 0xDA15
    .hword 0xDA8D
    .hword 0xDB05
    .hword 0xD79D
    .hword 0xD495
    .hword 0xD50D
    .hword 0xD585
    .hword 0xD21D
    .hword 0xD295
    .hword 0xD30D
    .hword 0xD385
    .hword 0xDC99
    .hword 0xDD11
    .hword 0xDD89
    .hword 0xDE01
    .hword 0xDA99
    .hword 0xDB11
    .hword 0xDB89
    .hword 0xD881
    .hword 0xD519
    .hword 0xD591
    .hword 0xD609
    .hword 0xD681
    .hword 0xD319
    .hword 0xD391
    .hword 0xD089
    .hword 0xD101
beqzn_fall:
    c.jr    x21
beqzn_done:
    c.li    x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.addi  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1
    c.slli  x18, 1

    c.li    x8, 8
    c.li    x9, 9
    c.li    x10, 10
    c.li    x11, 11
    c.li    x12, 12
    c.li    x13, 13
    c.li    x14, 14
    c.li    x15, 15
    la      x21, beqznt_a
    la      x16, beqzp_lad
    c.jr    x16
beqznt_a:
    la      x21, beqznt_b
    la      x16, beqzn_lad
    c.jr    x16
beqznt_b:
    c.li    x8, 1
    .hword 0xC001

    c.li    x19, 1
    c.slli  x19, 1
    c.slli  x19, 1
    c.slli  x19, 1
    c.addi  x19, 1
    c.slli  x19, 1
    c.slli  x19, 1
    c.slli  x19, 1
    c.addi  x19, 1

    c.li    x8, 8
    c.li    x9, 9
    c.li    x10, 10
    c.li    x11, 11
    c.li    x12, 12
    c.li    x13, 13
    c.li    x14, 14
    la      x16, bnezp_lad
    la      x21, bnezp_next
    la      x22, bnezp_done
    c.li    x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
bnezp_drv:
    c.jr    x16
bnezp_next:
    c.addi  x16, 2
    c.addi  x15, -1
    c.bnez  x15, bnezp_drv
    c.jr    x22
bnezp_lad:
    .hword 0xEC7D
    .hword 0xECF5
    .hword 0xED6D
    .hword 0xEDE5
    .hword 0xEA7D
    .hword 0xEAF5
    .hword 0xEB6D
    .hword 0xE865
    .hword 0xE4FD
    .hword 0xE575
    .hword 0xE5ED
    .hword 0xE665
    .hword 0xE2FD
    .hword 0xE375
    .hword 0xE06D
    .hword 0xE0E5
    .hword 0xED79
    .hword 0xEDF1
    .hword 0xEE69
    .hword 0xEEE1
    .hword 0xEB79
    .hword 0xE871
    .hword 0xE8E9
    .hword 0xE961
    .hword 0xE5F9
    .hword 0xE671
    .hword 0xE6E9
    .hword 0xE761
    .hword 0xE079
    .hword 0xE0F1
    .hword 0xE169
    .hword 0xE1E1
    .hword 0xEE5D
    .hword 0xEED5
    .hword 0xEF4D
    .hword 0xEC45
    .hword 0xE8DD
    .hword 0xE955
    .hword 0xE9CD
    .hword 0xEA45
    .hword 0xE6DD
    .hword 0xE755
    .hword 0xE44D
    .hword 0xE4C5
    .hword 0xE15D
    .hword 0xE1D5
    .hword 0xE24D
    .hword 0xE2C5
    .hword 0xEF59
    .hword 0xEC51
    .hword 0xECC9
    .hword 0xED41
    .hword 0xE9D9
    .hword 0xEA51
    .hword 0xEAC9
    .hword 0xEB41
    .hword 0xE459
    .hword 0xE4D1
    .hword 0xE549
    .hword 0xE5C1
    .hword 0xE259
    .hword 0xE2D1
    .hword 0xE349
    .hword 0xE041
    .hword 0xECBD
    .hword 0xED35
    .hword 0xEDAD
    .hword 0xEE25
    .hword 0xEABD
    .hword 0xEB35
    .hword 0xE82D
    .hword 0xE8A5
    .hword 0xE53D
    .hword 0xE5B5
    .hword 0xE62D
    .hword 0xE6A5
    .hword 0xE33D
    .hword 0xE035
    .hword 0xE0AD
    .hword 0xE125
    .hword 0xEDB9
    .hword 0xEE31
    .hword 0xEEA9
    .hword 0xEF21
    .hword 0xE839
    .hword 0xE8B1
    .hword 0xE929
    .hword 0xE9A1
    .hword 0xE639
    .hword 0xE6B1
    .hword 0xE729
    .hword 0xE421
    .hword 0xE0B9
    .hword 0xE131
    .hword 0xE1A9
    .hword 0xE221
    .hword 0xEE9D
    .hword 0xEF15
    .hword 0xEC0D
    .hword 0xEC85
    .hword 0xE91D
    .hword 0xE995
    .hword 0xEA0D
    .hword 0xEA85
    .hword 0xE71D
    .hword 0xE415
    .hword 0xE48D
    .hword 0xE505
    .hword 0xE19D
    .hword 0xE215
    .hword 0xE28D
    .hword 0xE305
    .hword 0xEC19
    .hword 0xEC91
    .hword 0xED09
    .hword 0xED81
    .hword 0xEA19
    .hword 0xEA91
    .hword 0xEB09
    .hword 0xE801
    .hword 0xE499
    .hword 0xE511
    .hword 0xE589
    .hword 0xE601
    .hword 0xE299
    .hword 0xE311
    .hword 0xE009
bnezp_pad:
    c.jr    x21
bnezp_done:
    c.li    x20, 1
    c.slli  x20, 1
    c.slli  x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    c.slli  x20, 1
    c.slli  x20, 1
    c.addi  x20, 1
    c.slli  x20, 1

    c.li    x9, 9
    c.li    x10, 10
    c.li    x11, 11
    c.li    x12, 12
    c.li    x13, 13
    c.li    x14, 14
    c.li    x15, 15
    la      x16, bnezn_lad
    la      x21, bnezn_next
    la      x22, bnezn_done
    c.li    x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
bnezn_drv:
    c.jr    x16
bnezn_next:
    c.addi  x16, 2
    c.addi  x8, -1
    c.bnez  x8, bnezn_drv
    c.jr    x22
bnezn_pad:
    c.jr    x21
bnezn_lad:
    .hword 0xFCFD
    .hword 0xFD75
    .hword 0xFDED
    .hword 0xFE65
    .hword 0xFAFD
    .hword 0xFB75
    .hword 0xFBED
    .hword 0xF8E5
    .hword 0xF57D
    .hword 0xF5F5
    .hword 0xF66D
    .hword 0xF6E5
    .hword 0xF37D
    .hword 0xF3F5
    .hword 0xF0ED
    .hword 0xF165
    .hword 0xFDF9
    .hword 0xFE71
    .hword 0xFEE9
    .hword 0xFF61
    .hword 0xFBF9
    .hword 0xF8F1
    .hword 0xF969
    .hword 0xF9E1
    .hword 0xF679
    .hword 0xF6F1
    .hword 0xF769
    .hword 0xF7E1
    .hword 0xF0F9
    .hword 0xF171
    .hword 0xF1E9
    .hword 0xF261
    .hword 0xFEDD
    .hword 0xFF55
    .hword 0xFFCD
    .hword 0xFCC5
    .hword 0xF95D
    .hword 0xF9D5
    .hword 0xFA4D
    .hword 0xFAC5
    .hword 0xF75D
    .hword 0xF7D5
    .hword 0xF4CD
    .hword 0xF545
    .hword 0xF1DD
    .hword 0xF255
    .hword 0xF2CD
    .hword 0xF345
    .hword 0xFFD9
    .hword 0xFCD1
    .hword 0xFD49
    .hword 0xFDC1
    .hword 0xFA59
    .hword 0xFAD1
    .hword 0xFB49
    .hword 0xFBC1
    .hword 0xF4D9
    .hword 0xF551
    .hword 0xF5C9
    .hword 0xF641
    .hword 0xF2D9
    .hword 0xF351
    .hword 0xF3C9
    .hword 0xF0C1
    .hword 0xFD3D
    .hword 0xFDB5
    .hword 0xFE2D
    .hword 0xFEA5
    .hword 0xFB3D
    .hword 0xFBB5
    .hword 0xF8AD
    .hword 0xF925
    .hword 0xF5BD
    .hword 0xF635
    .hword 0xF6AD
    .hword 0xF725
    .hword 0xF3BD
    .hword 0xF0B5
    .hword 0xF12D
    .hword 0xF1A5
    .hword 0xFE39
    .hword 0xFEB1
    .hword 0xFF29
    .hword 0xFFA1
    .hword 0xF8B9
    .hword 0xF931
    .hword 0xF9A9
    .hword 0xFA21
    .hword 0xF6B9
    .hword 0xF731
    .hword 0xF7A9
    .hword 0xF4A1
    .hword 0xF139
    .hword 0xF1B1
    .hword 0xF229
    .hword 0xF2A1
    .hword 0xFF1D
    .hword 0xFF95
    .hword 0xFC8D
    .hword 0xFD05
    .hword 0xF99D
    .hword 0xFA15
    .hword 0xFA8D
    .hword 0xFB05
    .hword 0xF79D
    .hword 0xF495
    .hword 0xF50D
    .hword 0xF585
    .hword 0xF21D
    .hword 0xF295
    .hword 0xF30D
    .hword 0xF385
    .hword 0xFC99
    .hword 0xFD11
    .hword 0xFD89
    .hword 0xFE01
    .hword 0xFA99
    .hword 0xFB11
    .hword 0xFB89
    .hword 0xF881
    .hword 0xF519
    .hword 0xF591
    .hword 0xF609
    .hword 0xF681
    .hword 0xF319
    .hword 0xF391
    .hword 0xF089
    .hword 0xF101
bnezn_fall:
    c.jr    x21
bnezn_done:
    c.li    x23, 1
    c.slli  x23, 1
    c.slli  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1

    c.li    x8, 0
    c.li    x9, 0
    c.li    x10, 0
    c.li    x11, 0
    c.li    x12, 0
    c.li    x13, 0
    c.li    x14, 0
    c.li    x15, 0
    la      x21, bneznt_a
    la      x16, bnezp_lad
    c.jr    x16
bneznt_a:
    la      x21, bneznt_b
    la      x16, bnezn_lad
    c.jr    x16
bneznt_b:
    c.li    x8, 0
    .hword 0xE001
    c.li    x24, 1
    c.slli  x24, 1
    c.slli  x24, 1
    c.slli  x24, 1
    c.addi  x24, 1
    c.slli  x24, 1
    c.addi  x24, 1
    c.slli  x24, 1
    c.slli  x24, 1

    la      x16, cjp_lad
    la      x21, cjp_next
    la      x22, cjp_done
    c.li    x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
cjp_drv:
    c.jr    x16
cjp_next:
    c.addi  x16, 2
    c.addi  x15, -1
    c.bnez  x15, cjp_drv
    c.jr    x22
cjp_lad:
    .hword 0xAFFD
    .hword 0xAFF5
    .hword 0xAFED
    .hword 0xAFE5
    .hword 0xAFDD
    .hword 0xAFD5
    .hword 0xAFCD
    .hword 0xAFC5
    .hword 0xA7FD
    .hword 0xA7F5
    .hword 0xA7ED
    .hword 0xA7E5
    .hword 0xA7DD
    .hword 0xA7D5
    .hword 0xA7CD
    .hword 0xA7C5
    .hword 0xAFF9
    .hword 0xAFF1
    .hword 0xAFE9
    .hword 0xAFE1
    .hword 0xAFD9
    .hword 0xAFD1
    .hword 0xAFC9
    .hword 0xAFC1
    .hword 0xA7F9
    .hword 0xA7F1
    .hword 0xA7E9
    .hword 0xA7E1
    .hword 0xA7D9
    .hword 0xA7D1
    .hword 0xA7C9
    .hword 0xA7C1
    .hword 0xAF7D
    .hword 0xAF75
    .hword 0xAF6D
    .hword 0xAF65
    .hword 0xAF5D
    .hword 0xAF55
    .hword 0xAF4D
    .hword 0xAF45
    .hword 0xA77D
    .hword 0xA775
    .hword 0xA76D
    .hword 0xA765
    .hword 0xA75D
    .hword 0xA755
    .hword 0xA74D
    .hword 0xA745
    .hword 0xAF79
    .hword 0xAF71
    .hword 0xAF69
    .hword 0xAF61
    .hword 0xAF59
    .hword 0xAF51
    .hword 0xAF49
    .hword 0xAF41
    .hword 0xA779
    .hword 0xA771
    .hword 0xA769
    .hword 0xA761
    .hword 0xA759
    .hword 0xA751
    .hword 0xA749
    .hword 0xA741
    .hword 0xAFBD
    .hword 0xAFB5
    .hword 0xAFAD
    .hword 0xAFA5
    .hword 0xAF9D
    .hword 0xAF95
    .hword 0xAF8D
    .hword 0xAF85
    .hword 0xA7BD
    .hword 0xA7B5
    .hword 0xA7AD
    .hword 0xA7A5
    .hword 0xA79D
    .hword 0xA795
    .hword 0xA78D
    .hword 0xA785
    .hword 0xAFB9
    .hword 0xAFB1
    .hword 0xAFA9
    .hword 0xAFA1
    .hword 0xAF99
    .hword 0xAF91
    .hword 0xAF89
    .hword 0xAF81
    .hword 0xA7B9
    .hword 0xA7B1
    .hword 0xA7A9
    .hword 0xA7A1
    .hword 0xA799
    .hword 0xA791
    .hword 0xA789
    .hword 0xA781
    .hword 0xAF3D
    .hword 0xAF35
    .hword 0xAF2D
    .hword 0xAF25
    .hword 0xAF1D
    .hword 0xAF15
    .hword 0xAF0D
    .hword 0xAF05
    .hword 0xA73D
    .hword 0xA735
    .hword 0xA72D
    .hword 0xA725
    .hword 0xA71D
    .hword 0xA715
    .hword 0xA70D
    .hword 0xA705
    .hword 0xAF39
    .hword 0xAF31
    .hword 0xAF29
    .hword 0xAF21
    .hword 0xAF19
    .hword 0xAF11
    .hword 0xAF09
    .hword 0xAF01
    .hword 0xA739
    .hword 0xA731
    .hword 0xA729
    .hword 0xA721
    .hword 0xA719
    .hword 0xA711
    .hword 0xA709
    .hword 0xA701
    .hword 0xADFD
    .hword 0xADF5
    .hword 0xADED
    .hword 0xADE5
    .hword 0xADDD
    .hword 0xADD5
    .hword 0xADCD
    .hword 0xADC5
    .hword 0xA5FD
    .hword 0xA5F5
    .hword 0xA5ED
    .hword 0xA5E5
    .hword 0xA5DD
    .hword 0xA5D5
    .hword 0xA5CD
    .hword 0xA5C5
    .hword 0xADF9
    .hword 0xADF1
    .hword 0xADE9
    .hword 0xADE1
    .hword 0xADD9
    .hword 0xADD1
    .hword 0xADC9
    .hword 0xADC1
    .hword 0xA5F9
    .hword 0xA5F1
    .hword 0xA5E9
    .hword 0xA5E1
    .hword 0xA5D9
    .hword 0xA5D1
    .hword 0xA5C9
    .hword 0xA5C1
    .hword 0xAD7D
    .hword 0xAD75
    .hword 0xAD6D
    .hword 0xAD65
    .hword 0xAD5D
    .hword 0xAD55
    .hword 0xAD4D
    .hword 0xAD45
    .hword 0xA57D
    .hword 0xA575
    .hword 0xA56D
    .hword 0xA565
    .hword 0xA55D
    .hword 0xA555
    .hword 0xA54D
    .hword 0xA545
    .hword 0xAD79
    .hword 0xAD71
    .hword 0xAD69
    .hword 0xAD61
    .hword 0xAD59
    .hword 0xAD51
    .hword 0xAD49
    .hword 0xAD41
    .hword 0xA579
    .hword 0xA571
    .hword 0xA569
    .hword 0xA561
    .hword 0xA559
    .hword 0xA551
    .hword 0xA549
    .hword 0xA541
    .hword 0xADBD
    .hword 0xADB5
    .hword 0xADAD
    .hword 0xADA5
    .hword 0xAD9D
    .hword 0xAD95
    .hword 0xAD8D
    .hword 0xAD85
    .hword 0xA5BD
    .hword 0xA5B5
    .hword 0xA5AD
    .hword 0xA5A5
    .hword 0xA59D
    .hword 0xA595
    .hword 0xA58D
    .hword 0xA585
    .hword 0xADB9
    .hword 0xADB1
    .hword 0xADA9
    .hword 0xADA1
    .hword 0xAD99
    .hword 0xAD91
    .hword 0xAD89
    .hword 0xAD81
    .hword 0xA5B9
    .hword 0xA5B1
    .hword 0xA5A9
    .hword 0xA5A1
    .hword 0xA599
    .hword 0xA591
    .hword 0xA589
    .hword 0xA581
    .hword 0xAD3D
    .hword 0xAD35
    .hword 0xAD2D
    .hword 0xAD25
    .hword 0xAD1D
    .hword 0xAD15
    .hword 0xAD0D
    .hword 0xAD05
    .hword 0xA53D
    .hword 0xA535
    .hword 0xA52D
    .hword 0xA525
    .hword 0xA51D
    .hword 0xA515
    .hword 0xA50D
    .hword 0xA505
    .hword 0xAD39
    .hword 0xAD31
    .hword 0xAD29
    .hword 0xAD21
    .hword 0xAD19
    .hword 0xAD11
    .hword 0xAD09
    .hword 0xAD01
    .hword 0xA539
    .hword 0xA531
    .hword 0xA529
    .hword 0xA521
    .hword 0xA519
    .hword 0xA511
    .hword 0xA509
    .hword 0xA501
    .hword 0xABFD
    .hword 0xABF5
    .hword 0xABED
    .hword 0xABE5
    .hword 0xABDD
    .hword 0xABD5
    .hword 0xABCD
    .hword 0xABC5
    .hword 0xA3FD
    .hword 0xA3F5
    .hword 0xA3ED
    .hword 0xA3E5
    .hword 0xA3DD
    .hword 0xA3D5
    .hword 0xA3CD
    .hword 0xA3C5
    .hword 0xABF9
    .hword 0xABF1
    .hword 0xABE9
    .hword 0xABE1
    .hword 0xABD9
    .hword 0xABD1
    .hword 0xABC9
    .hword 0xABC1
    .hword 0xA3F9
    .hword 0xA3F1
    .hword 0xA3E9
    .hword 0xA3E1
    .hword 0xA3D9
    .hword 0xA3D1
    .hword 0xA3C9
    .hword 0xA3C1
    .hword 0xAB7D
    .hword 0xAB75
    .hword 0xAB6D
    .hword 0xAB65
    .hword 0xAB5D
    .hword 0xAB55
    .hword 0xAB4D
    .hword 0xAB45
    .hword 0xA37D
    .hword 0xA375
    .hword 0xA36D
    .hword 0xA365
    .hword 0xA35D
    .hword 0xA355
    .hword 0xA34D
    .hword 0xA345
    .hword 0xAB79
    .hword 0xAB71
    .hword 0xAB69
    .hword 0xAB61
    .hword 0xAB59
    .hword 0xAB51
    .hword 0xAB49
    .hword 0xAB41
    .hword 0xA379
    .hword 0xA371
    .hword 0xA369
    .hword 0xA361
    .hword 0xA359
    .hword 0xA351
    .hword 0xA349
    .hword 0xA341
    .hword 0xABBD
    .hword 0xABB5
    .hword 0xABAD
    .hword 0xABA5
    .hword 0xAB9D
    .hword 0xAB95
    .hword 0xAB8D
    .hword 0xAB85
    .hword 0xA3BD
    .hword 0xA3B5
    .hword 0xA3AD
    .hword 0xA3A5
    .hword 0xA39D
    .hword 0xA395
    .hword 0xA38D
    .hword 0xA385
    .hword 0xABB9
    .hword 0xABB1
    .hword 0xABA9
    .hword 0xABA1
    .hword 0xAB99
    .hword 0xAB91
    .hword 0xAB89
    .hword 0xAB81
    .hword 0xA3B9
    .hword 0xA3B1
    .hword 0xA3A9
    .hword 0xA3A1
    .hword 0xA399
    .hword 0xA391
    .hword 0xA389
    .hword 0xA381
    .hword 0xAB3D
    .hword 0xAB35
    .hword 0xAB2D
    .hword 0xAB25
    .hword 0xAB1D
    .hword 0xAB15
    .hword 0xAB0D
    .hword 0xAB05
    .hword 0xA33D
    .hword 0xA335
    .hword 0xA32D
    .hword 0xA325
    .hword 0xA31D
    .hword 0xA315
    .hword 0xA30D
    .hword 0xA305
    .hword 0xAB39
    .hword 0xAB31
    .hword 0xAB29
    .hword 0xAB21
    .hword 0xAB19
    .hword 0xAB11
    .hword 0xAB09
    .hword 0xAB01
    .hword 0xA339
    .hword 0xA331
    .hword 0xA329
    .hword 0xA321
    .hword 0xA319
    .hword 0xA311
    .hword 0xA309
    .hword 0xA301
    .hword 0xA9FD
    .hword 0xA9F5
    .hword 0xA9ED
    .hword 0xA9E5
    .hword 0xA9DD
    .hword 0xA9D5
    .hword 0xA9CD
    .hword 0xA9C5
    .hword 0xA1FD
    .hword 0xA1F5
    .hword 0xA1ED
    .hword 0xA1E5
    .hword 0xA1DD
    .hword 0xA1D5
    .hword 0xA1CD
    .hword 0xA1C5
    .hword 0xA9F9
    .hword 0xA9F1
    .hword 0xA9E9
    .hword 0xA9E1
    .hword 0xA9D9
    .hword 0xA9D1
    .hword 0xA9C9
    .hword 0xA9C1
    .hword 0xA1F9
    .hword 0xA1F1
    .hword 0xA1E9
    .hword 0xA1E1
    .hword 0xA1D9
    .hword 0xA1D1
    .hword 0xA1C9
    .hword 0xA1C1
    .hword 0xA97D
    .hword 0xA975
    .hword 0xA96D
    .hword 0xA965
    .hword 0xA95D
    .hword 0xA955
    .hword 0xA94D
    .hword 0xA945
    .hword 0xA17D
    .hword 0xA175
    .hword 0xA16D
    .hword 0xA165
    .hword 0xA15D
    .hword 0xA155
    .hword 0xA14D
    .hword 0xA145
    .hword 0xA979
    .hword 0xA971
    .hword 0xA969
    .hword 0xA961
    .hword 0xA959
    .hword 0xA951
    .hword 0xA949
    .hword 0xA941
    .hword 0xA179
    .hword 0xA171
    .hword 0xA169
    .hword 0xA161
    .hword 0xA159
    .hword 0xA151
    .hword 0xA149
    .hword 0xA141
    .hword 0xA9BD
    .hword 0xA9B5
    .hword 0xA9AD
    .hword 0xA9A5
    .hword 0xA99D
    .hword 0xA995
    .hword 0xA98D
    .hword 0xA985
    .hword 0xA1BD
    .hword 0xA1B5
    .hword 0xA1AD
    .hword 0xA1A5
    .hword 0xA19D
    .hword 0xA195
    .hword 0xA18D
    .hword 0xA185
    .hword 0xA9B9
    .hword 0xA9B1
    .hword 0xA9A9
    .hword 0xA9A1
    .hword 0xA999
    .hword 0xA991
    .hword 0xA989
    .hword 0xA981
    .hword 0xA1B9
    .hword 0xA1B1
    .hword 0xA1A9
    .hword 0xA1A1
    .hword 0xA199
    .hword 0xA191
    .hword 0xA189
    .hword 0xA181
    .hword 0xA93D
    .hword 0xA935
    .hword 0xA92D
    .hword 0xA925
    .hword 0xA91D
    .hword 0xA915
    .hword 0xA90D
    .hword 0xA905
    .hword 0xA13D
    .hword 0xA135
    .hword 0xA12D
    .hword 0xA125
    .hword 0xA11D
    .hword 0xA115
    .hword 0xA10D
    .hword 0xA105
    .hword 0xA939
    .hword 0xA931
    .hword 0xA929
    .hword 0xA921
    .hword 0xA919
    .hword 0xA911
    .hword 0xA909
    .hword 0xA901
    .hword 0xA139
    .hword 0xA131
    .hword 0xA129
    .hword 0xA121
    .hword 0xA119
    .hword 0xA111
    .hword 0xA109
    .hword 0xA101
    .hword 0xAEFD
    .hword 0xAEF5
    .hword 0xAEED
    .hword 0xAEE5
    .hword 0xAEDD
    .hword 0xAED5
    .hword 0xAECD
    .hword 0xAEC5
    .hword 0xA6FD
    .hword 0xA6F5
    .hword 0xA6ED
    .hword 0xA6E5
    .hword 0xA6DD
    .hword 0xA6D5
    .hword 0xA6CD
    .hword 0xA6C5
    .hword 0xAEF9
    .hword 0xAEF1
    .hword 0xAEE9
    .hword 0xAEE1
    .hword 0xAED9
    .hword 0xAED1
    .hword 0xAEC9
    .hword 0xAEC1
    .hword 0xA6F9
    .hword 0xA6F1
    .hword 0xA6E9
    .hword 0xA6E1
    .hword 0xA6D9
    .hword 0xA6D1
    .hword 0xA6C9
    .hword 0xA6C1
    .hword 0xAE7D
    .hword 0xAE75
    .hword 0xAE6D
    .hword 0xAE65
    .hword 0xAE5D
    .hword 0xAE55
    .hword 0xAE4D
    .hword 0xAE45
    .hword 0xA67D
    .hword 0xA675
    .hword 0xA66D
    .hword 0xA665
    .hword 0xA65D
    .hword 0xA655
    .hword 0xA64D
    .hword 0xA645
    .hword 0xAE79
    .hword 0xAE71
    .hword 0xAE69
    .hword 0xAE61
    .hword 0xAE59
    .hword 0xAE51
    .hword 0xAE49
    .hword 0xAE41
    .hword 0xA679
    .hword 0xA671
    .hword 0xA669
    .hword 0xA661
    .hword 0xA659
    .hword 0xA651
    .hword 0xA649
    .hword 0xA641
    .hword 0xAEBD
    .hword 0xAEB5
    .hword 0xAEAD
    .hword 0xAEA5
    .hword 0xAE9D
    .hword 0xAE95
    .hword 0xAE8D
    .hword 0xAE85
    .hword 0xA6BD
    .hword 0xA6B5
    .hword 0xA6AD
    .hword 0xA6A5
    .hword 0xA69D
    .hword 0xA695
    .hword 0xA68D
    .hword 0xA685
    .hword 0xAEB9
    .hword 0xAEB1
    .hword 0xAEA9
    .hword 0xAEA1
    .hword 0xAE99
    .hword 0xAE91
    .hword 0xAE89
    .hword 0xAE81
    .hword 0xA6B9
    .hword 0xA6B1
    .hword 0xA6A9
    .hword 0xA6A1
    .hword 0xA699
    .hword 0xA691
    .hword 0xA689
    .hword 0xA681
    .hword 0xAE3D
    .hword 0xAE35
    .hword 0xAE2D
    .hword 0xAE25
    .hword 0xAE1D
    .hword 0xAE15
    .hword 0xAE0D
    .hword 0xAE05
    .hword 0xA63D
    .hword 0xA635
    .hword 0xA62D
    .hword 0xA625
    .hword 0xA61D
    .hword 0xA615
    .hword 0xA60D
    .hword 0xA605
    .hword 0xAE39
    .hword 0xAE31
    .hword 0xAE29
    .hword 0xAE21
    .hword 0xAE19
    .hword 0xAE11
    .hword 0xAE09
    .hword 0xAE01
    .hword 0xA639
    .hword 0xA631
    .hword 0xA629
    .hword 0xA621
    .hword 0xA619
    .hword 0xA611
    .hword 0xA609
    .hword 0xA601
    .hword 0xACFD
    .hword 0xACF5
    .hword 0xACED
    .hword 0xACE5
    .hword 0xACDD
    .hword 0xACD5
    .hword 0xACCD
    .hword 0xACC5
    .hword 0xA4FD
    .hword 0xA4F5
    .hword 0xA4ED
    .hword 0xA4E5
    .hword 0xA4DD
    .hword 0xA4D5
    .hword 0xA4CD
    .hword 0xA4C5
    .hword 0xACF9
    .hword 0xACF1
    .hword 0xACE9
    .hword 0xACE1
    .hword 0xACD9
    .hword 0xACD1
    .hword 0xACC9
    .hword 0xACC1
    .hword 0xA4F9
    .hword 0xA4F1
    .hword 0xA4E9
    .hword 0xA4E1
    .hword 0xA4D9
    .hword 0xA4D1
    .hword 0xA4C9
    .hword 0xA4C1
    .hword 0xAC7D
    .hword 0xAC75
    .hword 0xAC6D
    .hword 0xAC65
    .hword 0xAC5D
    .hword 0xAC55
    .hword 0xAC4D
    .hword 0xAC45
    .hword 0xA47D
    .hword 0xA475
    .hword 0xA46D
    .hword 0xA465
    .hword 0xA45D
    .hword 0xA455
    .hword 0xA44D
    .hword 0xA445
    .hword 0xAC79
    .hword 0xAC71
    .hword 0xAC69
    .hword 0xAC61
    .hword 0xAC59
    .hword 0xAC51
    .hword 0xAC49
    .hword 0xAC41
    .hword 0xA479
    .hword 0xA471
    .hword 0xA469
    .hword 0xA461
    .hword 0xA459
    .hword 0xA451
    .hword 0xA449
    .hword 0xA441
    .hword 0xACBD
    .hword 0xACB5
    .hword 0xACAD
    .hword 0xACA5
    .hword 0xAC9D
    .hword 0xAC95
    .hword 0xAC8D
    .hword 0xAC85
    .hword 0xA4BD
    .hword 0xA4B5
    .hword 0xA4AD
    .hword 0xA4A5
    .hword 0xA49D
    .hword 0xA495
    .hword 0xA48D
    .hword 0xA485
    .hword 0xACB9
    .hword 0xACB1
    .hword 0xACA9
    .hword 0xACA1
    .hword 0xAC99
    .hword 0xAC91
    .hword 0xAC89
    .hword 0xAC81
    .hword 0xA4B9
    .hword 0xA4B1
    .hword 0xA4A9
    .hword 0xA4A1
    .hword 0xA499
    .hword 0xA491
    .hword 0xA489
    .hword 0xA481
    .hword 0xAC3D
    .hword 0xAC35
    .hword 0xAC2D
    .hword 0xAC25
    .hword 0xAC1D
    .hword 0xAC15
    .hword 0xAC0D
    .hword 0xAC05
    .hword 0xA43D
    .hword 0xA435
    .hword 0xA42D
    .hword 0xA425
    .hword 0xA41D
    .hword 0xA415
    .hword 0xA40D
    .hword 0xA405
    .hword 0xAC39
    .hword 0xAC31
    .hword 0xAC29
    .hword 0xAC21
    .hword 0xAC19
    .hword 0xAC11
    .hword 0xAC09
    .hword 0xAC01
    .hword 0xA439
    .hword 0xA431
    .hword 0xA429
    .hword 0xA421
    .hword 0xA419
    .hword 0xA411
    .hword 0xA409
    .hword 0xA401
    .hword 0xAAFD
    .hword 0xAAF5
    .hword 0xAAED
    .hword 0xAAE5
    .hword 0xAADD
    .hword 0xAAD5
    .hword 0xAACD
    .hword 0xAAC5
    .hword 0xA2FD
    .hword 0xA2F5
    .hword 0xA2ED
    .hword 0xA2E5
    .hword 0xA2DD
    .hword 0xA2D5
    .hword 0xA2CD
    .hword 0xA2C5
    .hword 0xAAF9
    .hword 0xAAF1
    .hword 0xAAE9
    .hword 0xAAE1
    .hword 0xAAD9
    .hword 0xAAD1
    .hword 0xAAC9
    .hword 0xAAC1
    .hword 0xA2F9
    .hword 0xA2F1
    .hword 0xA2E9
    .hword 0xA2E1
    .hword 0xA2D9
    .hword 0xA2D1
    .hword 0xA2C9
    .hword 0xA2C1
    .hword 0xAA7D
    .hword 0xAA75
    .hword 0xAA6D
    .hword 0xAA65
    .hword 0xAA5D
    .hword 0xAA55
    .hword 0xAA4D
    .hword 0xAA45
    .hword 0xA27D
    .hword 0xA275
    .hword 0xA26D
    .hword 0xA265
    .hword 0xA25D
    .hword 0xA255
    .hword 0xA24D
    .hword 0xA245
    .hword 0xAA79
    .hword 0xAA71
    .hword 0xAA69
    .hword 0xAA61
    .hword 0xAA59
    .hword 0xAA51
    .hword 0xAA49
    .hword 0xAA41
    .hword 0xA279
    .hword 0xA271
    .hword 0xA269
    .hword 0xA261
    .hword 0xA259
    .hword 0xA251
    .hword 0xA249
    .hword 0xA241
    .hword 0xAABD
    .hword 0xAAB5
    .hword 0xAAAD
    .hword 0xAAA5
    .hword 0xAA9D
    .hword 0xAA95
    .hword 0xAA8D
    .hword 0xAA85
    .hword 0xA2BD
    .hword 0xA2B5
    .hword 0xA2AD
    .hword 0xA2A5
    .hword 0xA29D
    .hword 0xA295
    .hword 0xA28D
    .hword 0xA285
    .hword 0xAAB9
    .hword 0xAAB1
    .hword 0xAAA9
    .hword 0xAAA1
    .hword 0xAA99
    .hword 0xAA91
    .hword 0xAA89
    .hword 0xAA81
    .hword 0xA2B9
    .hword 0xA2B1
    .hword 0xA2A9
    .hword 0xA2A1
    .hword 0xA299
    .hword 0xA291
    .hword 0xA289
    .hword 0xA281
    .hword 0xAA3D
    .hword 0xAA35
    .hword 0xAA2D
    .hword 0xAA25
    .hword 0xAA1D
    .hword 0xAA15
    .hword 0xAA0D
    .hword 0xAA05
    .hword 0xA23D
    .hword 0xA235
    .hword 0xA22D
    .hword 0xA225
    .hword 0xA21D
    .hword 0xA215
    .hword 0xA20D
    .hword 0xA205
    .hword 0xAA39
    .hword 0xAA31
    .hword 0xAA29
    .hword 0xAA21
    .hword 0xAA19
    .hword 0xAA11
    .hword 0xAA09
    .hword 0xAA01
    .hword 0xA239
    .hword 0xA231
    .hword 0xA229
    .hword 0xA221
    .hword 0xA219
    .hword 0xA211
    .hword 0xA209
    .hword 0xA201
    .hword 0xA8FD
    .hword 0xA8F5
    .hword 0xA8ED
    .hword 0xA8E5
    .hword 0xA8DD
    .hword 0xA8D5
    .hword 0xA8CD
    .hword 0xA8C5
    .hword 0xA0FD
    .hword 0xA0F5
    .hword 0xA0ED
    .hword 0xA0E5
    .hword 0xA0DD
    .hword 0xA0D5
    .hword 0xA0CD
    .hword 0xA0C5
    .hword 0xA8F9
    .hword 0xA8F1
    .hword 0xA8E9
    .hword 0xA8E1
    .hword 0xA8D9
    .hword 0xA8D1
    .hword 0xA8C9
    .hword 0xA8C1
    .hword 0xA0F9
    .hword 0xA0F1
    .hword 0xA0E9
    .hword 0xA0E1
    .hword 0xA0D9
    .hword 0xA0D1
    .hword 0xA0C9
    .hword 0xA0C1
    .hword 0xA87D
    .hword 0xA875
    .hword 0xA86D
    .hword 0xA865
    .hword 0xA85D
    .hword 0xA855
    .hword 0xA84D
    .hword 0xA845
    .hword 0xA07D
    .hword 0xA075
    .hword 0xA06D
    .hword 0xA065
    .hword 0xA05D
    .hword 0xA055
    .hword 0xA04D
    .hword 0xA045
    .hword 0xA879
    .hword 0xA871
    .hword 0xA869
    .hword 0xA861
    .hword 0xA859
    .hword 0xA851
    .hword 0xA849
    .hword 0xA841
    .hword 0xA079
    .hword 0xA071
    .hword 0xA069
    .hword 0xA061
    .hword 0xA059
    .hword 0xA051
    .hword 0xA049
    .hword 0xA041
    .hword 0xA8BD
    .hword 0xA8B5
    .hword 0xA8AD
    .hword 0xA8A5
    .hword 0xA89D
    .hword 0xA895
    .hword 0xA88D
    .hword 0xA885
    .hword 0xA0BD
    .hword 0xA0B5
    .hword 0xA0AD
    .hword 0xA0A5
    .hword 0xA09D
    .hword 0xA095
    .hword 0xA08D
    .hword 0xA085
    .hword 0xA8B9
    .hword 0xA8B1
    .hword 0xA8A9
    .hword 0xA8A1
    .hword 0xA899
    .hword 0xA891
    .hword 0xA889
    .hword 0xA881
    .hword 0xA0B9
    .hword 0xA0B1
    .hword 0xA0A9
    .hword 0xA0A1
    .hword 0xA099
    .hword 0xA091
    .hword 0xA089
    .hword 0xA081
    .hword 0xA83D
    .hword 0xA835
    .hword 0xA82D
    .hword 0xA825
    .hword 0xA81D
    .hword 0xA815
    .hword 0xA80D
    .hword 0xA805
    .hword 0xA03D
    .hword 0xA035
    .hword 0xA02D
    .hword 0xA025
    .hword 0xA01D
    .hword 0xA015
    .hword 0xA00D
    .hword 0xA005
    .hword 0xA839
    .hword 0xA831
    .hword 0xA829
    .hword 0xA821
    .hword 0xA819
    .hword 0xA811
    .hword 0xA809
    .hword 0xA801
    .hword 0xA039
    .hword 0xA031
    .hword 0xA029
    .hword 0xA021
    .hword 0xA019
    .hword 0xA011
    .hword 0xA009
cjp_pad:
    c.jr    x21
cjp_done:
    c.li    x25, 1
    c.slli  x25, 1
    c.slli  x25, 1
    c.slli  x25, 1
    c.addi  x25, 1
    c.slli  x25, 1
    c.addi  x25, 1
    c.slli  x25, 1
    c.slli  x25, 1
    c.addi  x25, 1

    la      x16, cjn_lad
    la      x21, cjn_next
    la      x22, cjn_done
    c.li    x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
cjn_drv:
    c.jr    x16
cjn_next:
    c.addi  x16, 2
    c.addi  x15, -1
    c.bnez  x15, cjn_drv
    c.jr    x22
cjn_pad:
    c.jr    x21
cjn_lad:
    .hword 0xBFFD
    .hword 0xBFF5
    .hword 0xBFED
    .hword 0xBFE5
    .hword 0xBFDD
    .hword 0xBFD5
    .hword 0xBFCD
    .hword 0xBFC5
    .hword 0xB7FD
    .hword 0xB7F5
    .hword 0xB7ED
    .hword 0xB7E5
    .hword 0xB7DD
    .hword 0xB7D5
    .hword 0xB7CD
    .hword 0xB7C5
    .hword 0xBFF9
    .hword 0xBFF1
    .hword 0xBFE9
    .hword 0xBFE1
    .hword 0xBFD9
    .hword 0xBFD1
    .hword 0xBFC9
    .hword 0xBFC1
    .hword 0xB7F9
    .hword 0xB7F1
    .hword 0xB7E9
    .hword 0xB7E1
    .hword 0xB7D9
    .hword 0xB7D1
    .hword 0xB7C9
    .hword 0xB7C1
    .hword 0xBF7D
    .hword 0xBF75
    .hword 0xBF6D
    .hword 0xBF65
    .hword 0xBF5D
    .hword 0xBF55
    .hword 0xBF4D
    .hword 0xBF45
    .hword 0xB77D
    .hword 0xB775
    .hword 0xB76D
    .hword 0xB765
    .hword 0xB75D
    .hword 0xB755
    .hword 0xB74D
    .hword 0xB745
    .hword 0xBF79
    .hword 0xBF71
    .hword 0xBF69
    .hword 0xBF61
    .hword 0xBF59
    .hword 0xBF51
    .hword 0xBF49
    .hword 0xBF41
    .hword 0xB779
    .hword 0xB771
    .hword 0xB769
    .hword 0xB761
    .hword 0xB759
    .hword 0xB751
    .hword 0xB749
    .hword 0xB741
    .hword 0xBFBD
    .hword 0xBFB5
    .hword 0xBFAD
    .hword 0xBFA5
    .hword 0xBF9D
    .hword 0xBF95
    .hword 0xBF8D
    .hword 0xBF85
    .hword 0xB7BD
    .hword 0xB7B5
    .hword 0xB7AD
    .hword 0xB7A5
    .hword 0xB79D
    .hword 0xB795
    .hword 0xB78D
    .hword 0xB785
    .hword 0xBFB9
    .hword 0xBFB1
    .hword 0xBFA9
    .hword 0xBFA1
    .hword 0xBF99
    .hword 0xBF91
    .hword 0xBF89
    .hword 0xBF81
    .hword 0xB7B9
    .hword 0xB7B1
    .hword 0xB7A9
    .hword 0xB7A1
    .hword 0xB799
    .hword 0xB791
    .hword 0xB789
    .hword 0xB781
    .hword 0xBF3D
    .hword 0xBF35
    .hword 0xBF2D
    .hword 0xBF25
    .hword 0xBF1D
    .hword 0xBF15
    .hword 0xBF0D
    .hword 0xBF05
    .hword 0xB73D
    .hword 0xB735
    .hword 0xB72D
    .hword 0xB725
    .hword 0xB71D
    .hword 0xB715
    .hword 0xB70D
    .hword 0xB705
    .hword 0xBF39
    .hword 0xBF31
    .hword 0xBF29
    .hword 0xBF21
    .hword 0xBF19
    .hword 0xBF11
    .hword 0xBF09
    .hword 0xBF01
    .hword 0xB739
    .hword 0xB731
    .hword 0xB729
    .hword 0xB721
    .hword 0xB719
    .hword 0xB711
    .hword 0xB709
    .hword 0xB701
    .hword 0xBDFD
    .hword 0xBDF5
    .hword 0xBDED
    .hword 0xBDE5
    .hword 0xBDDD
    .hword 0xBDD5
    .hword 0xBDCD
    .hword 0xBDC5
    .hword 0xB5FD
    .hword 0xB5F5
    .hword 0xB5ED
    .hword 0xB5E5
    .hword 0xB5DD
    .hword 0xB5D5
    .hword 0xB5CD
    .hword 0xB5C5
    .hword 0xBDF9
    .hword 0xBDF1
    .hword 0xBDE9
    .hword 0xBDE1
    .hword 0xBDD9
    .hword 0xBDD1
    .hword 0xBDC9
    .hword 0xBDC1
    .hword 0xB5F9
    .hword 0xB5F1
    .hword 0xB5E9
    .hword 0xB5E1
    .hword 0xB5D9
    .hword 0xB5D1
    .hword 0xB5C9
    .hword 0xB5C1
    .hword 0xBD7D
    .hword 0xBD75
    .hword 0xBD6D
    .hword 0xBD65
    .hword 0xBD5D
    .hword 0xBD55
    .hword 0xBD4D
    .hword 0xBD45
    .hword 0xB57D
    .hword 0xB575
    .hword 0xB56D
    .hword 0xB565
    .hword 0xB55D
    .hword 0xB555
    .hword 0xB54D
    .hword 0xB545
    .hword 0xBD79
    .hword 0xBD71
    .hword 0xBD69
    .hword 0xBD61
    .hword 0xBD59
    .hword 0xBD51
    .hword 0xBD49
    .hword 0xBD41
    .hword 0xB579
    .hword 0xB571
    .hword 0xB569
    .hword 0xB561
    .hword 0xB559
    .hword 0xB551
    .hword 0xB549
    .hword 0xB541
    .hword 0xBDBD
    .hword 0xBDB5
    .hword 0xBDAD
    .hword 0xBDA5
    .hword 0xBD9D
    .hword 0xBD95
    .hword 0xBD8D
    .hword 0xBD85
    .hword 0xB5BD
    .hword 0xB5B5
    .hword 0xB5AD
    .hword 0xB5A5
    .hword 0xB59D
    .hword 0xB595
    .hword 0xB58D
    .hword 0xB585
    .hword 0xBDB9
    .hword 0xBDB1
    .hword 0xBDA9
    .hword 0xBDA1
    .hword 0xBD99
    .hword 0xBD91
    .hword 0xBD89
    .hword 0xBD81
    .hword 0xB5B9
    .hword 0xB5B1
    .hword 0xB5A9
    .hword 0xB5A1
    .hword 0xB599
    .hword 0xB591
    .hword 0xB589
    .hword 0xB581
    .hword 0xBD3D
    .hword 0xBD35
    .hword 0xBD2D
    .hword 0xBD25
    .hword 0xBD1D
    .hword 0xBD15
    .hword 0xBD0D
    .hword 0xBD05
    .hword 0xB53D
    .hword 0xB535
    .hword 0xB52D
    .hword 0xB525
    .hword 0xB51D
    .hword 0xB515
    .hword 0xB50D
    .hword 0xB505
    .hword 0xBD39
    .hword 0xBD31
    .hword 0xBD29
    .hword 0xBD21
    .hword 0xBD19
    .hword 0xBD11
    .hword 0xBD09
    .hword 0xBD01
    .hword 0xB539
    .hword 0xB531
    .hword 0xB529
    .hword 0xB521
    .hword 0xB519
    .hword 0xB511
    .hword 0xB509
    .hword 0xB501
    .hword 0xBBFD
    .hword 0xBBF5
    .hword 0xBBED
    .hword 0xBBE5
    .hword 0xBBDD
    .hword 0xBBD5
    .hword 0xBBCD
    .hword 0xBBC5
    .hword 0xB3FD
    .hword 0xB3F5
    .hword 0xB3ED
    .hword 0xB3E5
    .hword 0xB3DD
    .hword 0xB3D5
    .hword 0xB3CD
    .hword 0xB3C5
    .hword 0xBBF9
    .hword 0xBBF1
    .hword 0xBBE9
    .hword 0xBBE1
    .hword 0xBBD9
    .hword 0xBBD1
    .hword 0xBBC9
    .hword 0xBBC1
    .hword 0xB3F9
    .hword 0xB3F1
    .hword 0xB3E9
    .hword 0xB3E1
    .hword 0xB3D9
    .hword 0xB3D1
    .hword 0xB3C9
    .hword 0xB3C1
    .hword 0xBB7D
    .hword 0xBB75
    .hword 0xBB6D
    .hword 0xBB65
    .hword 0xBB5D
    .hword 0xBB55
    .hword 0xBB4D
    .hword 0xBB45
    .hword 0xB37D
    .hword 0xB375
    .hword 0xB36D
    .hword 0xB365
    .hword 0xB35D
    .hword 0xB355
    .hword 0xB34D
    .hword 0xB345
    .hword 0xBB79
    .hword 0xBB71
    .hword 0xBB69
    .hword 0xBB61
    .hword 0xBB59
    .hword 0xBB51
    .hword 0xBB49
    .hword 0xBB41
    .hword 0xB379
    .hword 0xB371
    .hword 0xB369
    .hword 0xB361
    .hword 0xB359
    .hword 0xB351
    .hword 0xB349
    .hword 0xB341
    .hword 0xBBBD
    .hword 0xBBB5
    .hword 0xBBAD
    .hword 0xBBA5
    .hword 0xBB9D
    .hword 0xBB95
    .hword 0xBB8D
    .hword 0xBB85
    .hword 0xB3BD
    .hword 0xB3B5
    .hword 0xB3AD
    .hword 0xB3A5
    .hword 0xB39D
    .hword 0xB395
    .hword 0xB38D
    .hword 0xB385
    .hword 0xBBB9
    .hword 0xBBB1
    .hword 0xBBA9
    .hword 0xBBA1
    .hword 0xBB99
    .hword 0xBB91
    .hword 0xBB89
    .hword 0xBB81
    .hword 0xB3B9
    .hword 0xB3B1
    .hword 0xB3A9
    .hword 0xB3A1
    .hword 0xB399
    .hword 0xB391
    .hword 0xB389
    .hword 0xB381
    .hword 0xBB3D
    .hword 0xBB35
    .hword 0xBB2D
    .hword 0xBB25
    .hword 0xBB1D
    .hword 0xBB15
    .hword 0xBB0D
    .hword 0xBB05
    .hword 0xB33D
    .hword 0xB335
    .hword 0xB32D
    .hword 0xB325
    .hword 0xB31D
    .hword 0xB315
    .hword 0xB30D
    .hword 0xB305
    .hword 0xBB39
    .hword 0xBB31
    .hword 0xBB29
    .hword 0xBB21
    .hword 0xBB19
    .hword 0xBB11
    .hword 0xBB09
    .hword 0xBB01
    .hword 0xB339
    .hword 0xB331
    .hword 0xB329
    .hword 0xB321
    .hword 0xB319
    .hword 0xB311
    .hword 0xB309
    .hword 0xB301
    .hword 0xB9FD
    .hword 0xB9F5
    .hword 0xB9ED
    .hword 0xB9E5
    .hword 0xB9DD
    .hword 0xB9D5
    .hword 0xB9CD
    .hword 0xB9C5
    .hword 0xB1FD
    .hword 0xB1F5
    .hword 0xB1ED
    .hword 0xB1E5
    .hword 0xB1DD
    .hword 0xB1D5
    .hword 0xB1CD
    .hword 0xB1C5
    .hword 0xB9F9
    .hword 0xB9F1
    .hword 0xB9E9
    .hword 0xB9E1
    .hword 0xB9D9
    .hword 0xB9D1
    .hword 0xB9C9
    .hword 0xB9C1
    .hword 0xB1F9
    .hword 0xB1F1
    .hword 0xB1E9
    .hword 0xB1E1
    .hword 0xB1D9
    .hword 0xB1D1
    .hword 0xB1C9
    .hword 0xB1C1
    .hword 0xB97D
    .hword 0xB975
    .hword 0xB96D
    .hword 0xB965
    .hword 0xB95D
    .hword 0xB955
    .hword 0xB94D
    .hword 0xB945
    .hword 0xB17D
    .hword 0xB175
    .hword 0xB16D
    .hword 0xB165
    .hword 0xB15D
    .hword 0xB155
    .hword 0xB14D
    .hword 0xB145
    .hword 0xB979
    .hword 0xB971
    .hword 0xB969
    .hword 0xB961
    .hword 0xB959
    .hword 0xB951
    .hword 0xB949
    .hword 0xB941
    .hword 0xB179
    .hword 0xB171
    .hword 0xB169
    .hword 0xB161
    .hword 0xB159
    .hword 0xB151
    .hword 0xB149
    .hword 0xB141
    .hword 0xB9BD
    .hword 0xB9B5
    .hword 0xB9AD
    .hword 0xB9A5
    .hword 0xB99D
    .hword 0xB995
    .hword 0xB98D
    .hword 0xB985
    .hword 0xB1BD
    .hword 0xB1B5
    .hword 0xB1AD
    .hword 0xB1A5
    .hword 0xB19D
    .hword 0xB195
    .hword 0xB18D
    .hword 0xB185
    .hword 0xB9B9
    .hword 0xB9B1
    .hword 0xB9A9
    .hword 0xB9A1
    .hword 0xB999
    .hword 0xB991
    .hword 0xB989
    .hword 0xB981
    .hword 0xB1B9
    .hword 0xB1B1
    .hword 0xB1A9
    .hword 0xB1A1
    .hword 0xB199
    .hword 0xB191
    .hword 0xB189
    .hword 0xB181
    .hword 0xB93D
    .hword 0xB935
    .hword 0xB92D
    .hword 0xB925
    .hword 0xB91D
    .hword 0xB915
    .hword 0xB90D
    .hword 0xB905
    .hword 0xB13D
    .hword 0xB135
    .hword 0xB12D
    .hword 0xB125
    .hword 0xB11D
    .hword 0xB115
    .hword 0xB10D
    .hword 0xB105
    .hword 0xB939
    .hword 0xB931
    .hword 0xB929
    .hword 0xB921
    .hword 0xB919
    .hword 0xB911
    .hword 0xB909
    .hword 0xB901
    .hword 0xB139
    .hword 0xB131
    .hword 0xB129
    .hword 0xB121
    .hword 0xB119
    .hword 0xB111
    .hword 0xB109
    .hword 0xB101
    .hword 0xBEFD
    .hword 0xBEF5
    .hword 0xBEED
    .hword 0xBEE5
    .hword 0xBEDD
    .hword 0xBED5
    .hword 0xBECD
    .hword 0xBEC5
    .hword 0xB6FD
    .hword 0xB6F5
    .hword 0xB6ED
    .hword 0xB6E5
    .hword 0xB6DD
    .hword 0xB6D5
    .hword 0xB6CD
    .hword 0xB6C5
    .hword 0xBEF9
    .hword 0xBEF1
    .hword 0xBEE9
    .hword 0xBEE1
    .hword 0xBED9
    .hword 0xBED1
    .hword 0xBEC9
    .hword 0xBEC1
    .hword 0xB6F9
    .hword 0xB6F1
    .hword 0xB6E9
    .hword 0xB6E1
    .hword 0xB6D9
    .hword 0xB6D1
    .hword 0xB6C9
    .hword 0xB6C1
    .hword 0xBE7D
    .hword 0xBE75
    .hword 0xBE6D
    .hword 0xBE65
    .hword 0xBE5D
    .hword 0xBE55
    .hword 0xBE4D
    .hword 0xBE45
    .hword 0xB67D
    .hword 0xB675
    .hword 0xB66D
    .hword 0xB665
    .hword 0xB65D
    .hword 0xB655
    .hword 0xB64D
    .hword 0xB645
    .hword 0xBE79
    .hword 0xBE71
    .hword 0xBE69
    .hword 0xBE61
    .hword 0xBE59
    .hword 0xBE51
    .hword 0xBE49
    .hword 0xBE41
    .hword 0xB679
    .hword 0xB671
    .hword 0xB669
    .hword 0xB661
    .hword 0xB659
    .hword 0xB651
    .hword 0xB649
    .hword 0xB641
    .hword 0xBEBD
    .hword 0xBEB5
    .hword 0xBEAD
    .hword 0xBEA5
    .hword 0xBE9D
    .hword 0xBE95
    .hword 0xBE8D
    .hword 0xBE85
    .hword 0xB6BD
    .hword 0xB6B5
    .hword 0xB6AD
    .hword 0xB6A5
    .hword 0xB69D
    .hword 0xB695
    .hword 0xB68D
    .hword 0xB685
    .hword 0xBEB9
    .hword 0xBEB1
    .hword 0xBEA9
    .hword 0xBEA1
    .hword 0xBE99
    .hword 0xBE91
    .hword 0xBE89
    .hword 0xBE81
    .hword 0xB6B9
    .hword 0xB6B1
    .hword 0xB6A9
    .hword 0xB6A1
    .hword 0xB699
    .hword 0xB691
    .hword 0xB689
    .hword 0xB681
    .hword 0xBE3D
    .hword 0xBE35
    .hword 0xBE2D
    .hword 0xBE25
    .hword 0xBE1D
    .hword 0xBE15
    .hword 0xBE0D
    .hword 0xBE05
    .hword 0xB63D
    .hword 0xB635
    .hword 0xB62D
    .hword 0xB625
    .hword 0xB61D
    .hword 0xB615
    .hword 0xB60D
    .hword 0xB605
    .hword 0xBE39
    .hword 0xBE31
    .hword 0xBE29
    .hword 0xBE21
    .hword 0xBE19
    .hword 0xBE11
    .hword 0xBE09
    .hword 0xBE01
    .hword 0xB639
    .hword 0xB631
    .hword 0xB629
    .hword 0xB621
    .hword 0xB619
    .hword 0xB611
    .hword 0xB609
    .hword 0xB601
    .hword 0xBCFD
    .hword 0xBCF5
    .hword 0xBCED
    .hword 0xBCE5
    .hword 0xBCDD
    .hword 0xBCD5
    .hword 0xBCCD
    .hword 0xBCC5
    .hword 0xB4FD
    .hword 0xB4F5
    .hword 0xB4ED
    .hword 0xB4E5
    .hword 0xB4DD
    .hword 0xB4D5
    .hword 0xB4CD
    .hword 0xB4C5
    .hword 0xBCF9
    .hword 0xBCF1
    .hword 0xBCE9
    .hword 0xBCE1
    .hword 0xBCD9
    .hword 0xBCD1
    .hword 0xBCC9
    .hword 0xBCC1
    .hword 0xB4F9
    .hword 0xB4F1
    .hword 0xB4E9
    .hword 0xB4E1
    .hword 0xB4D9
    .hword 0xB4D1
    .hword 0xB4C9
    .hword 0xB4C1
    .hword 0xBC7D
    .hword 0xBC75
    .hword 0xBC6D
    .hword 0xBC65
    .hword 0xBC5D
    .hword 0xBC55
    .hword 0xBC4D
    .hword 0xBC45
    .hword 0xB47D
    .hword 0xB475
    .hword 0xB46D
    .hword 0xB465
    .hword 0xB45D
    .hword 0xB455
    .hword 0xB44D
    .hword 0xB445
    .hword 0xBC79
    .hword 0xBC71
    .hword 0xBC69
    .hword 0xBC61
    .hword 0xBC59
    .hword 0xBC51
    .hword 0xBC49
    .hword 0xBC41
    .hword 0xB479
    .hword 0xB471
    .hword 0xB469
    .hword 0xB461
    .hword 0xB459
    .hword 0xB451
    .hword 0xB449
    .hword 0xB441
    .hword 0xBCBD
    .hword 0xBCB5
    .hword 0xBCAD
    .hword 0xBCA5
    .hword 0xBC9D
    .hword 0xBC95
    .hword 0xBC8D
    .hword 0xBC85
    .hword 0xB4BD
    .hword 0xB4B5
    .hword 0xB4AD
    .hword 0xB4A5
    .hword 0xB49D
    .hword 0xB495
    .hword 0xB48D
    .hword 0xB485
    .hword 0xBCB9
    .hword 0xBCB1
    .hword 0xBCA9
    .hword 0xBCA1
    .hword 0xBC99
    .hword 0xBC91
    .hword 0xBC89
    .hword 0xBC81
    .hword 0xB4B9
    .hword 0xB4B1
    .hword 0xB4A9
    .hword 0xB4A1
    .hword 0xB499
    .hword 0xB491
    .hword 0xB489
    .hword 0xB481
    .hword 0xBC3D
    .hword 0xBC35
    .hword 0xBC2D
    .hword 0xBC25
    .hword 0xBC1D
    .hword 0xBC15
    .hword 0xBC0D
    .hword 0xBC05
    .hword 0xB43D
    .hword 0xB435
    .hword 0xB42D
    .hword 0xB425
    .hword 0xB41D
    .hword 0xB415
    .hword 0xB40D
    .hword 0xB405
    .hword 0xBC39
    .hword 0xBC31
    .hword 0xBC29
    .hword 0xBC21
    .hword 0xBC19
    .hword 0xBC11
    .hword 0xBC09
    .hword 0xBC01
    .hword 0xB439
    .hword 0xB431
    .hword 0xB429
    .hword 0xB421
    .hword 0xB419
    .hword 0xB411
    .hword 0xB409
    .hword 0xB401
    .hword 0xBAFD
    .hword 0xBAF5
    .hword 0xBAED
    .hword 0xBAE5
    .hword 0xBADD
    .hword 0xBAD5
    .hword 0xBACD
    .hword 0xBAC5
    .hword 0xB2FD
    .hword 0xB2F5
    .hword 0xB2ED
    .hword 0xB2E5
    .hword 0xB2DD
    .hword 0xB2D5
    .hword 0xB2CD
    .hword 0xB2C5
    .hword 0xBAF9
    .hword 0xBAF1
    .hword 0xBAE9
    .hword 0xBAE1
    .hword 0xBAD9
    .hword 0xBAD1
    .hword 0xBAC9
    .hword 0xBAC1
    .hword 0xB2F9
    .hword 0xB2F1
    .hword 0xB2E9
    .hword 0xB2E1
    .hword 0xB2D9
    .hword 0xB2D1
    .hword 0xB2C9
    .hword 0xB2C1
    .hword 0xBA7D
    .hword 0xBA75
    .hword 0xBA6D
    .hword 0xBA65
    .hword 0xBA5D
    .hword 0xBA55
    .hword 0xBA4D
    .hword 0xBA45
    .hword 0xB27D
    .hword 0xB275
    .hword 0xB26D
    .hword 0xB265
    .hword 0xB25D
    .hword 0xB255
    .hword 0xB24D
    .hword 0xB245
    .hword 0xBA79
    .hword 0xBA71
    .hword 0xBA69
    .hword 0xBA61
    .hword 0xBA59
    .hword 0xBA51
    .hword 0xBA49
    .hword 0xBA41
    .hword 0xB279
    .hword 0xB271
    .hword 0xB269
    .hword 0xB261
    .hword 0xB259
    .hword 0xB251
    .hword 0xB249
    .hword 0xB241
    .hword 0xBABD
    .hword 0xBAB5
    .hword 0xBAAD
    .hword 0xBAA5
    .hword 0xBA9D
    .hword 0xBA95
    .hword 0xBA8D
    .hword 0xBA85
    .hword 0xB2BD
    .hword 0xB2B5
    .hword 0xB2AD
    .hword 0xB2A5
    .hword 0xB29D
    .hword 0xB295
    .hword 0xB28D
    .hword 0xB285
    .hword 0xBAB9
    .hword 0xBAB1
    .hword 0xBAA9
    .hword 0xBAA1
    .hword 0xBA99
    .hword 0xBA91
    .hword 0xBA89
    .hword 0xBA81
    .hword 0xB2B9
    .hword 0xB2B1
    .hword 0xB2A9
    .hword 0xB2A1
    .hword 0xB299
    .hword 0xB291
    .hword 0xB289
    .hword 0xB281
    .hword 0xBA3D
    .hword 0xBA35
    .hword 0xBA2D
    .hword 0xBA25
    .hword 0xBA1D
    .hword 0xBA15
    .hword 0xBA0D
    .hword 0xBA05
    .hword 0xB23D
    .hword 0xB235
    .hword 0xB22D
    .hword 0xB225
    .hword 0xB21D
    .hword 0xB215
    .hword 0xB20D
    .hword 0xB205
    .hword 0xBA39
    .hword 0xBA31
    .hword 0xBA29
    .hword 0xBA21
    .hword 0xBA19
    .hword 0xBA11
    .hword 0xBA09
    .hword 0xBA01
    .hword 0xB239
    .hword 0xB231
    .hword 0xB229
    .hword 0xB221
    .hword 0xB219
    .hword 0xB211
    .hword 0xB209
    .hword 0xB201
    .hword 0xB8FD
    .hword 0xB8F5
    .hword 0xB8ED
    .hword 0xB8E5
    .hword 0xB8DD
    .hword 0xB8D5
    .hword 0xB8CD
    .hword 0xB8C5
    .hword 0xB0FD
    .hword 0xB0F5
    .hword 0xB0ED
    .hword 0xB0E5
    .hword 0xB0DD
    .hword 0xB0D5
    .hword 0xB0CD
    .hword 0xB0C5
    .hword 0xB8F9
    .hword 0xB8F1
    .hword 0xB8E9
    .hword 0xB8E1
    .hword 0xB8D9
    .hword 0xB8D1
    .hword 0xB8C9
    .hword 0xB8C1
    .hword 0xB0F9
    .hword 0xB0F1
    .hword 0xB0E9
    .hword 0xB0E1
    .hword 0xB0D9
    .hword 0xB0D1
    .hword 0xB0C9
    .hword 0xB0C1
    .hword 0xB87D
    .hword 0xB875
    .hword 0xB86D
    .hword 0xB865
    .hword 0xB85D
    .hword 0xB855
    .hword 0xB84D
    .hword 0xB845
    .hword 0xB07D
    .hword 0xB075
    .hword 0xB06D
    .hword 0xB065
    .hword 0xB05D
    .hword 0xB055
    .hword 0xB04D
    .hword 0xB045
    .hword 0xB879
    .hword 0xB871
    .hword 0xB869
    .hword 0xB861
    .hword 0xB859
    .hword 0xB851
    .hword 0xB849
    .hword 0xB841
    .hword 0xB079
    .hword 0xB071
    .hword 0xB069
    .hword 0xB061
    .hword 0xB059
    .hword 0xB051
    .hword 0xB049
    .hword 0xB041
    .hword 0xB8BD
    .hword 0xB8B5
    .hword 0xB8AD
    .hword 0xB8A5
    .hword 0xB89D
    .hword 0xB895
    .hword 0xB88D
    .hword 0xB885
    .hword 0xB0BD
    .hword 0xB0B5
    .hword 0xB0AD
    .hword 0xB0A5
    .hword 0xB09D
    .hword 0xB095
    .hword 0xB08D
    .hword 0xB085
    .hword 0xB8B9
    .hword 0xB8B1
    .hword 0xB8A9
    .hword 0xB8A1
    .hword 0xB899
    .hword 0xB891
    .hword 0xB889
    .hword 0xB881
    .hword 0xB0B9
    .hword 0xB0B1
    .hword 0xB0A9
    .hword 0xB0A1
    .hword 0xB099
    .hword 0xB091
    .hword 0xB089
    .hword 0xB081
    .hword 0xB83D
    .hword 0xB835
    .hword 0xB82D
    .hword 0xB825
    .hword 0xB81D
    .hword 0xB815
    .hword 0xB80D
    .hword 0xB805
    .hword 0xB03D
    .hword 0xB035
    .hword 0xB02D
    .hword 0xB025
    .hword 0xB01D
    .hword 0xB015
    .hword 0xB00D
    .hword 0xB005
    .hword 0xB839
    .hword 0xB831
    .hword 0xB829
    .hword 0xB821
    .hword 0xB819
    .hword 0xB811
    .hword 0xB809
    .hword 0xB801
    .hword 0xB039
    .hword 0xB031
    .hword 0xB029
    .hword 0xB021
    .hword 0xB019
    .hword 0xB011
    .hword 0xB009
    .hword 0xB001
cjn_done:
    c.li    x26, 1
    c.slli  x26, 1
    c.slli  x26, 1
    c.slli  x26, 1
    c.addi  x26, 1
    c.slli  x26, 1
    c.addi  x26, 1
    c.slli  x26, 1
    c.addi  x26, 1
    c.slli  x26, 1

    la      x16, cjalp_lad
    la      x21, cjalp_next
    la      x22, cjalp_done
    c.li    x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
    c.slli  x15, 1
    c.addi  x15, 1
cjalp_drv:
    c.jr    x16
cjalp_next:
    c.addi  x16, 2
    c.addi  x15, -1
    c.bnez  x15, cjalp_drv
    c.jr    x22
cjalp_lad:
    .hword 0x2FFD
    .hword 0x2FF5
    .hword 0x2FED
    .hword 0x2FE5
    .hword 0x2FDD
    .hword 0x2FD5
    .hword 0x2FCD
    .hword 0x2FC5
    .hword 0x27FD
    .hword 0x27F5
    .hword 0x27ED
    .hword 0x27E5
    .hword 0x27DD
    .hword 0x27D5
    .hword 0x27CD
    .hword 0x27C5
    .hword 0x2FF9
    .hword 0x2FF1
    .hword 0x2FE9
    .hword 0x2FE1
    .hword 0x2FD9
    .hword 0x2FD1
    .hword 0x2FC9
    .hword 0x2FC1
    .hword 0x27F9
    .hword 0x27F1
    .hword 0x27E9
    .hword 0x27E1
    .hword 0x27D9
    .hword 0x27D1
    .hword 0x27C9
    .hword 0x27C1
    .hword 0x2F7D
    .hword 0x2F75
    .hword 0x2F6D
    .hword 0x2F65
    .hword 0x2F5D
    .hword 0x2F55
    .hword 0x2F4D
    .hword 0x2F45
    .hword 0x277D
    .hword 0x2775
    .hword 0x276D
    .hword 0x2765
    .hword 0x275D
    .hword 0x2755
    .hword 0x274D
    .hword 0x2745
    .hword 0x2F79
    .hword 0x2F71
    .hword 0x2F69
    .hword 0x2F61
    .hword 0x2F59
    .hword 0x2F51
    .hword 0x2F49
    .hword 0x2F41
    .hword 0x2779
    .hword 0x2771
    .hword 0x2769
    .hword 0x2761
    .hword 0x2759
    .hword 0x2751
    .hword 0x2749
    .hword 0x2741
    .hword 0x2FBD
    .hword 0x2FB5
    .hword 0x2FAD
    .hword 0x2FA5
    .hword 0x2F9D
    .hword 0x2F95
    .hword 0x2F8D
    .hword 0x2F85
    .hword 0x27BD
    .hword 0x27B5
    .hword 0x27AD
    .hword 0x27A5
    .hword 0x279D
    .hword 0x2795
    .hword 0x278D
    .hword 0x2785
    .hword 0x2FB9
    .hword 0x2FB1
    .hword 0x2FA9
    .hword 0x2FA1
    .hword 0x2F99
    .hword 0x2F91
    .hword 0x2F89
    .hword 0x2F81
    .hword 0x27B9
    .hword 0x27B1
    .hword 0x27A9
    .hword 0x27A1
    .hword 0x2799
    .hword 0x2791
    .hword 0x2789
    .hword 0x2781
    .hword 0x2F3D
    .hword 0x2F35
    .hword 0x2F2D
    .hword 0x2F25
    .hword 0x2F1D
    .hword 0x2F15
    .hword 0x2F0D
    .hword 0x2F05
    .hword 0x273D
    .hword 0x2735
    .hword 0x272D
    .hword 0x2725
    .hword 0x271D
    .hword 0x2715
    .hword 0x270D
    .hword 0x2705
    .hword 0x2F39
    .hword 0x2F31
    .hword 0x2F29
    .hword 0x2F21
    .hword 0x2F19
    .hword 0x2F11
    .hword 0x2F09
    .hword 0x2F01
    .hword 0x2739
    .hword 0x2731
    .hword 0x2729
    .hword 0x2721
    .hword 0x2719
    .hword 0x2711
    .hword 0x2709
    .hword 0x2701
    .hword 0x2DFD
    .hword 0x2DF5
    .hword 0x2DED
    .hword 0x2DE5
    .hword 0x2DDD
    .hword 0x2DD5
    .hword 0x2DCD
    .hword 0x2DC5
    .hword 0x25FD
    .hword 0x25F5
    .hword 0x25ED
    .hword 0x25E5
    .hword 0x25DD
    .hword 0x25D5
    .hword 0x25CD
    .hword 0x25C5
    .hword 0x2DF9
    .hword 0x2DF1
    .hword 0x2DE9
    .hword 0x2DE1
    .hword 0x2DD9
    .hword 0x2DD1
    .hword 0x2DC9
    .hword 0x2DC1
    .hword 0x25F9
    .hword 0x25F1
    .hword 0x25E9
    .hword 0x25E1
    .hword 0x25D9
    .hword 0x25D1
    .hword 0x25C9
    .hword 0x25C1
    .hword 0x2D7D
    .hword 0x2D75
    .hword 0x2D6D
    .hword 0x2D65
    .hword 0x2D5D
    .hword 0x2D55
    .hword 0x2D4D
    .hword 0x2D45
    .hword 0x257D
    .hword 0x2575
    .hword 0x256D
    .hword 0x2565
    .hword 0x255D
    .hword 0x2555
    .hword 0x254D
    .hword 0x2545
    .hword 0x2D79
    .hword 0x2D71
    .hword 0x2D69
    .hword 0x2D61
    .hword 0x2D59
    .hword 0x2D51
    .hword 0x2D49
    .hword 0x2D41
    .hword 0x2579
    .hword 0x2571
    .hword 0x2569
    .hword 0x2561
    .hword 0x2559
    .hword 0x2551
    .hword 0x2549
    .hword 0x2541
    .hword 0x2DBD
    .hword 0x2DB5
    .hword 0x2DAD
    .hword 0x2DA5
    .hword 0x2D9D
    .hword 0x2D95
    .hword 0x2D8D
    .hword 0x2D85
    .hword 0x25BD
    .hword 0x25B5
    .hword 0x25AD
    .hword 0x25A5
    .hword 0x259D
    .hword 0x2595
    .hword 0x258D
    .hword 0x2585
    .hword 0x2DB9
    .hword 0x2DB1
    .hword 0x2DA9
    .hword 0x2DA1
    .hword 0x2D99
    .hword 0x2D91
    .hword 0x2D89
    .hword 0x2D81
    .hword 0x25B9
    .hword 0x25B1
    .hword 0x25A9
    .hword 0x25A1
    .hword 0x2599
    .hword 0x2591
    .hword 0x2589
    .hword 0x2581
    .hword 0x2D3D
    .hword 0x2D35
    .hword 0x2D2D
    .hword 0x2D25
    .hword 0x2D1D
    .hword 0x2D15
    .hword 0x2D0D
    .hword 0x2D05
    .hword 0x253D
    .hword 0x2535
    .hword 0x252D
    .hword 0x2525
    .hword 0x251D
    .hword 0x2515
    .hword 0x250D
    .hword 0x2505
    .hword 0x2D39
    .hword 0x2D31
    .hword 0x2D29
    .hword 0x2D21
    .hword 0x2D19
    .hword 0x2D11
    .hword 0x2D09
    .hword 0x2D01
    .hword 0x2539
    .hword 0x2531
    .hword 0x2529
    .hword 0x2521
    .hword 0x2519
    .hword 0x2511
    .hword 0x2509
    .hword 0x2501
    .hword 0x2BFD
    .hword 0x2BF5
    .hword 0x2BED
    .hword 0x2BE5
    .hword 0x2BDD
    .hword 0x2BD5
    .hword 0x2BCD
    .hword 0x2BC5
    .hword 0x23FD
    .hword 0x23F5
    .hword 0x23ED
    .hword 0x23E5
    .hword 0x23DD
    .hword 0x23D5
    .hword 0x23CD
    .hword 0x23C5
    .hword 0x2BF9
    .hword 0x2BF1
    .hword 0x2BE9
    .hword 0x2BE1
    .hword 0x2BD9
    .hword 0x2BD1
    .hword 0x2BC9
    .hword 0x2BC1
    .hword 0x23F9
    .hword 0x23F1
    .hword 0x23E9
    .hword 0x23E1
    .hword 0x23D9
    .hword 0x23D1
    .hword 0x23C9
    .hword 0x23C1
    .hword 0x2B7D
    .hword 0x2B75
    .hword 0x2B6D
    .hword 0x2B65
    .hword 0x2B5D
    .hword 0x2B55
    .hword 0x2B4D
    .hword 0x2B45
    .hword 0x237D
    .hword 0x2375
    .hword 0x236D
    .hword 0x2365
    .hword 0x235D
    .hword 0x2355
    .hword 0x234D
    .hword 0x2345
    .hword 0x2B79
    .hword 0x2B71
    .hword 0x2B69
    .hword 0x2B61
    .hword 0x2B59
    .hword 0x2B51
    .hword 0x2B49
    .hword 0x2B41
    .hword 0x2379
    .hword 0x2371
    .hword 0x2369
    .hword 0x2361
    .hword 0x2359
    .hword 0x2351
    .hword 0x2349
    .hword 0x2341
    .hword 0x2BBD
    .hword 0x2BB5
    .hword 0x2BAD
    .hword 0x2BA5
    .hword 0x2B9D
    .hword 0x2B95
    .hword 0x2B8D
    .hword 0x2B85
    .hword 0x23BD
    .hword 0x23B5
    .hword 0x23AD
    .hword 0x23A5
    .hword 0x239D
    .hword 0x2395
    .hword 0x238D
    .hword 0x2385
    .hword 0x2BB9
    .hword 0x2BB1
    .hword 0x2BA9
    .hword 0x2BA1
    .hword 0x2B99
    .hword 0x2B91
    .hword 0x2B89
    .hword 0x2B81
    .hword 0x23B9
    .hword 0x23B1
    .hword 0x23A9
    .hword 0x23A1
    .hword 0x2399
    .hword 0x2391
    .hword 0x2389
    .hword 0x2381
    .hword 0x2B3D
    .hword 0x2B35
    .hword 0x2B2D
    .hword 0x2B25
    .hword 0x2B1D
    .hword 0x2B15
    .hword 0x2B0D
    .hword 0x2B05
    .hword 0x233D
    .hword 0x2335
    .hword 0x232D
    .hword 0x2325
    .hword 0x231D
    .hword 0x2315
    .hword 0x230D
    .hword 0x2305
    .hword 0x2B39
    .hword 0x2B31
    .hword 0x2B29
    .hword 0x2B21
    .hword 0x2B19
    .hword 0x2B11
    .hword 0x2B09
    .hword 0x2B01
    .hword 0x2339
    .hword 0x2331
    .hword 0x2329
    .hword 0x2321
    .hword 0x2319
    .hword 0x2311
    .hword 0x2309
    .hword 0x2301
    .hword 0x29FD
    .hword 0x29F5
    .hword 0x29ED
    .hword 0x29E5
    .hword 0x29DD
    .hword 0x29D5
    .hword 0x29CD
    .hword 0x29C5
    .hword 0x21FD
    .hword 0x21F5
    .hword 0x21ED
    .hword 0x21E5
    .hword 0x21DD
    .hword 0x21D5
    .hword 0x21CD
    .hword 0x21C5
    .hword 0x29F9
    .hword 0x29F1
    .hword 0x29E9
    .hword 0x29E1
    .hword 0x29D9
    .hword 0x29D1
    .hword 0x29C9
    .hword 0x29C1
    .hword 0x21F9
    .hword 0x21F1
    .hword 0x21E9
    .hword 0x21E1
    .hword 0x21D9
    .hword 0x21D1
    .hword 0x21C9
    .hword 0x21C1
    .hword 0x297D
    .hword 0x2975
    .hword 0x296D
    .hword 0x2965
    .hword 0x295D
    .hword 0x2955
    .hword 0x294D
    .hword 0x2945
    .hword 0x217D
    .hword 0x2175
    .hword 0x216D
    .hword 0x2165
    .hword 0x215D
    .hword 0x2155
    .hword 0x214D
    .hword 0x2145
    .hword 0x2979
    .hword 0x2971
    .hword 0x2969
    .hword 0x2961
    .hword 0x2959
    .hword 0x2951
    .hword 0x2949
    .hword 0x2941
    .hword 0x2179
    .hword 0x2171
    .hword 0x2169
    .hword 0x2161
    .hword 0x2159
    .hword 0x2151
    .hword 0x2149
    .hword 0x2141
    .hword 0x29BD
    .hword 0x29B5
    .hword 0x29AD
    .hword 0x29A5
    .hword 0x299D
    .hword 0x2995
    .hword 0x298D
    .hword 0x2985
    .hword 0x21BD
    .hword 0x21B5
    .hword 0x21AD
    .hword 0x21A5
    .hword 0x219D
    .hword 0x2195
    .hword 0x218D
    .hword 0x2185
    .hword 0x29B9
    .hword 0x29B1
    .hword 0x29A9
    .hword 0x29A1
    .hword 0x2999
    .hword 0x2991
    .hword 0x2989
    .hword 0x2981
    .hword 0x21B9
    .hword 0x21B1
    .hword 0x21A9
    .hword 0x21A1
    .hword 0x2199
    .hword 0x2191
    .hword 0x2189
    .hword 0x2181
    .hword 0x293D
    .hword 0x2935
    .hword 0x292D
    .hword 0x2925
    .hword 0x291D
    .hword 0x2915
    .hword 0x290D
    .hword 0x2905
    .hword 0x213D
    .hword 0x2135
    .hword 0x212D
    .hword 0x2125
    .hword 0x211D
    .hword 0x2115
    .hword 0x210D
    .hword 0x2105
    .hword 0x2939
    .hword 0x2931
    .hword 0x2929
    .hword 0x2921
    .hword 0x2919
    .hword 0x2911
    .hword 0x2909
    .hword 0x2901
    .hword 0x2139
    .hword 0x2131
    .hword 0x2129
    .hword 0x2121
    .hword 0x2119
    .hword 0x2111
    .hword 0x2109
    .hword 0x2101
    .hword 0x2EFD
    .hword 0x2EF5
    .hword 0x2EED
    .hword 0x2EE5
    .hword 0x2EDD
    .hword 0x2ED5
    .hword 0x2ECD
    .hword 0x2EC5
    .hword 0x26FD
    .hword 0x26F5
    .hword 0x26ED
    .hword 0x26E5
    .hword 0x26DD
    .hword 0x26D5
    .hword 0x26CD
    .hword 0x26C5
    .hword 0x2EF9
    .hword 0x2EF1
    .hword 0x2EE9
    .hword 0x2EE1
    .hword 0x2ED9
    .hword 0x2ED1
    .hword 0x2EC9
    .hword 0x2EC1
    .hword 0x26F9
    .hword 0x26F1
    .hword 0x26E9
    .hword 0x26E1
    .hword 0x26D9
    .hword 0x26D1
    .hword 0x26C9
    .hword 0x26C1
    .hword 0x2E7D
    .hword 0x2E75
    .hword 0x2E6D
    .hword 0x2E65
    .hword 0x2E5D
    .hword 0x2E55
    .hword 0x2E4D
    .hword 0x2E45
    .hword 0x267D
    .hword 0x2675
    .hword 0x266D
    .hword 0x2665
    .hword 0x265D
    .hword 0x2655
    .hword 0x264D
    .hword 0x2645
    .hword 0x2E79
    .hword 0x2E71
    .hword 0x2E69
    .hword 0x2E61
    .hword 0x2E59
    .hword 0x2E51
    .hword 0x2E49
    .hword 0x2E41
    .hword 0x2679
    .hword 0x2671
    .hword 0x2669
    .hword 0x2661
    .hword 0x2659
    .hword 0x2651
    .hword 0x2649
    .hword 0x2641
    .hword 0x2EBD
    .hword 0x2EB5
    .hword 0x2EAD
    .hword 0x2EA5
    .hword 0x2E9D
    .hword 0x2E95
    .hword 0x2E8D
    .hword 0x2E85
    .hword 0x26BD
    .hword 0x26B5
    .hword 0x26AD
    .hword 0x26A5
    .hword 0x269D
    .hword 0x2695
    .hword 0x268D
    .hword 0x2685
    .hword 0x2EB9
    .hword 0x2EB1
    .hword 0x2EA9
    .hword 0x2EA1
    .hword 0x2E99
    .hword 0x2E91
    .hword 0x2E89
    .hword 0x2E81
    .hword 0x26B9
    .hword 0x26B1
    .hword 0x26A9
    .hword 0x26A1
    .hword 0x2699
    .hword 0x2691
    .hword 0x2689
    .hword 0x2681
    .hword 0x2E3D
    .hword 0x2E35
    .hword 0x2E2D
    .hword 0x2E25
    .hword 0x2E1D
    .hword 0x2E15
    .hword 0x2E0D
    .hword 0x2E05
    .hword 0x263D
    .hword 0x2635
    .hword 0x262D
    .hword 0x2625
    .hword 0x261D
    .hword 0x2615
    .hword 0x260D
    .hword 0x2605
    .hword 0x2E39
    .hword 0x2E31
    .hword 0x2E29
    .hword 0x2E21
    .hword 0x2E19
    .hword 0x2E11
    .hword 0x2E09
    .hword 0x2E01
    .hword 0x2639
    .hword 0x2631
    .hword 0x2629
    .hword 0x2621
    .hword 0x2619
    .hword 0x2611
    .hword 0x2609
    .hword 0x2601
    .hword 0x2CFD
    .hword 0x2CF5
    .hword 0x2CED
    .hword 0x2CE5
    .hword 0x2CDD
    .hword 0x2CD5
    .hword 0x2CCD
    .hword 0x2CC5
    .hword 0x24FD
    .hword 0x24F5
    .hword 0x24ED
    .hword 0x24E5
    .hword 0x24DD
    .hword 0x24D5
    .hword 0x24CD
    .hword 0x24C5
    .hword 0x2CF9
    .hword 0x2CF1
    .hword 0x2CE9
    .hword 0x2CE1
    .hword 0x2CD9
    .hword 0x2CD1
    .hword 0x2CC9
    .hword 0x2CC1
    .hword 0x24F9
    .hword 0x24F1
    .hword 0x24E9
    .hword 0x24E1
    .hword 0x24D9
    .hword 0x24D1
    .hword 0x24C9
    .hword 0x24C1
    .hword 0x2C7D
    .hword 0x2C75
    .hword 0x2C6D
    .hword 0x2C65
    .hword 0x2C5D
    .hword 0x2C55
    .hword 0x2C4D
    .hword 0x2C45
    .hword 0x247D
    .hword 0x2475
    .hword 0x246D
    .hword 0x2465
    .hword 0x245D
    .hword 0x2455
    .hword 0x244D
    .hword 0x2445
    .hword 0x2C79
    .hword 0x2C71
    .hword 0x2C69
    .hword 0x2C61
    .hword 0x2C59
    .hword 0x2C51
    .hword 0x2C49
    .hword 0x2C41
    .hword 0x2479
    .hword 0x2471
    .hword 0x2469
    .hword 0x2461
    .hword 0x2459
    .hword 0x2451
    .hword 0x2449
    .hword 0x2441
    .hword 0x2CBD
    .hword 0x2CB5
    .hword 0x2CAD
    .hword 0x2CA5
    .hword 0x2C9D
    .hword 0x2C95
    .hword 0x2C8D
    .hword 0x2C85
    .hword 0x24BD
    .hword 0x24B5
    .hword 0x24AD
    .hword 0x24A5
    .hword 0x249D
    .hword 0x2495
    .hword 0x248D
    .hword 0x2485
    .hword 0x2CB9
    .hword 0x2CB1
    .hword 0x2CA9
    .hword 0x2CA1
    .hword 0x2C99
    .hword 0x2C91
    .hword 0x2C89
    .hword 0x2C81
    .hword 0x24B9
    .hword 0x24B1
    .hword 0x24A9
    .hword 0x24A1
    .hword 0x2499
    .hword 0x2491
    .hword 0x2489
    .hword 0x2481
    .hword 0x2C3D
    .hword 0x2C35
    .hword 0x2C2D
    .hword 0x2C25
    .hword 0x2C1D
    .hword 0x2C15
    .hword 0x2C0D
    .hword 0x2C05
    .hword 0x243D
    .hword 0x2435
    .hword 0x242D
    .hword 0x2425
    .hword 0x241D
    .hword 0x2415
    .hword 0x240D
    .hword 0x2405
    .hword 0x2C39
    .hword 0x2C31
    .hword 0x2C29
    .hword 0x2C21
    .hword 0x2C19
    .hword 0x2C11
    .hword 0x2C09
    .hword 0x2C01
    .hword 0x2439
    .hword 0x2431
    .hword 0x2429
    .hword 0x2421
    .hword 0x2419
    .hword 0x2411
    .hword 0x2409
    .hword 0x2401
    .hword 0x2AFD
    .hword 0x2AF5
    .hword 0x2AED
    .hword 0x2AE5
    .hword 0x2ADD
    .hword 0x2AD5
    .hword 0x2ACD
    .hword 0x2AC5
    .hword 0x22FD
    .hword 0x22F5
    .hword 0x22ED
    .hword 0x22E5
    .hword 0x22DD
    .hword 0x22D5
    .hword 0x22CD
    .hword 0x22C5
    .hword 0x2AF9
    .hword 0x2AF1
    .hword 0x2AE9
    .hword 0x2AE1
    .hword 0x2AD9
    .hword 0x2AD1
    .hword 0x2AC9
    .hword 0x2AC1
    .hword 0x22F9
    .hword 0x22F1
    .hword 0x22E9
    .hword 0x22E1
    .hword 0x22D9
    .hword 0x22D1
    .hword 0x22C9
    .hword 0x22C1
    .hword 0x2A7D
    .hword 0x2A75
    .hword 0x2A6D
    .hword 0x2A65
    .hword 0x2A5D
    .hword 0x2A55
    .hword 0x2A4D
    .hword 0x2A45
    .hword 0x227D
    .hword 0x2275
    .hword 0x226D
    .hword 0x2265
    .hword 0x225D
    .hword 0x2255
    .hword 0x224D
    .hword 0x2245
    .hword 0x2A79
    .hword 0x2A71
    .hword 0x2A69
    .hword 0x2A61
    .hword 0x2A59
    .hword 0x2A51
    .hword 0x2A49
    .hword 0x2A41
    .hword 0x2279
    .hword 0x2271
    .hword 0x2269
    .hword 0x2261
    .hword 0x2259
    .hword 0x2251
    .hword 0x2249
    .hword 0x2241
    .hword 0x2ABD
    .hword 0x2AB5
    .hword 0x2AAD
    .hword 0x2AA5
    .hword 0x2A9D
    .hword 0x2A95
    .hword 0x2A8D
    .hword 0x2A85
    .hword 0x22BD
    .hword 0x22B5
    .hword 0x22AD
    .hword 0x22A5
    .hword 0x229D
    .hword 0x2295
    .hword 0x228D
    .hword 0x2285
    .hword 0x2AB9
    .hword 0x2AB1
    .hword 0x2AA9
    .hword 0x2AA1
    .hword 0x2A99
    .hword 0x2A91
    .hword 0x2A89
    .hword 0x2A81
    .hword 0x22B9
    .hword 0x22B1
    .hword 0x22A9
    .hword 0x22A1
    .hword 0x2299
    .hword 0x2291
    .hword 0x2289
    .hword 0x2281
    .hword 0x2A3D
    .hword 0x2A35
    .hword 0x2A2D
    .hword 0x2A25
    .hword 0x2A1D
    .hword 0x2A15
    .hword 0x2A0D
    .hword 0x2A05
    .hword 0x223D
    .hword 0x2235
    .hword 0x222D
    .hword 0x2225
    .hword 0x221D
    .hword 0x2215
    .hword 0x220D
    .hword 0x2205
    .hword 0x2A39
    .hword 0x2A31
    .hword 0x2A29
    .hword 0x2A21
    .hword 0x2A19
    .hword 0x2A11
    .hword 0x2A09
    .hword 0x2A01
    .hword 0x2239
    .hword 0x2231
    .hword 0x2229
    .hword 0x2221
    .hword 0x2219
    .hword 0x2211
    .hword 0x2209
    .hword 0x2201
    .hword 0x28FD
    .hword 0x28F5
    .hword 0x28ED
    .hword 0x28E5
    .hword 0x28DD
    .hword 0x28D5
    .hword 0x28CD
    .hword 0x28C5
    .hword 0x20FD
    .hword 0x20F5
    .hword 0x20ED
    .hword 0x20E5
    .hword 0x20DD
    .hword 0x20D5
    .hword 0x20CD
    .hword 0x20C5
    .hword 0x28F9
    .hword 0x28F1
    .hword 0x28E9
    .hword 0x28E1
    .hword 0x28D9
    .hword 0x28D1
    .hword 0x28C9
    .hword 0x28C1
    .hword 0x20F9
    .hword 0x20F1
    .hword 0x20E9
    .hword 0x20E1
    .hword 0x20D9
    .hword 0x20D1
    .hword 0x20C9
    .hword 0x20C1
    .hword 0x287D
    .hword 0x2875
    .hword 0x286D
    .hword 0x2865
    .hword 0x285D
    .hword 0x2855
    .hword 0x284D
    .hword 0x2845
    .hword 0x207D
    .hword 0x2075
    .hword 0x206D
    .hword 0x2065
    .hword 0x205D
    .hword 0x2055
    .hword 0x204D
    .hword 0x2045
    .hword 0x2879
    .hword 0x2871
    .hword 0x2869
    .hword 0x2861
    .hword 0x2859
    .hword 0x2851
    .hword 0x2849
    .hword 0x2841
    .hword 0x2079
    .hword 0x2071
    .hword 0x2069
    .hword 0x2061
    .hword 0x2059
    .hword 0x2051
    .hword 0x2049
    .hword 0x2041
    .hword 0x28BD
    .hword 0x28B5
    .hword 0x28AD
    .hword 0x28A5
    .hword 0x289D
    .hword 0x2895
    .hword 0x288D
    .hword 0x2885
    .hword 0x20BD
    .hword 0x20B5
    .hword 0x20AD
    .hword 0x20A5
    .hword 0x209D
    .hword 0x2095
    .hword 0x208D
    .hword 0x2085
    .hword 0x28B9
    .hword 0x28B1
    .hword 0x28A9
    .hword 0x28A1
    .hword 0x2899
    .hword 0x2891
    .hword 0x2889
    .hword 0x2881
    .hword 0x20B9
    .hword 0x20B1
    .hword 0x20A9
    .hword 0x20A1
    .hword 0x2099
    .hword 0x2091
    .hword 0x2089
    .hword 0x2081
    .hword 0x283D
    .hword 0x2835
    .hword 0x282D
    .hword 0x2825
    .hword 0x281D
    .hword 0x2815
    .hword 0x280D
    .hword 0x2805
    .hword 0x203D
    .hword 0x2035
    .hword 0x202D
    .hword 0x2025
    .hword 0x201D
    .hword 0x2015
    .hword 0x200D
    .hword 0x2005
    .hword 0x2839
    .hword 0x2831
    .hword 0x2829
    .hword 0x2821
    .hword 0x2819
    .hword 0x2811
    .hword 0x2809
    .hword 0x2801
    .hword 0x2039
    .hword 0x2031
    .hword 0x2029
    .hword 0x2021
    .hword 0x2019
    .hword 0x2011
    .hword 0x2009
cjalp_pad:
    c.jr    x21
cjalp_done:
    c.li    x27, 1
    c.slli  x27, 1
    c.slli  x27, 1
    c.slli  x27, 1
    c.addi  x27, 1
    c.slli  x27, 1
    c.addi  x27, 1
    c.slli  x27, 1
    c.addi  x27, 1
    c.slli  x27, 1
    c.addi  x27, 1

    la      x16, cjaln_lad
    la      x21, cjaln_next
    la      x22, cjaln_done
    c.li    x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
    c.slli  x15, 1
cjaln_drv:
    c.jr    x16
cjaln_next:
    c.addi  x16, 2
    c.addi  x15, -1
    c.bnez  x15, cjaln_drv
    c.jr    x22
cjaln_pad:
    c.jr    x21
cjaln_lad:
    .hword 0x3FFD
    .hword 0x3FF5
    .hword 0x3FED
    .hword 0x3FE5
    .hword 0x3FDD
    .hword 0x3FD5
    .hword 0x3FCD
    .hword 0x3FC5
    .hword 0x37FD
    .hword 0x37F5
    .hword 0x37ED
    .hword 0x37E5
    .hword 0x37DD
    .hword 0x37D5
    .hword 0x37CD
    .hword 0x37C5
    .hword 0x3FF9
    .hword 0x3FF1
    .hword 0x3FE9
    .hword 0x3FE1
    .hword 0x3FD9
    .hword 0x3FD1
    .hword 0x3FC9
    .hword 0x3FC1
    .hword 0x37F9
    .hword 0x37F1
    .hword 0x37E9
    .hword 0x37E1
    .hword 0x37D9
    .hword 0x37D1
    .hword 0x37C9
    .hword 0x37C1
    .hword 0x3F7D
    .hword 0x3F75
    .hword 0x3F6D
    .hword 0x3F65
    .hword 0x3F5D
    .hword 0x3F55
    .hword 0x3F4D
    .hword 0x3F45
    .hword 0x377D
    .hword 0x3775
    .hword 0x376D
    .hword 0x3765
    .hword 0x375D
    .hword 0x3755
    .hword 0x374D
    .hword 0x3745
    .hword 0x3F79
    .hword 0x3F71
    .hword 0x3F69
    .hword 0x3F61
    .hword 0x3F59
    .hword 0x3F51
    .hword 0x3F49
    .hword 0x3F41
    .hword 0x3779
    .hword 0x3771
    .hword 0x3769
    .hword 0x3761
    .hword 0x3759
    .hword 0x3751
    .hword 0x3749
    .hword 0x3741
    .hword 0x3FBD
    .hword 0x3FB5
    .hword 0x3FAD
    .hword 0x3FA5
    .hword 0x3F9D
    .hword 0x3F95
    .hword 0x3F8D
    .hword 0x3F85
    .hword 0x37BD
    .hword 0x37B5
    .hword 0x37AD
    .hword 0x37A5
    .hword 0x379D
    .hword 0x3795
    .hword 0x378D
    .hword 0x3785
    .hword 0x3FB9
    .hword 0x3FB1
    .hword 0x3FA9
    .hword 0x3FA1
    .hword 0x3F99
    .hword 0x3F91
    .hword 0x3F89
    .hword 0x3F81
    .hword 0x37B9
    .hword 0x37B1
    .hword 0x37A9
    .hword 0x37A1
    .hword 0x3799
    .hword 0x3791
    .hword 0x3789
    .hword 0x3781
    .hword 0x3F3D
    .hword 0x3F35
    .hword 0x3F2D
    .hword 0x3F25
    .hword 0x3F1D
    .hword 0x3F15
    .hword 0x3F0D
    .hword 0x3F05
    .hword 0x373D
    .hword 0x3735
    .hword 0x372D
    .hword 0x3725
    .hword 0x371D
    .hword 0x3715
    .hword 0x370D
    .hword 0x3705
    .hword 0x3F39
    .hword 0x3F31
    .hword 0x3F29
    .hword 0x3F21
    .hword 0x3F19
    .hword 0x3F11
    .hword 0x3F09
    .hword 0x3F01
    .hword 0x3739
    .hword 0x3731
    .hword 0x3729
    .hword 0x3721
    .hword 0x3719
    .hword 0x3711
    .hword 0x3709
    .hword 0x3701
    .hword 0x3DFD
    .hword 0x3DF5
    .hword 0x3DED
    .hword 0x3DE5
    .hword 0x3DDD
    .hword 0x3DD5
    .hword 0x3DCD
    .hword 0x3DC5
    .hword 0x35FD
    .hword 0x35F5
    .hword 0x35ED
    .hword 0x35E5
    .hword 0x35DD
    .hword 0x35D5
    .hword 0x35CD
    .hword 0x35C5
    .hword 0x3DF9
    .hword 0x3DF1
    .hword 0x3DE9
    .hword 0x3DE1
    .hword 0x3DD9
    .hword 0x3DD1
    .hword 0x3DC9
    .hword 0x3DC1
    .hword 0x35F9
    .hword 0x35F1
    .hword 0x35E9
    .hword 0x35E1
    .hword 0x35D9
    .hword 0x35D1
    .hword 0x35C9
    .hword 0x35C1
    .hword 0x3D7D
    .hword 0x3D75
    .hword 0x3D6D
    .hword 0x3D65
    .hword 0x3D5D
    .hword 0x3D55
    .hword 0x3D4D
    .hword 0x3D45
    .hword 0x357D
    .hword 0x3575
    .hword 0x356D
    .hword 0x3565
    .hword 0x355D
    .hword 0x3555
    .hword 0x354D
    .hword 0x3545
    .hword 0x3D79
    .hword 0x3D71
    .hword 0x3D69
    .hword 0x3D61
    .hword 0x3D59
    .hword 0x3D51
    .hword 0x3D49
    .hword 0x3D41
    .hword 0x3579
    .hword 0x3571
    .hword 0x3569
    .hword 0x3561
    .hword 0x3559
    .hword 0x3551
    .hword 0x3549
    .hword 0x3541
    .hword 0x3DBD
    .hword 0x3DB5
    .hword 0x3DAD
    .hword 0x3DA5
    .hword 0x3D9D
    .hword 0x3D95
    .hword 0x3D8D
    .hword 0x3D85
    .hword 0x35BD
    .hword 0x35B5
    .hword 0x35AD
    .hword 0x35A5
    .hword 0x359D
    .hword 0x3595
    .hword 0x358D
    .hword 0x3585
    .hword 0x3DB9
    .hword 0x3DB1
    .hword 0x3DA9
    .hword 0x3DA1
    .hword 0x3D99
    .hword 0x3D91
    .hword 0x3D89
    .hword 0x3D81
    .hword 0x35B9
    .hword 0x35B1
    .hword 0x35A9
    .hword 0x35A1
    .hword 0x3599
    .hword 0x3591
    .hword 0x3589
    .hword 0x3581
    .hword 0x3D3D
    .hword 0x3D35
    .hword 0x3D2D
    .hword 0x3D25
    .hword 0x3D1D
    .hword 0x3D15
    .hword 0x3D0D
    .hword 0x3D05
    .hword 0x353D
    .hword 0x3535
    .hword 0x352D
    .hword 0x3525
    .hword 0x351D
    .hword 0x3515
    .hword 0x350D
    .hword 0x3505
    .hword 0x3D39
    .hword 0x3D31
    .hword 0x3D29
    .hword 0x3D21
    .hword 0x3D19
    .hword 0x3D11
    .hword 0x3D09
    .hword 0x3D01
    .hword 0x3539
    .hword 0x3531
    .hword 0x3529
    .hword 0x3521
    .hword 0x3519
    .hword 0x3511
    .hword 0x3509
    .hword 0x3501
    .hword 0x3BFD
    .hword 0x3BF5
    .hword 0x3BED
    .hword 0x3BE5
    .hword 0x3BDD
    .hword 0x3BD5
    .hword 0x3BCD
    .hword 0x3BC5
    .hword 0x33FD
    .hword 0x33F5
    .hword 0x33ED
    .hword 0x33E5
    .hword 0x33DD
    .hword 0x33D5
    .hword 0x33CD
    .hword 0x33C5
    .hword 0x3BF9
    .hword 0x3BF1
    .hword 0x3BE9
    .hword 0x3BE1
    .hword 0x3BD9
    .hword 0x3BD1
    .hword 0x3BC9
    .hword 0x3BC1
    .hword 0x33F9
    .hword 0x33F1
    .hword 0x33E9
    .hword 0x33E1
    .hword 0x33D9
    .hword 0x33D1
    .hword 0x33C9
    .hword 0x33C1
    .hword 0x3B7D
    .hword 0x3B75
    .hword 0x3B6D
    .hword 0x3B65
    .hword 0x3B5D
    .hword 0x3B55
    .hword 0x3B4D
    .hword 0x3B45
    .hword 0x337D
    .hword 0x3375
    .hword 0x336D
    .hword 0x3365
    .hword 0x335D
    .hword 0x3355
    .hword 0x334D
    .hword 0x3345
    .hword 0x3B79
    .hword 0x3B71
    .hword 0x3B69
    .hword 0x3B61
    .hword 0x3B59
    .hword 0x3B51
    .hword 0x3B49
    .hword 0x3B41
    .hword 0x3379
    .hword 0x3371
    .hword 0x3369
    .hword 0x3361
    .hword 0x3359
    .hword 0x3351
    .hword 0x3349
    .hword 0x3341
    .hword 0x3BBD
    .hword 0x3BB5
    .hword 0x3BAD
    .hword 0x3BA5
    .hword 0x3B9D
    .hword 0x3B95
    .hword 0x3B8D
    .hword 0x3B85
    .hword 0x33BD
    .hword 0x33B5
    .hword 0x33AD
    .hword 0x33A5
    .hword 0x339D
    .hword 0x3395
    .hword 0x338D
    .hword 0x3385
    .hword 0x3BB9
    .hword 0x3BB1
    .hword 0x3BA9
    .hword 0x3BA1
    .hword 0x3B99
    .hword 0x3B91
    .hword 0x3B89
    .hword 0x3B81
    .hword 0x33B9
    .hword 0x33B1
    .hword 0x33A9
    .hword 0x33A1
    .hword 0x3399
    .hword 0x3391
    .hword 0x3389
    .hword 0x3381
    .hword 0x3B3D
    .hword 0x3B35
    .hword 0x3B2D
    .hword 0x3B25
    .hword 0x3B1D
    .hword 0x3B15
    .hword 0x3B0D
    .hword 0x3B05
    .hword 0x333D
    .hword 0x3335
    .hword 0x332D
    .hword 0x3325
    .hword 0x331D
    .hword 0x3315
    .hword 0x330D
    .hword 0x3305
    .hword 0x3B39
    .hword 0x3B31
    .hword 0x3B29
    .hword 0x3B21
    .hword 0x3B19
    .hword 0x3B11
    .hword 0x3B09
    .hword 0x3B01
    .hword 0x3339
    .hword 0x3331
    .hword 0x3329
    .hword 0x3321
    .hword 0x3319
    .hword 0x3311
    .hword 0x3309
    .hword 0x3301
    .hword 0x39FD
    .hword 0x39F5
    .hword 0x39ED
    .hword 0x39E5
    .hword 0x39DD
    .hword 0x39D5
    .hword 0x39CD
    .hword 0x39C5
    .hword 0x31FD
    .hword 0x31F5
    .hword 0x31ED
    .hword 0x31E5
    .hword 0x31DD
    .hword 0x31D5
    .hword 0x31CD
    .hword 0x31C5
    .hword 0x39F9
    .hword 0x39F1
    .hword 0x39E9
    .hword 0x39E1
    .hword 0x39D9
    .hword 0x39D1
    .hword 0x39C9
    .hword 0x39C1
    .hword 0x31F9
    .hword 0x31F1
    .hword 0x31E9
    .hword 0x31E1
    .hword 0x31D9
    .hword 0x31D1
    .hword 0x31C9
    .hword 0x31C1
    .hword 0x397D
    .hword 0x3975
    .hword 0x396D
    .hword 0x3965
    .hword 0x395D
    .hword 0x3955
    .hword 0x394D
    .hword 0x3945
    .hword 0x317D
    .hword 0x3175
    .hword 0x316D
    .hword 0x3165
    .hword 0x315D
    .hword 0x3155
    .hword 0x314D
    .hword 0x3145
    .hword 0x3979
    .hword 0x3971
    .hword 0x3969
    .hword 0x3961
    .hword 0x3959
    .hword 0x3951
    .hword 0x3949
    .hword 0x3941
    .hword 0x3179
    .hword 0x3171
    .hword 0x3169
    .hword 0x3161
    .hword 0x3159
    .hword 0x3151
    .hword 0x3149
    .hword 0x3141
    .hword 0x39BD
    .hword 0x39B5
    .hword 0x39AD
    .hword 0x39A5
    .hword 0x399D
    .hword 0x3995
    .hword 0x398D
    .hword 0x3985
    .hword 0x31BD
    .hword 0x31B5
    .hword 0x31AD
    .hword 0x31A5
    .hword 0x319D
    .hword 0x3195
    .hword 0x318D
    .hword 0x3185
    .hword 0x39B9
    .hword 0x39B1
    .hword 0x39A9
    .hword 0x39A1
    .hword 0x3999
    .hword 0x3991
    .hword 0x3989
    .hword 0x3981
    .hword 0x31B9
    .hword 0x31B1
    .hword 0x31A9
    .hword 0x31A1
    .hword 0x3199
    .hword 0x3191
    .hword 0x3189
    .hword 0x3181
    .hword 0x393D
    .hword 0x3935
    .hword 0x392D
    .hword 0x3925
    .hword 0x391D
    .hword 0x3915
    .hword 0x390D
    .hword 0x3905
    .hword 0x313D
    .hword 0x3135
    .hword 0x312D
    .hword 0x3125
    .hword 0x311D
    .hword 0x3115
    .hword 0x310D
    .hword 0x3105
    .hword 0x3939
    .hword 0x3931
    .hword 0x3929
    .hword 0x3921
    .hword 0x3919
    .hword 0x3911
    .hword 0x3909
    .hword 0x3901
    .hword 0x3139
    .hword 0x3131
    .hword 0x3129
    .hword 0x3121
    .hword 0x3119
    .hword 0x3111
    .hword 0x3109
    .hword 0x3101
    .hword 0x3EFD
    .hword 0x3EF5
    .hword 0x3EED
    .hword 0x3EE5
    .hword 0x3EDD
    .hword 0x3ED5
    .hword 0x3ECD
    .hword 0x3EC5
    .hword 0x36FD
    .hword 0x36F5
    .hword 0x36ED
    .hword 0x36E5
    .hword 0x36DD
    .hword 0x36D5
    .hword 0x36CD
    .hword 0x36C5
    .hword 0x3EF9
    .hword 0x3EF1
    .hword 0x3EE9
    .hword 0x3EE1
    .hword 0x3ED9
    .hword 0x3ED1
    .hword 0x3EC9
    .hword 0x3EC1
    .hword 0x36F9
    .hword 0x36F1
    .hword 0x36E9
    .hword 0x36E1
    .hword 0x36D9
    .hword 0x36D1
    .hword 0x36C9
    .hword 0x36C1
    .hword 0x3E7D
    .hword 0x3E75
    .hword 0x3E6D
    .hword 0x3E65
    .hword 0x3E5D
    .hword 0x3E55
    .hword 0x3E4D
    .hword 0x3E45
    .hword 0x367D
    .hword 0x3675
    .hword 0x366D
    .hword 0x3665
    .hword 0x365D
    .hword 0x3655
    .hword 0x364D
    .hword 0x3645
    .hword 0x3E79
    .hword 0x3E71
    .hword 0x3E69
    .hword 0x3E61
    .hword 0x3E59
    .hword 0x3E51
    .hword 0x3E49
    .hword 0x3E41
    .hword 0x3679
    .hword 0x3671
    .hword 0x3669
    .hword 0x3661
    .hword 0x3659
    .hword 0x3651
    .hword 0x3649
    .hword 0x3641
    .hword 0x3EBD
    .hword 0x3EB5
    .hword 0x3EAD
    .hword 0x3EA5
    .hword 0x3E9D
    .hword 0x3E95
    .hword 0x3E8D
    .hword 0x3E85
    .hword 0x36BD
    .hword 0x36B5
    .hword 0x36AD
    .hword 0x36A5
    .hword 0x369D
    .hword 0x3695
    .hword 0x368D
    .hword 0x3685
    .hword 0x3EB9
    .hword 0x3EB1
    .hword 0x3EA9
    .hword 0x3EA1
    .hword 0x3E99
    .hword 0x3E91
    .hword 0x3E89
    .hword 0x3E81
    .hword 0x36B9
    .hword 0x36B1
    .hword 0x36A9
    .hword 0x36A1
    .hword 0x3699
    .hword 0x3691
    .hword 0x3689
    .hword 0x3681
    .hword 0x3E3D
    .hword 0x3E35
    .hword 0x3E2D
    .hword 0x3E25
    .hword 0x3E1D
    .hword 0x3E15
    .hword 0x3E0D
    .hword 0x3E05
    .hword 0x363D
    .hword 0x3635
    .hword 0x362D
    .hword 0x3625
    .hword 0x361D
    .hword 0x3615
    .hword 0x360D
    .hword 0x3605
    .hword 0x3E39
    .hword 0x3E31
    .hword 0x3E29
    .hword 0x3E21
    .hword 0x3E19
    .hword 0x3E11
    .hword 0x3E09
    .hword 0x3E01
    .hword 0x3639
    .hword 0x3631
    .hword 0x3629
    .hword 0x3621
    .hword 0x3619
    .hword 0x3611
    .hword 0x3609
    .hword 0x3601
    .hword 0x3CFD
    .hword 0x3CF5
    .hword 0x3CED
    .hword 0x3CE5
    .hword 0x3CDD
    .hword 0x3CD5
    .hword 0x3CCD
    .hword 0x3CC5
    .hword 0x34FD
    .hword 0x34F5
    .hword 0x34ED
    .hword 0x34E5
    .hword 0x34DD
    .hword 0x34D5
    .hword 0x34CD
    .hword 0x34C5
    .hword 0x3CF9
    .hword 0x3CF1
    .hword 0x3CE9
    .hword 0x3CE1
    .hword 0x3CD9
    .hword 0x3CD1
    .hword 0x3CC9
    .hword 0x3CC1
    .hword 0x34F9
    .hword 0x34F1
    .hword 0x34E9
    .hword 0x34E1
    .hword 0x34D9
    .hword 0x34D1
    .hword 0x34C9
    .hword 0x34C1
    .hword 0x3C7D
    .hword 0x3C75
    .hword 0x3C6D
    .hword 0x3C65
    .hword 0x3C5D
    .hword 0x3C55
    .hword 0x3C4D
    .hword 0x3C45
    .hword 0x347D
    .hword 0x3475
    .hword 0x346D
    .hword 0x3465
    .hword 0x345D
    .hword 0x3455
    .hword 0x344D
    .hword 0x3445
    .hword 0x3C79
    .hword 0x3C71
    .hword 0x3C69
    .hword 0x3C61
    .hword 0x3C59
    .hword 0x3C51
    .hword 0x3C49
    .hword 0x3C41
    .hword 0x3479
    .hword 0x3471
    .hword 0x3469
    .hword 0x3461
    .hword 0x3459
    .hword 0x3451
    .hword 0x3449
    .hword 0x3441
    .hword 0x3CBD
    .hword 0x3CB5
    .hword 0x3CAD
    .hword 0x3CA5
    .hword 0x3C9D
    .hword 0x3C95
    .hword 0x3C8D
    .hword 0x3C85
    .hword 0x34BD
    .hword 0x34B5
    .hword 0x34AD
    .hword 0x34A5
    .hword 0x349D
    .hword 0x3495
    .hword 0x348D
    .hword 0x3485
    .hword 0x3CB9
    .hword 0x3CB1
    .hword 0x3CA9
    .hword 0x3CA1
    .hword 0x3C99
    .hword 0x3C91
    .hword 0x3C89
    .hword 0x3C81
    .hword 0x34B9
    .hword 0x34B1
    .hword 0x34A9
    .hword 0x34A1
    .hword 0x3499
    .hword 0x3491
    .hword 0x3489
    .hword 0x3481
    .hword 0x3C3D
    .hword 0x3C35
    .hword 0x3C2D
    .hword 0x3C25
    .hword 0x3C1D
    .hword 0x3C15
    .hword 0x3C0D
    .hword 0x3C05
    .hword 0x343D
    .hword 0x3435
    .hword 0x342D
    .hword 0x3425
    .hword 0x341D
    .hword 0x3415
    .hword 0x340D
    .hword 0x3405
    .hword 0x3C39
    .hword 0x3C31
    .hword 0x3C29
    .hword 0x3C21
    .hword 0x3C19
    .hword 0x3C11
    .hword 0x3C09
    .hword 0x3C01
    .hword 0x3439
    .hword 0x3431
    .hword 0x3429
    .hword 0x3421
    .hword 0x3419
    .hword 0x3411
    .hword 0x3409
    .hword 0x3401
    .hword 0x3AFD
    .hword 0x3AF5
    .hword 0x3AED
    .hword 0x3AE5
    .hword 0x3ADD
    .hword 0x3AD5
    .hword 0x3ACD
    .hword 0x3AC5
    .hword 0x32FD
    .hword 0x32F5
    .hword 0x32ED
    .hword 0x32E5
    .hword 0x32DD
    .hword 0x32D5
    .hword 0x32CD
    .hword 0x32C5
    .hword 0x3AF9
    .hword 0x3AF1
    .hword 0x3AE9
    .hword 0x3AE1
    .hword 0x3AD9
    .hword 0x3AD1
    .hword 0x3AC9
    .hword 0x3AC1
    .hword 0x32F9
    .hword 0x32F1
    .hword 0x32E9
    .hword 0x32E1
    .hword 0x32D9
    .hword 0x32D1
    .hword 0x32C9
    .hword 0x32C1
    .hword 0x3A7D
    .hword 0x3A75
    .hword 0x3A6D
    .hword 0x3A65
    .hword 0x3A5D
    .hword 0x3A55
    .hword 0x3A4D
    .hword 0x3A45
    .hword 0x327D
    .hword 0x3275
    .hword 0x326D
    .hword 0x3265
    .hword 0x325D
    .hword 0x3255
    .hword 0x324D
    .hword 0x3245
    .hword 0x3A79
    .hword 0x3A71
    .hword 0x3A69
    .hword 0x3A61
    .hword 0x3A59
    .hword 0x3A51
    .hword 0x3A49
    .hword 0x3A41
    .hword 0x3279
    .hword 0x3271
    .hword 0x3269
    .hword 0x3261
    .hword 0x3259
    .hword 0x3251
    .hword 0x3249
    .hword 0x3241
    .hword 0x3ABD
    .hword 0x3AB5
    .hword 0x3AAD
    .hword 0x3AA5
    .hword 0x3A9D
    .hword 0x3A95
    .hword 0x3A8D
    .hword 0x3A85
    .hword 0x32BD
    .hword 0x32B5
    .hword 0x32AD
    .hword 0x32A5
    .hword 0x329D
    .hword 0x3295
    .hword 0x328D
    .hword 0x3285
    .hword 0x3AB9
    .hword 0x3AB1
    .hword 0x3AA9
    .hword 0x3AA1
    .hword 0x3A99
    .hword 0x3A91
    .hword 0x3A89
    .hword 0x3A81
    .hword 0x32B9
    .hword 0x32B1
    .hword 0x32A9
    .hword 0x32A1
    .hword 0x3299
    .hword 0x3291
    .hword 0x3289
    .hword 0x3281
    .hword 0x3A3D
    .hword 0x3A35
    .hword 0x3A2D
    .hword 0x3A25
    .hword 0x3A1D
    .hword 0x3A15
    .hword 0x3A0D
    .hword 0x3A05
    .hword 0x323D
    .hword 0x3235
    .hword 0x322D
    .hword 0x3225
    .hword 0x321D
    .hword 0x3215
    .hword 0x320D
    .hword 0x3205
    .hword 0x3A39
    .hword 0x3A31
    .hword 0x3A29
    .hword 0x3A21
    .hword 0x3A19
    .hword 0x3A11
    .hword 0x3A09
    .hword 0x3A01
    .hword 0x3239
    .hword 0x3231
    .hword 0x3229
    .hword 0x3221
    .hword 0x3219
    .hword 0x3211
    .hword 0x3209
    .hword 0x3201
    .hword 0x38FD
    .hword 0x38F5
    .hword 0x38ED
    .hword 0x38E5
    .hword 0x38DD
    .hword 0x38D5
    .hword 0x38CD
    .hword 0x38C5
    .hword 0x30FD
    .hword 0x30F5
    .hword 0x30ED
    .hword 0x30E5
    .hword 0x30DD
    .hword 0x30D5
    .hword 0x30CD
    .hword 0x30C5
    .hword 0x38F9
    .hword 0x38F1
    .hword 0x38E9
    .hword 0x38E1
    .hword 0x38D9
    .hword 0x38D1
    .hword 0x38C9
    .hword 0x38C1
    .hword 0x30F9
    .hword 0x30F1
    .hword 0x30E9
    .hword 0x30E1
    .hword 0x30D9
    .hword 0x30D1
    .hword 0x30C9
    .hword 0x30C1
    .hword 0x387D
    .hword 0x3875
    .hword 0x386D
    .hword 0x3865
    .hword 0x385D
    .hword 0x3855
    .hword 0x384D
    .hword 0x3845
    .hword 0x307D
    .hword 0x3075
    .hword 0x306D
    .hword 0x3065
    .hword 0x305D
    .hword 0x3055
    .hword 0x304D
    .hword 0x3045
    .hword 0x3879
    .hword 0x3871
    .hword 0x3869
    .hword 0x3861
    .hword 0x3859
    .hword 0x3851
    .hword 0x3849
    .hword 0x3841
    .hword 0x3079
    .hword 0x3071
    .hword 0x3069
    .hword 0x3061
    .hword 0x3059
    .hword 0x3051
    .hword 0x3049
    .hword 0x3041
    .hword 0x38BD
    .hword 0x38B5
    .hword 0x38AD
    .hword 0x38A5
    .hword 0x389D
    .hword 0x3895
    .hword 0x388D
    .hword 0x3885
    .hword 0x30BD
    .hword 0x30B5
    .hword 0x30AD
    .hword 0x30A5
    .hword 0x309D
    .hword 0x3095
    .hword 0x308D
    .hword 0x3085
    .hword 0x38B9
    .hword 0x38B1
    .hword 0x38A9
    .hword 0x38A1
    .hword 0x3899
    .hword 0x3891
    .hword 0x3889
    .hword 0x3881
    .hword 0x30B9
    .hword 0x30B1
    .hword 0x30A9
    .hword 0x30A1
    .hword 0x3099
    .hword 0x3091
    .hword 0x3089
    .hword 0x3081
    .hword 0x383D
    .hword 0x3835
    .hword 0x382D
    .hword 0x3825
    .hword 0x381D
    .hword 0x3815
    .hword 0x380D
    .hword 0x3805
    .hword 0x303D
    .hword 0x3035
    .hword 0x302D
    .hword 0x3025
    .hword 0x301D
    .hword 0x3015
    .hword 0x300D
    .hword 0x3005
    .hword 0x3839
    .hword 0x3831
    .hword 0x3829
    .hword 0x3821
    .hword 0x3819
    .hword 0x3811
    .hword 0x3809
    .hword 0x3801
    .hword 0x3039
    .hword 0x3031
    .hword 0x3029
    .hword 0x3021
    .hword 0x3019
    .hword 0x3011
    .hword 0x3009
    .hword 0x3001
cjaln_done:
    c.li    x28, 1
    c.slli  x28, 1
    c.slli  x28, 1
    c.addi  x28, 1
    c.slli  x28, 1
    c.slli  x28, 1
    c.slli  x28, 1
    c.slli  x28, 1

    c.li    x8, 16
    c.li    x17, 0
l81_top:
    c.addi  x17, 3
    c.addi  x8, -1
    c.bnez  x8, l81_top

    c.li    x9, 12
    c.li    x18, 0
l82_top:
    c.addi  x9, -1
    c.beqz  x9, l82_end
    c.addi  x18, 5
    c.j     l82_top
l82_end:
    c.li    x19, 8

    c.li    x10, 0
    c.li    x11, 20
    c.li    x20, 0
l83_top:
    c.addi  x10, 1
    c.addi  x20, 7
    c.mv    x12, x10
    c.sub   x12, x11
    c.bnez  x12, l83_top

    c.li    x23, 0
    c.li    x8, 8
l84_outer:
    c.li    x9, 8
l84_inner:
    c.addi  x23, 1
    c.addi  x9, -1
    c.bnez  x9, l84_inner
    c.addi  x8, -1
    c.bnez  x8, l84_outer

    c.li    x24, 0
    c.li    x8, 4
l85_a:
    c.li    x9, 4
l85_b:
    c.li    x10, 4
l85_c:
    c.addi  x24, 1
    c.addi  x10, -1
    c.bnez  x10, l85_c
    c.addi  x9, -1
    c.bnez  x9, l85_b
    c.addi  x8, -1
    c.bnez  x8, l85_a

    c.li    x25, 0
    c.li    x8, 3
l86_a:
    c.li    x9, 3
l86_b:
    c.li    x10, 3
l86_c:
    c.li    x11, 3
l86_d:
    c.addi  x25, 1
    c.addi  x11, -1
    c.bnez  x11, l86_d
    c.addi  x10, -1
    c.bnez  x10, l86_c
    c.addi  x9, -1
    c.bnez  x9, l86_b
    c.addi  x8, -1
    c.bnez  x8, l86_a

    c.li    x26, 0
    c.li    x8, 12
l87_outer:
    c.mv    x9, x8
l87_inner:
    c.addi  x26, 1
    c.addi  x9, -1
    c.bnez  x9, l87_inner
    c.addi  x8, -1
    c.bnez  x8, l87_outer

    c.li    x27, 0
    c.li    x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.li    x10, 9
l88_top:
    c.addi  x27, 1
    c.mv    x11, x27
    c.sub   x11, x10
    c.beqz  x11, l88_break
    c.addi  x28, 2
    c.addi  x8, -1
    c.bnez  x8, l88_top
l88_break:
    c.li    x29, 9

    c.li    x30, 0
    c.li    x31, 0
    c.li    x8, 30
    c.li    x9, 3
l89_top:
    c.addi  x30, 1
    c.addi  x9, -1
    c.bnez  x9, l89_skip
    c.li    x9, 3
    c.addi  x31, 1
l89_skip:
    c.addi  x8, -1
    c.bnez  x8, l89_top

    c.li    x17, 0
    c.li    x8, 25
    c.li    x10, 14
l810_top0:
    c.addi  x17, 1
    c.mv    x11, x17
    c.sub   x11, x10
    c.beqz  x11, l810_exit_b0
    c.addi  x8, -1
    c.bnez  x8, l810_top0
    c.li    x18, 10
    c.j     l810_done0
l810_exit_b0:
    c.li    x19, 11
l810_done0:
    c.li    x20, 12
    c.li    x26, 0
    c.li    x8, 25
    c.li    x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.slli  x10, 1
    c.slli  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
l810_top1:
    c.addi  x26, 1
    c.mv    x11, x26
    c.sub   x11, x10
    c.beqz  x11, l810_exit_b1
    c.addi  x8, -1
    c.bnez  x8, l810_top1
    c.li    x18, 10
    c.j     l810_done1
l810_exit_b1:
    c.li    x19, 11
l810_done1:
    c.li    x20, 12

    c.li    x23, 0
    c.li    x24, 0
    c.li    x8, 16
l811_top:
    c.addi  x23, 1
    c.jal   l811_fn
    c.addi  x8, -1
    c.bnez  x8, l811_top
    c.j     l811_done
l811_fn:
    c.addi  x24, 2
    c.jr    x1
l811_done:
    c.li    x25, 11

    c.li    x26, 0
    c.li    x27, 0
    c.li    x28, 0
    c.li    x8, 8
l812_top:
    c.jal   l812_f1
    c.addi  x8, -1
    c.bnez  x8, l812_top
    c.j     l812_done
l812_f1:
    c.mv    x13, x1
    c.addi  x26, 1
    c.jal   l812_f2
    c.jr    x13
l812_f2:
    c.mv    x14, x1
    c.addi  x27, 1
    c.jal   l812_f3
    c.jr    x14
l812_f3:
    c.addi  x28, 1
    c.jr    x1
l812_done:
    c.li    x29, 12

    c.li    x11, 1
    c.slli  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.slli  x11, 1
    c.slli  x11, 1
    c.mv    x8, x11
    c.li    x9, 0
    la      x15, l813_ret
    c.jal   l813_fn
l813_fn:
    c.addi  x30, 1
    c.addi  x8, -1
    c.beqz  x8, l813_bot
    c.jal   l813_fn
l813_bot:
    c.addi  x31, 1
    c.addi  x9, 1
    c.mv    x10, x9
    c.sub   x10, x11
    c.beqz  x10, l813_out
    c.jr    x1
l813_out:
    c.jr    x15
l813_ret:
    c.li    x17, 13

    c.li    x12, 14
    c.mv    x8, x12
    c.li    x9, 0
    la      x14, l814_ret
    c.jal   l814_a
l814_a:
    c.addi  x19, 1
    c.addi  x8, -1
    c.beqz  x8, l814_up
    c.jal   l814_b
    c.j     l814_up
l814_b:
    c.addi  x20, 1
    c.addi  x8, -1
    c.beqz  x8, l814_up
    c.jal   l814_a
l814_up:
    c.addi  x9, 1
    c.mv    x10, x9
    c.sub   x10, x12
    c.beqz  x10, l814_out
    c.jr    x1
l814_out:
    c.jr    x14
l814_ret:
    c.li    x23, 15

    c.li    x24, 0
    c.li    x8, 6
l815_top:
    c.j     l815_f1
l815_back:
    c.addi  x8, -1
    c.bnez  x8, l815_top
    c.j     l815_done
l815_f1:
    c.addi  x24, 1
    c.j     l815_f2
l815_f2:
    c.addi  x24, 1
    c.j     l815_f3
l815_f3:
    c.addi  x24, 1
    c.j     l815_f4
l815_f4:
    c.addi  x24, 1
    c.j     l815_back
l815_done:
    c.li    x25, 16

    c.li    x26, 0
    la      x16, l816_tab
    c.li    x8, 0
    c.li    x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
l816_top:
    c.mv    x10, x8
    c.slli  x10, 2
    c.mv    x11, x16
    c.add   x11, x10
    c.jr    x11
l816_back:
    c.addi  x8, 1
    c.andi  x8, 7
    c.addi  x9, -1
    c.bnez  x9, l816_top
    c.j     l816_done
l816_tab:
    c.addi  x26, 1
    c.j     l816_back
    c.addi  x26, 2
    c.j     l816_back
    c.addi  x26, 3
    c.j     l816_back
    c.addi  x26, 4
    c.j     l816_back
    c.addi  x26, 5
    c.j     l816_back
    c.addi  x26, 6
    c.j     l816_back
    c.addi  x26, 7
    c.j     l816_back
    c.addi  x26, 8
    c.j     l816_back
l816_done:
    c.li    x27, 17

    c.li    x28, 0
    la      x16, l817_tab
    c.li    x8, 1
    c.li    x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
l817_top:
    c.mv    x10, x8
    c.slli  x10, 2
    c.mv    x11, x16
    c.add   x11, x10
    c.jr    x11
l817_back:
    c.mv    x12, x8
    c.slli  x12, 2
    c.add   x12, x8
    c.addi  x12, 3
    c.andi  x12, 15
    c.mv    x8, x12
    c.addi  x9, -1
    c.bnez  x9, l817_top
    c.j     l817_done
l817_tab:
    c.addi  x28, 1
    c.j     l817_back
    c.addi  x28, 1
    c.j     l817_back
    c.addi  x28, 1
    c.j     l817_back
    c.addi  x28, 1
    c.j     l817_back
    c.addi  x28, 1
    c.j     l817_back
    c.addi  x28, 1
    c.j     l817_back
    c.addi  x28, 1
    c.j     l817_back
    c.addi  x28, 1
    c.j     l817_back
    c.addi  x28, 1
    c.j     l817_back
    c.addi  x28, 1
    c.j     l817_back
    c.addi  x28, 1
    c.j     l817_back
    c.addi  x28, 1
    c.j     l817_back
    c.addi  x28, 1
    c.j     l817_back
    c.addi  x28, 1
    c.j     l817_back
    c.addi  x28, 1
    c.j     l817_back
    c.addi  x28, 1
    c.j     l817_back
l817_done:
    c.li    x29, 18

    c.li    x30, 0
    c.li    x8, 18
    c.li    x9, 2
l818_249:
    c.addi  x9, -1
    c.bnez  x9, l818_249_s
    c.li    x9, 2
    c.addi  x30, 1
l818_249_s:
    c.addi  x8, -1
    c.bnez  x8, l818_249
    c.li    x31, 0
    c.li    x8, 27
    c.li    x9, 3
l818_250:
    c.addi  x9, -1
    c.bnez  x9, l818_250_s
    c.li    x9, 3
    c.addi  x31, 1
l818_250_s:
    c.addi  x8, -1
    c.bnez  x8, l818_250
    c.li    x17, 0
    c.li    x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.li    x9, 4
l818_251:
    c.addi  x9, -1
    c.bnez  x9, l818_251_s
    c.li    x9, 4
    c.addi  x17, 1
l818_251_s:
    c.addi  x8, -1
    c.bnez  x8, l818_251
    c.li    x18, 0
    c.li    x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.li    x9, 5
l818_252:
    c.addi  x9, -1
    c.bnez  x9, l818_252_s
    c.li    x9, 5
    c.addi  x18, 1
l818_252_s:
    c.addi  x8, -1
    c.bnez  x8, l818_252
    c.li    x19, 0
    c.li    x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.li    x9, 7
l818_253:
    c.addi  x9, -1
    c.bnez  x9, l818_253_s
    c.li    x9, 7
    c.addi  x19, 1
l818_253_s:
    c.addi  x8, -1
    c.bnez  x8, l818_253

    c.li    x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.addi  x8, 1
    c.li    x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.addi  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.slli  x9, 1
    c.li    x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.slli  x10, 1
    c.addi  x10, 1
    c.li    x20, 0
    c.li    x23, 0
l819_top:
    c.mv    x11, x8
    c.andi  x11, 1
    c.srli  x8, 1
    c.beqz  x11, l819_zero
    c.xor   x8, x9
    c.addi  x20, 1
    c.j     l819_join
l819_zero:
    c.addi  x23, 1
l819_join:
    c.addi  x10, -1
    c.bnez  x10, l819_top

    c.li    x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.slli  x11, 1
    c.addi  x11, 1
    c.slli  x11, 1
    c.slli  x11, 1
    c.slli  x11, 1
    c.slli  x11, 1
    c.slli  x11, 1
    c.li    x24, 0
l820_top:
    c.addi  x24, 1
    c.addi  x11, -1
    c.bnez  x11, l820_top

    c.li    x25, 0
    c.li    x26, 0
    c.li    x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.slli  x8, 1
    c.li    x14, 17
l821_top:
    c.mv    x13, x8
    c.sub   x13, x14
    c.srai  x13, 31
    c.bnez  x13, l821_low
    c.addi  x25, 1
    c.j     l821_join
l821_low:
    c.addi  x26, 1
l821_join:
    c.addi  x8, -1
    c.bnez  x8, l821_top

    c.li    x27, 0
    c.li    x28, 0
    c.li    x8, 8
    la      x1, l822_b
l822_a:
    c.addi  x27, 1
    c.jalr  x1
    c.addi  x8, -1
    c.bnez  x8, l822_a
    c.j     l822_done
l822_b:
    c.addi  x28, 1
    c.jalr  x1
    c.j     l822_b
l822_done:
    c.li    x29, 22

    c.li    x8, 1
    c.li    x30, 0
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.beqz  x8, l823_bad
    c.li    x31, 23
    c.j     l823_ok
l823_bad:
    c.mv    x17, x7
l823_ok:

    c.li    x9, 0
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    .hword 0xC089
    c.li    x18, 24

    la      x16, l825_top
    c.li    x8, 24
    c.li    x19, 0
l825_top:
    c.addi  x19, 1
    c.addi  x8, -1
    c.beqz  x8, l825_done
    c.jr    x16
l825_done:
    c.li    x20, 25

    c.li    x23, 0
    c.li    x24, 0
    c.li    x25, 0
    c.li    x8, 6
l826_outer:
    c.li    x9, 5
l826_inner:
    c.addi  x24, 1
    c.jal   l826_fn
    c.addi  x9, -1
    c.bnez  x9, l826_inner
    c.addi  x23, 1
    c.addi  x8, -1
    c.bnez  x8, l826_outer
    c.j     l826_done
l826_fn:
    c.addi  x25, 1
    c.jr    x1
l826_done:
    c.li    x26, 26

    c.li    x8, 1
    c.addi  x8, -1
    c.beqz  x8, h91_254
    c.mv    x27, x7
h91_254:
    c.addi  x29, 1
    c.li    x8, 0
    c.addi  x8, 1
    c.beqz  x8, h91_255
    c.addi  x28, 1
h91_255:
    c.addi  x29, 1
    c.li    x8, 1
    c.addi  x8, -1
    c.nop
    c.beqz  x8, h91_256
    c.mv    x27, x7
h91_256:
    c.addi  x29, 1
    c.li    x8, 0
    c.addi  x8, 1
    c.nop
    c.beqz  x8, h91_257
    c.addi  x28, 1
h91_257:
    c.addi  x29, 1
    c.li    x8, 1
    c.addi  x8, -1
    c.nop
    c.nop
    c.beqz  x8, h91_258
    c.mv    x27, x7
h91_258:
    c.addi  x29, 1
    c.li    x8, 0
    c.addi  x8, 1
    c.nop
    c.nop
    c.beqz  x8, h91_259
    c.addi  x28, 1
h91_259:
    c.addi  x29, 1
    c.li    x8, 1
    c.addi  x8, -1
    c.nop
    c.nop
    c.nop
    c.beqz  x8, h91_260
    c.mv    x27, x7
h91_260:
    c.addi  x29, 1
    c.li    x8, 0
    c.addi  x8, 1
    c.nop
    c.nop
    c.nop
    c.beqz  x8, h91_261
    c.addi  x28, 1
h91_261:
    c.addi  x29, 1

    la      x12, h92_262
    c.jr    x12
    c.mv    x30, x7
h92_262:
    c.addi  x31, 1
    la      x12, h92_263
    c.nop
    c.jr    x12
    c.mv    x30, x7
h92_263:
    c.addi  x31, 1
    la      x12, h92_264
    c.nop
    c.nop
    c.jr    x12
    c.mv    x30, x7
h92_264:
    c.addi  x31, 1
    la      x12, h92_265
    c.nop
    c.nop
    c.nop
    c.jr    x12
    c.mv    x30, x7
h92_265:
    c.addi  x31, 1

    c.jal   h93_266
h93_266:
    c.mv    x17, x1
    c.addi  x18, 1
    c.jal   h93_267
h93_267:
    c.nop
    c.mv    x17, x1
    c.addi  x18, 1
    c.jal   h93_268
h93_268:
    c.nop
    c.nop
    c.mv    x17, x1
    c.addi  x18, 1
    c.jal   h93_269
h93_269:
    c.nop
    c.nop
    c.nop
    c.mv    x17, x1
    c.addi  x18, 1

    c.li    x8, 0
    c.beqz  x8, h94_a
    c.mv    x19, x7
h94_a:
    c.j     h94_b
h94_b:
    c.beqz  x8, h94_c
    c.mv    x20, x7
h94_c:
    c.jal   h94_d
    c.j     h94_e
h94_d:
    c.jr    x1
h94_e:
    c.li    x23, 1
    c.slli  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1

    c.jal   ras_a_0
    c.j     ras_a_0_e
ras_a_0:
    c.addi  x24, 1
    c.jr    x1
ras_a_0_e:
    c.jal   ras_a_1
    c.j     ras_a_1_e
ras_a_1:
    c.addi  x24, 1
    c.jr    x1
ras_a_1_e:
    c.jal   ras_a_2
    c.j     ras_a_2_e
ras_a_2:
    c.addi  x24, 1
    c.jr    x1
ras_a_2_e:
    c.jal   ras_a_3
    c.j     ras_a_3_e
ras_a_3:
    c.addi  x24, 1
    c.jr    x1
ras_a_3_e:
    c.jal   ras_a_4
    c.j     ras_a_4_e
ras_a_4:
    c.addi  x24, 1
    c.jr    x1
ras_a_4_e:
    c.jal   ras_a_5
    c.j     ras_a_5_e
ras_a_5:
    c.addi  x24, 1
    c.jr    x1
ras_a_5_e:

    c.jal   ras_b_0
    c.j     ras_b_0_e
ras_b_0:
    c.mv    x5, x1
    c.addi  x25, 1
    c.jr    x5
ras_b_0_e:
    c.jal   ras_b_1
    c.j     ras_b_1_e
ras_b_1:
    c.mv    x5, x1
    c.addi  x25, 1
    c.jr    x5
ras_b_1_e:
    c.jal   ras_b_2
    c.j     ras_b_2_e
ras_b_2:
    c.mv    x5, x1
    c.addi  x25, 1
    c.jr    x5
ras_b_2_e:
    c.jal   ras_b_3
    c.j     ras_b_3_e
ras_b_3:
    c.mv    x5, x1
    c.addi  x25, 1
    c.jr    x5
ras_b_3_e:
    c.jal   ras_b_4
    c.j     ras_b_4_e
ras_b_4:
    c.mv    x5, x1
    c.addi  x25, 1
    c.jr    x5
ras_b_4_e:
    c.jal   ras_b_5
    c.j     ras_b_5_e
ras_b_5:
    c.mv    x5, x1
    c.addi  x25, 1
    c.jr    x5
ras_b_5_e:

    la      x8, ras_c_0
    c.jalr  x8
    c.j     ras_c_0_e
ras_c_0:
    c.addi  x26, 1
    c.jr    x1
ras_c_0_e:
    la      x8, ras_c_1
    c.jalr  x8
    c.j     ras_c_1_e
ras_c_1:
    c.addi  x26, 1
    c.jr    x1
ras_c_1_e:
    la      x8, ras_c_2
    c.jalr  x8
    c.j     ras_c_2_e
ras_c_2:
    c.addi  x26, 1
    c.jr    x1
ras_c_2_e:
    la      x8, ras_c_3
    c.jalr  x8
    c.j     ras_c_3_e
ras_c_3:
    c.addi  x26, 1
    c.jr    x1
ras_c_3_e:

    la      x9, ras_d_0
    c.jr    x9
    c.mv    x27, x7
ras_d_0:
    c.addi  x28, 1
    la      x9, ras_d_1
    c.jr    x9
    c.mv    x27, x7
ras_d_1:
    c.addi  x28, 1
    la      x9, ras_d_2
    c.jr    x9
    c.mv    x27, x7
ras_d_2:
    c.addi  x28, 1
    la      x9, ras_d_3
    c.jr    x9
    c.mv    x27, x7
ras_d_3:
    c.addi  x28, 1

    la      x5, ras_e_0
    c.jalr  x5
    c.mv    x29, x7
ras_e_0:
    c.addi  x30, 1
    la      x5, ras_e_1
    c.jalr  x5
    c.mv    x29, x7
ras_e_1:
    c.addi  x30, 1
    la      x5, ras_e_2
    c.jalr  x5
    c.mv    x29, x7
ras_e_2:
    c.addi  x30, 1
    la      x5, ras_e_3
    c.jalr  x5
    c.mv    x29, x7
ras_e_3:
    c.addi  x30, 1

    c.jal   ras_f_0
ras_f_0:
    c.jal   ras_f_1
ras_f_1:
    c.jal   ras_f_2
ras_f_2:
    c.jal   ras_f_3
ras_f_3:
    c.jal   ras_f_4
ras_f_4:
    c.jal   ras_f_5
ras_f_5:
    c.jal   ras_f_6
ras_f_6:
    c.jal   ras_f_7
ras_f_7:
    c.jal   ras_f_8
ras_f_8:
    c.jal   ras_f_9
ras_f_9:
    c.jal   ras_f_10
ras_f_10:
    c.jal   ras_f_11
ras_f_11:
    c.jal   ras_f_12
ras_f_12:
    c.jal   ras_f_13
ras_f_13:
    c.jal   ras_f_14
ras_f_14:
    c.jal   ras_f_15
ras_f_15:
    c.li    x31, 1
    c.slli  x31, 1
    c.addi  x31, 1
    c.slli  x31, 1
    c.slli  x31, 1
    c.addi  x31, 1
    c.slli  x31, 1
    c.slli  x31, 1
    c.addi  x31, 1
    c.slli  x31, 1

    c.jal   ras_g_0
    c.j     ras_g_0_e
ras_g_0:
    c.addi  x17, 1
    c.jr    x1
ras_g_0_e:
    c.jal   ras_g_1
    c.j     ras_g_1_e
ras_g_1:
    c.addi  x17, 1
    c.jr    x1
ras_g_1_e:
    c.jal   ras_g_2
    c.j     ras_g_2_e
ras_g_2:
    c.addi  x17, 1
    c.jr    x1
ras_g_2_e:
    c.jal   ras_g_3
    c.j     ras_g_3_e
ras_g_3:
    c.addi  x17, 1
    c.jr    x1
ras_g_3_e:

    c.li    x8, 0
    c.beqz  x8, ph0_a
    c.mv    x18, x7
ph0_a:
    c.li    x9, 1
    c.bnez  x9, ph0_b
    c.mv    x19, x7
ph0_b:
    c.j     ph0_c
    c.mv    x20, x7
ph0_c:
    c.jal   ph0_d
    c.j     ph0_e
ph0_d:
    c.jr    x1
ph0_e:
    c.li    x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.li    x8, 12
ph0_loop:
    c.addi  x24, 1
    c.addi  x8, -1
    c.bnez  x8, ph0_loop

    c.nop
    c.li    x8, 0
    c.beqz  x8, ph1_a
    c.mv    x18, x7
ph1_a:
    c.li    x9, 1
    c.bnez  x9, ph1_b
    c.mv    x19, x7
ph1_b:
    c.j     ph1_c
    c.mv    x20, x7
ph1_c:
    c.jal   ph1_d
    c.j     ph1_e
ph1_d:
    c.jr    x1
ph1_e:
    c.li    x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.slli  x23, 1
    c.addi  x23, 1
    c.li    x8, 12
ph1_loop:
    c.addi  x24, 1
    c.addi  x8, -1
    c.bnez  x8, ph1_loop

    .ifdef RVC_TEST_RESERVED
    .hword 0x8002
    .hword 0x9002
    .endif

_end:
    .option push
    .option norvc
    j       _end
    .option pop
