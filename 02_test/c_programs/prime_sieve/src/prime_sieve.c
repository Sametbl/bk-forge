/* prime_sieve.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define LIMIT      50000u
#define SMALL      2000u

#define SMALL_MR   600u

static uint8_t sieve[LIMIT / 16u + 1u];

#define ODD_IDX(n)   (((n) - 3u) >> 1)
#define IS_COMPOSITE(n)  ((sieve[ODD_IDX(n) >> 3] >> (ODD_IDX(n) & 7u)) & 1u)
#define SET_COMPOSITE(n) (sieve[ODD_IDX(n) >> 3] |= (uint8_t)(1u << (ODD_IDX(n) & 7u)))

static void run_sieve(void){
    uint32_t i, j;

    for (i = 0u; i < sizeof(sieve); i++) sieve[i] = 0u;

    for (i = 3u; i * i <= LIMIT; i += 2u) {
        if (!IS_COMPOSITE(i)) {

            for (j = i * i; j <= LIMIT; j += 2u * i) SET_COMPOSITE(j);
        }
    }
}

static int sieve_says_prime(uint32_t n){
    if (n < 2u)         return 0;
    if (n == 2u)        return 1;
    if ((n & 1u) == 0u) return 0;
    return !IS_COMPOSITE(n);
}

static int trial_division(uint32_t n){
    uint32_t d;
    if (n < 2u)         return 0;
    if (n < 4u)         return 1;
    if ((n & 1u) == 0u) return 0;
    for (d = 3u; d * d <= n; d += 2u) if ((n % d) == 0u) return 0;
    return 1;
}

static uint32_t mulmod(uint32_t a, uint32_t b, uint32_t m){
    return (uint32_t)(((uint64_t)a * (uint64_t)b) % (uint64_t)m);
}

static uint32_t powmod(uint32_t b, uint32_t e, uint32_t m){
    uint32_t r = 1u;
    b %= m;
    while (e != 0u) {
        if (e & 1u) r = mulmod(r, b, m);
        b = mulmod(b, b, m);
        e >>= 1;
    }
    return r;
}

static int miller_rabin(uint32_t n){
    static const uint32_t witness[] = { 2u, 3u, 5u, 7u, 11u, 13u, 17u, 19u,
                                        23u, 29u, 31u, 37u };
    uint32_t d, r, i;

    if (n < 2u)         return 0;
    for (i = 0u; i < sizeof(witness) / sizeof(witness[0]); i++) {
        if (n == witness[i]) return 1;
        if ((n % witness[i]) == 0u) return 0;
    }

    d = n - 1u;
    r = 0u;
    while ((d & 1u) == 0u) { d >>= 1; r++; }

    for (i = 0u; i < sizeof(witness) / sizeof(witness[0]); i++) {
        uint32_t x = powmod(witness[i], d, n);
        uint32_t k;

        if (x == 1u || x == n - 1u) continue;
        for (k = 1u; k < r; k++) {
            x = mulmod(x, x, n);
            if (x == n - 1u) break;
        }
        if (k == r) return 0;
    }
    return 1;
}

int main(void){
    bkf_stamp_t t;
    uint32_t     i, count, sum, last, twins;

    bkf_banner("prime_sieve");
    bkf_printf("  Sieve of Eratosthenes to %u, one bit per odd number (%u bytes).\n\n",
                LIMIT, (unsigned)sizeof(sieve));

    bkf_tic(&t);
    run_sieve();
    bkf_toc(&t);
    bkf_report_time("sieve", &t);

    bkf_printf("\n  The primes below 200:\n   ");
    {
        uint32_t n = 0u;
        for (i = 2u; i < 200u; i++) {
            if (sieve_says_prime(i)) {
                bkf_printf(" %4u", i);
                if ((++n % 12u) == 0u) bkf_printf("\n   ");
            }
        }
        bkf_printf("\n");
        bkf_check_u32("pi(200) == 46           ", n, 46u);
    }

    bkf_tic(&t);
    count = 0u; sum = 0u; last = 0u; twins = 0u;
    for (i = 2u; i <= LIMIT; i++) {
        if (sieve_says_prime(i)) {
            count++;
            sum += i;
            if (i >= 5u && last + 2u == i) twins++;
            last = i;
        }
    }
    bkf_toc(&t);

    bkf_printf("\n");
    bkf_check_u32("pi(50000) == 5133       ", count, 5133u);
    bkf_check_u32("sum of them == 121013308", sum,   121013308u);
    bkf_check_u32("largest one == 49999    ", last,  49999u);
    bkf_check_u32("twin pairs  == 705      ", twins, 705u);
    bkf_report_time("count and sum", &t);

    bkf_tic(&t);
    {
        uint32_t bad = 0u;
        for (i = 0u; i <= SMALL; i++) {
            if (sieve_says_prime(i) != trial_division(i)) {
                if (bad < 4u) {
                    bkf_printf("    %sn = %u : sieve %d, trial division %d%s\n", C_RED, i,
                                sieve_says_prime(i), trial_division(i), C_RESET);
                }
                bad++;
            }
        }
        bkf_check_u32("sieve == trial division ", bad, 0u);
    }
    bkf_toc(&t);
    bkf_report_time("trial division", &t);

    bkf_tic(&t);
    {
        uint32_t bad = 0u;
        for (i = 0u; i <= SMALL_MR; i++) {
            if (sieve_says_prime(i) != miller_rabin(i)) {
                if (bad < 4u) {
                    bkf_printf("    %sn = %u : sieve %d, Miller-Rabin %d%s\n", C_RED, i,
                                sieve_says_prime(i), miller_rabin(i), C_RESET);
                }
                bad++;
            }
        }
        bkf_check_u32("sieve == Miller-Rabin   ", bad, 0u);
    }
    bkf_toc(&t);
    bkf_report_time("Miller-Rabin", &t);

    {
        static const uint32_t big_primes[] = {
            2147483647u,
            4294967291u,
            4294967279u,
            3221225473u,
            2971215073u
        };
        static const uint32_t big_composites[] = {
            4294967295u,
            4294967293u,
            2147483649u,
            3221225472u,
            2971215072u
        };
        uint32_t bad = 0u;

        for (i = 0u; i < sizeof(big_primes) / sizeof(big_primes[0]); i++) {
            if (!miller_rabin(big_primes[i])) {
                bkf_printf("    %s%u called composite%s\n", C_RED, big_primes[i], C_RESET);
                bad++;
            }
        }
        for (i = 0u; i < sizeof(big_composites) / sizeof(big_composites[0]); i++) {
            if (miller_rabin(big_composites[i])) {
                bkf_printf("    %s%u called prime%s\n", C_RED, big_composites[i], C_RESET);
                bad++;
            }
        }
        bkf_check_u32("primality near 2**32    ", bad, 0u);
    }

    {
        static const uint8_t nib[16] = { 0,1,1,2,1,2,2,3,1,2,2,3,2,3,3,4 };
        uint32_t bits = 0u, odd_total, want;

        for (i = 0u; i < sizeof(sieve); i++) {
            bits += nib[sieve[i] & 0xFu] + nib[(sieve[i] >> 4) & 0xFu];
        }

        odd_total = ODD_IDX(LIMIT - 1u) + 1u;

        want = odd_total - (count - 1u);
        bkf_check_u32("composite bits set      ", bits, want);
    }

    return bkf_summary("prime_sieve");
}
