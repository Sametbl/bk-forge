/* linker.lds : BK-Forge SoC test support */
OUTPUT_ARCH("riscv")
ENTRY(_start)

MEMORY
{
    BOOT (rx) : ORIGIN = 0x80002000, LENGTH = 4k
    EDGE (rx) : ORIGIN = 0x807FFFF0, LENGTH = 16
}

SECTIONS
{
    .text.boot : { KEEP(*(.text.boot)) } > BOOT
    .text.edge : { KEEP(*(.text.edge)) } > EDGE

    /DISCARD/ :
    {
        *(.note*) *(.comment*) *(.riscv.attributes)
        *(.eh_frame*) *(.rel*) *(.rela*) *(.debug*)
    }
}
