/* semihost.c : BK-Forge SoC test support */
#include <stdarg.h>
#include "semihost.h"
#include "bkf_printf.h"

__asm__(
    "    .section .text.semihost, \"ax\", @progbits\n"
    "    .option push\n"
    "    .option norvc\n"
    "    .balign 16\n"
    "    .globl  semihost_call\n"
    "    .type   semihost_call, @function\n"
    "semihost_call:\n"
    "    slli    x0, x0, 0x1f\n"
    "    .globl  semihost_call_ebreak\n"
    "semihost_call_ebreak:\n"
    "    ebreak\n"
    "    srai    x0, x0, 7\n"
    "    ret\n"
    "    .size   semihost_call, . - semihost_call\n"
    "\n"
    "    .balign 4\n"
    "    .globl  semihost_trap_entry\n"
    "    .type   semihost_trap_entry, @function\n"
    "semihost_trap_entry:\n"
    "    addi    sp, sp, -16\n"
    "    sw      t0, 0(sp)\n"
    "    sw      t1, 4(sp)\n"
    "    sw      t2, 8(sp)\n"
    "    csrr    t0, mcause\n"
    "    addi    t0, t0, -3\n"
    "    bnez    t0, 1f\n"
    "    csrr    t0, mepc\n"
    "    andi    t1, t0, 3\n"
    "    bnez    t1, 1f\n"
    "    lw      t1, -4(t0)\n"
    "    li      t2, 0x01F01013\n"
    "    bne     t1, t2, 1f\n"
    "    lw      t1, 0(t0)\n"
    "    li      t2, 0x00100073\n"
    "    bne     t1, t2, 1f\n"
    "    lw      t1, 4(t0)\n"
    "    li      t2, 0x40705013\n"
    "    bne     t1, t2, 1f\n"
    "    addi    t0, t0, 4\n"
    "    csrw    mepc, t0\n"
    "    lw      t0, 0(sp)\n"
    "    lw      t1, 4(sp)\n"
    "    lw      t2, 8(sp)\n"
    "    addi    sp, sp, 16\n"
    "    li      a0, -1\n"
    "    mret\n"
    "1:  lw      t0, 0(sp)\n"
    "    lw      t1, 4(sp)\n"
    "    lw      t2, 8(sp)\n"
    "    addi    sp, sp, 16\n"
    "    j       semihost_trap_other\n"
    "    .size   semihost_trap_entry, . - semihost_trap_entry\n"
    "\n"
    "    .weak   semihost_trap_other\n"
    "    .type   semihost_trap_other, @function\n"
    "semihost_trap_other:\n"
    "    j       semihost_trap_other\n"
    "    .size   semihost_trap_other, . - semihost_trap_other\n"
    "    .option pop\n"
    "    .previous\n"
);

int semihost_writec(char c){
    return semihost_call(SEMIHOST_SYS_WRITEC, &c);
}

int semihost_write0(const char *str){
    return semihost_call(SEMIHOST_SYS_WRITE0, str);
}

int semihost_write(int fd, const char *buf, size_t len){
    uint32_t block[3];

    block[0] = (uint32_t)fd;
    block[1] = (uint32_t)(uintptr_t)buf;
    block[2] = (uint32_t)len;
    return semihost_call(SEMIHOST_SYS_WRITE, block);
}

int semihost_exit(uint32_t code){

    uint32_t reason;

    reason = (code == 0u) ? SEMIHOST_ADP_STOPPED_EXIT : SEMIHOST_ADP_RUNTIME_ERROR;
    return semihost_call(SEMIHOST_SYS_EXIT, (const void *)(uintptr_t)reason);
}

int semihost_exit_extended(uint32_t code){
    uint32_t block[2];

    block[0] = SEMIHOST_ADP_STOPPED_EXIT;
    block[1] = code;
    return semihost_call(SEMIHOST_SYS_EXIT_EXTENDED, block);
}

typedef struct {
    char     buf[64];
    uint32_t len;
    int      lost;
} sh_out_t;

static void sh_flush(sh_out_t *o){
    if (o->len != 0u) {
        if (semihost_write(1, o->buf, o->len) != 0) o->lost = 1;
        o->len = 0u;
    }
}

static void sh_put(void *ctx, char c){
    sh_out_t *o = (sh_out_t *)ctx;

    o->buf[o->len] = c;
    o->len++;
    if (o->len == sizeof(o->buf)) sh_flush(o);
}

int semihost_printf(const char *fmt, ...){
    sh_out_t o;
    va_list  args;
    int      n;

    o.len  = 0u;
    o.lost = 0;
    va_start(args, fmt);
    n = bkf_vcbprintf(sh_put, &o, fmt, args);
    va_end(args);
    sh_flush(&o);
    return (o.lost != 0) ? -1 : n;
}

int semihost_trap_skip(void){
    uint32_t       epc;
    const uint32_t *w;

    __asm__ volatile ("csrr %0, mepc" : "=r"(epc));
    if ((epc & 3u) != 0u) return 0;
    w = (const uint32_t *)(uintptr_t)epc;
    if ((w[-1] != SEMIHOST_WORD_SLLI) || (w[0] != SEMIHOST_WORD_EBREAK) || (w[1] != SEMIHOST_WORD_SRAI)) return 0;
    epc += 4u;
    __asm__ volatile ("csrw mepc, %0" :: "r"(epc));
    return 1;
}
