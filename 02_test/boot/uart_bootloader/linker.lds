/* linker.lds : BK-Forge SoC test support */
OUTPUT_ARCH("riscv")
ENTRY(_start)

MEMORY
{
    ROM (rx) : ORIGIN = 0x7FFF0000, LENGTH = 64K
}

SECTIONS
{
    .startup : ALIGN(4)
    {
        KEEP(*(.startup))
    } > ROM

    .text : ALIGN(4)
    {
        *(.text .text.*)
        *(.rodata .rodata.*)
        *(.srodata .srodata.*)
    } > ROM

    .data : ALIGN(4)
    {
        *(.data .data.*)
        *(.sdata .sdata.*)
    } > ROM

    PROVIDE(__global_pointer$ = ADDR(.data) + 0x800);
    _stack_top = 0x80040000;

    /DISCARD/ :
    {
        *(.bss .bss.* .sbss .sbss.*)
        *(.comment*)
        *(.note*)
        *(.riscv.attributes)
        *(.eh_frame*)
    }
}
