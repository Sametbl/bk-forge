/* fpu_throughput.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

static const float operands[3] = {1.5, 2.0, 0.5};

#define ADD(reg) "fadd.s " #reg ", f0, f1\n"
#define MUL(reg) "fmul.s " #reg ", f0, f1\n"
#define FMA(reg) "fmadd.s " #reg ", f0, f1, f2\n"
#define BATCH(OP) \
    OP(f16) OP(f17) OP(f18) OP(f19) OP(f20) OP(f21) OP(f22) OP(f23) \
    OP(f24) OP(f25) OP(f26) OP(f27) OP(f28) OP(f29) OP(f30) OP(f31)
#define CLOBBERS \
    "memory", "t0", "f0", "f1", "f2", \
    "f16", "f17", "f18", "f19", "f20", "f21", "f22", "f23", \
    "f24", "f25", "f26", "f27", "f28", "f29", "f30", "f31"
#define STORE(reg, offset) "fsw " #reg ", " #offset "(%[result])\n"
#define SAVE_RESULTS \
    STORE(f16, 0) STORE(f17, 4) STORE(f18, 8) STORE(f19, 12) \
    STORE(f20, 16) STORE(f21, 20) STORE(f22, 24) STORE(f23, 28) \
    STORE(f24, 32) STORE(f25, 36) STORE(f26, 40) STORE(f27, 44) \
    STORE(f28, 48) STORE(f29, 52) STORE(f30, 56) STORE(f31, 60)

#define KERNEL(name, OP) \
static __attribute__((noinline)) uint32_t name(float *result) { \
    uint32_t begin, end; \
    __asm__ volatile ( \
        "flw f0, 0(%[values])\n" \
        "flw f1, 4(%[values])\n" \
        "flw f2, 8(%[values])\n" \
        "li t0, 128\n" \
        "csrr %[begin], mcycle\n" \
        "1:\n" BATCH(OP) \
        "addi t0, t0, -1\n" \
        "bnez t0, 1b\n" \
        "csrr %[end], mcycle\n" \
        SAVE_RESULTS \
        : [begin] "=&r" (begin), [end] "=&r" (end) \
        : [values] "r" (operands), [result] "r" (result) \
        : CLOBBERS); \
    return end - begin; \
}

KERNEL(add_stream, ADD)
KERNEL(mul_stream, MUL)
KERNEL(fma_stream, FMA)

static void measure(const char *name, uint32_t (*kernel)(float *), uint32_t expected) {
    float result[16];
    (void)kernel(result);
    uint32_t cycles = kernel(result);
    uint32_t bad = 0;
    for (unsigned i = 0; i < 16; ++i) bad += bkf_f32_bits(result[i]) != expected;
    bkf_check_u32(name, bad, 0);
    bkf_printf("  %s: 2048 operations, %u cycles\n", name, cycles);
}

int main(void) {
    bkf_banner("fpu_throughput");
    measure("FADD.S independent", add_stream, UINT32_C(0x40600000));
    measure("FMUL.S independent", mul_stream, UINT32_C(0x40400000));
    measure("FMADD.S independent", fma_stream, UINT32_C(0x40600000));
    return bkf_summary("fpu_throughput");
}
