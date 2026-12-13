/* ram_alias.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define BASE_WIN   (0x80100000u)
#define ALIAS_WIN  (0x82100000u)
#define LINES      (96u)
#define STRIDE     (256u)

#define W(a, i)    (*(volatile uint32_t *)(uintptr_t)((a) + (i) * STRIDE))

int main(void)
{
    uint32_t i, stale = 0u, fwd_bad = 0u, shadow_bad = 0u, got;

    bkf_banner("ram_alias");

    for (i = 0u; i < LINES; i++) W(ALIAS_WIN, i) = 0u;
    __asm__ volatile ("fence" ::: "memory");

    for (i = 0u; i < LINES / 2u; i++) {
        W(ALIAS_WIN, i) = 0xA5000000u + i;
        got = W(BASE_WIN, i);
        if (got != 0xA5000000u + i) stale++;
    }
    bkf_check_u32("alias store then base load: no stale read", stale, 0u);

    for (i = LINES / 2u; i < LINES; i++) {
        W(ALIAS_WIN, i) = 0x5A000000u + i;
        got = W(ALIAS_WIN, i);
        if (got != 0x5A000000u + i) fwd_bad++;
    }
    bkf_check_u32("alias store then alias load", fwd_bad, 0u);

    for (i = LINES / 2u; i < LINES; i++) {
        got = W(BASE_WIN, i);
        if (got != 0x5A000000u + i) shadow_bad++;
    }
    bkf_check_u32("base load of what the alias stored", shadow_bad, 0u);

    return bkf_summary("ram_alias");
}
