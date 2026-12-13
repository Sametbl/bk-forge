/* fs_dirty.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define FS_MASK    (3u << 13)
#define FS_CLEAN   (2u << 13)
#define FS_DIRTY   (3u << 13)

#define QNAN_BITS  0x7FC00000u
#define ONE_BITS   0x3F800000u
#define ONEH_BITS  0x3FC00000u

static float f32(uint32_t bits)
{
    float x;
    __builtin_memcpy(&x, &bits, sizeof x);
    return x;
}

#define RUN_CASE(INSN, RESULT, MSTATUS, FFLAGS, A, B)                    \
    __asm__ volatile (                                                   \
        "csrw   fflags, zero         \n"                                 \
        "csrc   mstatus, %5          \n"                                 \
        "csrs   mstatus, %6          \n"                                 \
        INSN "                       \n"                                 \
        "csrr   %2, fflags           \n"                                 \
        "csrr   %1, mstatus          \n"                                 \
        : "=&r"(RESULT), "=&r"(MSTATUS), "=&r"(FFLAGS)                   \
        : "f"(A), "f"(B), "r"(FS_MASK), "r"(FS_CLEAN)                    \
        : "memory")

int main(void)
{
    float    qnan = f32(QNAN_BITS);
    float    one  = f32(ONE_BITS);
    float    oneh = f32(ONEH_BITS);
    uint32_t result, ms, ff;

    bkf_banner("fs_dirty");
    CSR_SET(mstatus, FS_CLEAN);

    RUN_CASE("flt.s %0, %3, %4", result, ms, ff, qnan, one);
    bkf_check_u32("FLT.S qNaN: fflags is NV",             ff, 0x10u);
    bkf_check_u32("FLT.S qNaN: FS is Dirty",              ms & FS_MASK, FS_DIRTY);

    RUN_CASE("fcvt.w.s %0, %3, rtz", result, ms, ff, oneh, one);
    bkf_check_u32("FCVT.W.S 1.5: result is 1",            result, 1u);
    bkf_check_u32("FCVT.W.S 1.5: fflags is NX",           ff, 0x01u);
    bkf_check_u32("FCVT.W.S 1.5: FS is Dirty",            ms & FS_MASK, FS_DIRTY);

    RUN_CASE("feq.s %0, %3, %4", result, ms, ff, qnan, one);
    bkf_check_u32("FEQ.S qNaN: result is 0",              result, 0u);
    bkf_check_u32("FEQ.S qNaN: no flag",                  ff, 0u);
    bkf_check_u32("FEQ.S qNaN: FS stays Clean",           ms & FS_MASK, FS_CLEAN);

    RUN_CASE("fclass.s %0, %3", result, ms, ff, qnan, one);
    bkf_check_u32("FCLASS.S qNaN: FS stays Clean",        ms & FS_MASK, FS_CLEAN);

    RUN_CASE("fmv.x.w %0, %3", result, ms, ff, one, one);
    bkf_check_u32("FMV.X.W: result is the bits of 1.0",   result, ONE_BITS);
    bkf_check_u32("FMV.X.W: FS stays Clean",              ms & FS_MASK, FS_CLEAN);

    {
        float sum;
        __asm__ volatile (
            "csrc   mstatus, %3          \n"
            "csrs   mstatus, %4          \n"
            "fadd.s %0, %5, %6           \n"
            "csrr   %2, fflags           \n"
            "csrr   %1, mstatus          \n"
            : "=&f"(sum), "=&r"(ms), "=&r"(ff) : "r"(FS_MASK), "r"(FS_CLEAN), "f"(one), "f"(one) : "memory");
        bkf_check_u32("FADD.S: FS is Dirty",              ms & FS_MASK, FS_DIRTY);
    }

    return bkf_summary("fs_dirty");
}
