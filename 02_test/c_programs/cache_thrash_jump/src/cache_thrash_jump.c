/* cache_thrash_jump.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define THRASH_WORDS    4096u
#define ROUNDS          8u

static volatile uint32_t g_thrash[THRASH_WORDS];
static uint32_t          g_got[ROUNDS];

#define TARGET(n)                                                       \
    static uint32_t target_##n(void) __attribute__((noinline));         \
    static uint32_t target_##n(void) { return 0xF00D0000u + (n); }

TARGET(0) TARGET(1) TARGET(2) TARGET(3)
TARGET(4) TARGET(5) TARGET(6) TARGET(7)

typedef uint32_t (*target_fn)(void);

static const target_fn g_table[ROUNDS] = {
    target_0, target_1, target_2, target_3,
    target_4, target_5, target_6, target_7
};

static volatile uint32_t g_index;

int main(void)
{
    uint32_t round;
    uint32_t i;

    bkf_printf("\n  cache_thrash_jump : %0d indirect calls, cache flushed before each\n",
                ROUNDS);

    for (round = 0u; round < ROUNDS; round++) {

        for (i = 0u; i < THRASH_WORDS; i++)
            g_thrash[i] = i + round;

        g_index = round;

        g_got[round] = g_table[g_index]();
    }

    for (round = 0u; round < ROUNDS; round++)
        bkf_check_u32("indirect call through a cold table entry",
                       g_got[round], 0xF00D0000u + round);

    {
        uint32_t bad = 0u;
        for (i = 0u; i < THRASH_WORDS; i++)
            if (g_thrash[i] != (i + (ROUNDS - 1u))) bad++;
        bkf_check_u32("every thrash store survived", bad, 0u);
    }

    return bkf_summary("cache_thrash_jump");
}
