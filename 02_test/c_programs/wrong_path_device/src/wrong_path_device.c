/* wrong_path_device.c : BK-Forge SoC test program */
#include <stdint.h>
#include "bkf_soc.h"
#include "bkf_printf.h"

#define OK_DEV          0x1000FF40u
#define EXPECT_A        344u
#define EXPECT_D        360u
#define EXPECT_B        90u
#define EXPECT_C        50u
#define N_ITER          200
#define N_OUTER         50

volatile uint32_t g_trap_count;
static volatile uint32_t g_array[N_ITER * 16];

void trap_handler(void) __attribute__((interrupt("machine"), aligned(4)));
void trap_handler(void)
{
    uint32_t epc;
    g_trap_count++;
    __asm__ volatile ("csrr %0, mepc" : "=r" (epc));
    __asm__ volatile ("csrw mepc, %0" :: "r" (epc + 4u));
}

static uint32_t xs(uint32_t x)
{
    x ^= x << 13;
    x ^= x >> 17;
    x ^= x << 5;
    return x;
}

void wpd_outer(void);
__asm__ (
    "    .text\n"
    "    .balign 4\n"
    "    .globl wpd_outer\n"
    "wpd_outer:\n"
    "    addi  sp, sp, -16\n"
    "    sw    ra, 12(sp)\n"
    "    li    a1, 0x1000FF40\n"
    "    call  wpd_g\n"
    "    sw    zero, 20(a1)\n"
    "    lw    ra, 12(sp)\n"
    "    addi  sp, sp, 16\n"
    "    ret\n"
    "wpd_g:\n"
    "    mv    t5, ra\n"
    "    call  wpd_f\n"
    "    call  wpd_f\n"
    "    call  wpd_f\n"
    "    call  wpd_f\n"
    "    call  wpd_f\n"
    "    call  wpd_f\n"
    "    call  wpd_f\n"
    "    call  wpd_f\n"
    "    mv    ra, t5\n"
    "    ret\n"
    "wpd_f:\n"
    "    ret\n"
);

int main(void)
{
    uint32_t x = 0x12345678u;
    uint32_t n_a = 0u, n_d = 0u, n_b = 0u, n_c = 0u;
    uint32_t tmp;

    bkf_printf("\n  wrong_path_device : device accesses only a mispredicted path reaches\n");
    __asm__ volatile ("csrw mtvec, %0" :: "r" ((uint32_t)(uintptr_t)&trap_handler));
    g_trap_count = 0u;

    for (int i = 0; i < N_ITER; i++) {
        x = xs(x);
        uint32_t take = ((x & 7u) == 0u);
        __asm__ volatile (
            "div   %[t], %[k], %[one]\n\t"
            "bnez  %[t], 1f\n\t"
            "sw    zero, 0(%[dev])\n\t"
            "lw    %[t], 4(%[dev])\n\t"
            "1:\n\t"
            : [t] "=&r" (tmp)
            : [k] "r" (take), [one] "r" (1u), [dev] "r" (OK_DEV)
            : "memory");
        if (!take) n_a += 2u;
    }

    for (int i = 0; i < N_ITER; i++) {
        x = xs(x);
        g_array[i * 16] = ((x & 7u) == 0u);
        if (!g_array[i * 16]) n_d += 2u;
    }
    for (int i = 0; i < N_ITER; i++) {
        __asm__ volatile (
            "lw    %[t], 0(%[p])\n\t"
            "bnez  %[t], 1f\n\t"
            "sw    zero, 8(%[dev])\n\t"
            "lw    %[t], 12(%[dev])\n\t"
            "1:\n\t"
            : [t] "=&r" (tmp)
            : [p] "r" (&g_array[i * 16]), [dev] "r" (OK_DEV)
            : "memory");
    }

    for (int i = 0; i < N_ITER; i++) {
        x = xs(x);
        uint32_t c = (x >> 3) & 1u;
        __asm__ volatile (
            "la    t3, 3f\n\t"
            "beqz  %[c], 5f\n\t"
            "la    t3, 2f\n\t"
            "5:    jr t3\n\t"
            "2:    sw zero, 16(%[dev])\n\t"
            "      j 4f\n\t"
            "3:    nop\n\t"
            "4:\n\t"
            :
            : [c] "r" (c), [dev] "r" (OK_DEV)
            : "t3", "memory");
        n_b += c;
    }

    for (int i = 0; i < N_OUTER; i++) {
        wpd_outer();
        n_c++;
    }
    (void)tmp;

    bkf_check_u32("A correct-path device accesses", n_a, EXPECT_A);
    bkf_check_u32("D correct-path device accesses", n_d, EXPECT_D);
    bkf_check_u32("B correct-path device accesses", n_b, EXPECT_B);
    bkf_check_u32("C correct-path device accesses", n_c, EXPECT_C);
    bkf_check_u32("no trap taken", g_trap_count, 0u);
    bkf_printf("  correct-path device accesses: %u (the testbench counts the requests)\n",
                (unsigned)(n_a + n_d + n_b + n_c));
    return bkf_summary("wrong_path_device");
}
