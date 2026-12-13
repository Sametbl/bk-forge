/* semihost.h : BK-Forge SoC test support */
#ifndef SEMIHOST_H
#define SEMIHOST_H

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

#define SEMIHOST_SYS_WRITEC         (0x03)
#define SEMIHOST_SYS_WRITE0         (0x04)
#define SEMIHOST_SYS_WRITE          (0x05)
#define SEMIHOST_SYS_EXIT           (0x18)
#define SEMIHOST_SYS_EXIT_EXTENDED  (0x20)

#define SEMIHOST_ADP_STOPPED_EXIT   (0x20026u)
#define SEMIHOST_ADP_RUNTIME_ERROR  (0x20023u)

#define SEMIHOST_WORD_SLLI          (0x01F01013u)
#define SEMIHOST_WORD_EBREAK        (0x00100073u)
#define SEMIHOST_WORD_SRAI          (0x40705013u)

int  semihost_call(int op, const void *param);
extern const char semihost_call_ebreak[];

int  semihost_writec(char c);
int  semihost_write0(const char *str);
int  semihost_write(int fd, const char *buf, size_t len);
int  semihost_printf(const char *fmt, ...) __attribute__((format(printf, 1, 2)));

int  semihost_exit(uint32_t code);
int  semihost_exit_extended(uint32_t code);

int  semihost_trap_skip(void);

void semihost_trap_entry(void);
void semihost_trap_other(void);

#ifdef __cplusplus
}
#endif

#endif
