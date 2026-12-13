/* multi_image.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

#define BLOB_OFFSET     0x00300000u
#define BLOB_ADDR       (0x80000000u + BLOB_OFFSET)

#define P32(a)          (*(volatile uint32_t *)(uintptr_t)(a))

int main(void)
{
    bkf_printf("\n  multi_image : a second image, loaded at an offset of its own\n");

    bkf_check_u32("second image word 0 is at the offset it was given",
                   P32(BLOB_ADDR + 0u ), 0x5EC0DE01u);
    bkf_check_u32("second image word 1", P32(BLOB_ADDR + 4u ), 0x5EC0DE02u);
    bkf_check_u32("second image word 2", P32(BLOB_ADDR + 8u ), 0x5EC0DE03u);
    bkf_check_u32("second image word 3", P32(BLOB_ADDR + 12u), 0x5EC0DE04u);

    bkf_check_u32("the word below the offset is untouched", P32(BLOB_ADDR - 4u), 0u);

    bkf_check_u32("the program's own image survived", (main != 0), 1u);

    return bkf_summary("multi_image");
}
