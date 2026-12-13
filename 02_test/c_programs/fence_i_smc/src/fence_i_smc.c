/* fence_i_smc.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

static uint32_t code_buf[8] __attribute__((aligned(64)));

typedef int (*code_fn_t)(void);

static inline uint32_t enc_addi_a0(int imm)
{
    return ((uint32_t)(imm & 0xFFF) << 20) | (10u << 7) | 0x13u;
}

#define ENC_RET  (0x00008067u)

static inline uint32_t enc_addi_a0_a0(int imm)
{
    return ((uint32_t)(imm & 0xFFF) << 20) | (10u << 15) | (10u << 7) | 0x13u;
}

#define ENC_JAL_SKIP_ONE  (0x0080006Fu)

static inline void fence_i(void)
{
    __asm__ volatile ("fence.i" ::: "memory");
}

static void emit_return_constant(int value)
{
    code_buf[0] = enc_addi_a0(value);
    code_buf[1] = ENC_RET;
}

int main(void)
{
    code_fn_t fn = (code_fn_t)(uintptr_t)code_buf;
    int got;

    bkf_banner("fence_i_smc");

    bkf_printf("  code buffer at 0x%08x, in DMEM and therefore writable\n",
                (uint32_t)(uintptr_t)code_buf);

    emit_return_constant(0x123);
    fence_i();
    got = fn();
    bkf_check_i32("round 1: generated code returns 0x123", got, 0x123);

    emit_return_constant(0x456);
    fence_i();
    got = fn();
    bkf_check_i32("round 2: rewritten code returns 0x456", got, 0x456);

    emit_return_constant(0x7AB);
    fence_i();
    got = fn();
    bkf_check_i32("round 3: rewritten code returns 0x7ab", got, 0x7AB);

    fence_i();
    fence_i();
    got = fn();
    bkf_check_i32("round 4: back-to-back fences leave code intact", got, 0x7AB);

    code_buf[0] = enc_addi_a0(0x001);
    code_buf[1] = ENC_JAL_SKIP_ONE;
    code_buf[2] = enc_addi_a0_a0(0x100);
    code_buf[3] = ENC_RET;
    fence_i();
    got = 0;
    for (int i = 0; i < 32; i++) got += fn();
    bkf_check_i32("round 5: trained jump skips one instruction, 32 calls", got, 32);

    code_buf[1] = enc_addi_a0_a0(0x010);
    fence_i();
    got = fn();
    bkf_check_i32("round 5: stale prediction on a non-branch is corrected", got, 0x111);
    got = fn();
    bkf_check_i32("round 5: and again on the next call", got, 0x111);

    return bkf_summary("fence_i_smc");
}
