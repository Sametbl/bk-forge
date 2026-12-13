/* linker.lds : BK-Forge SoC test support */
OUTPUT_ARCH("riscv")
ENTRY(_start)

MEMORY
{
    RAM (rwx) : ORIGIN = 0x80002000, LENGTH = 244K
}

SECTIONS
{
    .startup : ALIGN(4)
    {
        KEEP(*(.startup))
    } > RAM

    .text : ALIGN(4)
    {
        *(.text .text.*)
        *(.rodata .rodata.*)
        *(.srodata .srodata.*)
    } > RAM

    .data : ALIGN(4)
    {
        *(.data .data.*)
        *(.sdata .sdata.*)
    } > RAM

    .bss (NOLOAD) : ALIGN(4)
    {
        *(.bss .bss.*)
        *(.sbss .sbss.*)
        *(COMMON)
    } > RAM

    PROVIDE(__global_pointer$ = ADDR(.data) + 0x800);
    _stack_top = 0x80040000;

    /DISCARD/ :
    {
        *(.comment*)
        *(.note*)
        *(.riscv.attributes)
        *(.eh_frame*)
    }
}
