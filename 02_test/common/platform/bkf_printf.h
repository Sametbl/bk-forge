/* bkf_printf.h : BK-Forge SoC test support */
#ifndef BKF_PRINTF_H
#define BKF_PRINTF_H

#include <stdarg.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

#ifndef BKF_PRINTF_FLOAT
#  ifdef __riscv_flen
#    define BKF_PRINTF_FLOAT 1
#  else
#    define BKF_PRINTF_FLOAT 0
#  endif
#endif

int bkf_printf(const char *fmt, ...) __attribute__((format(printf, 1, 2)));
int bkf_vprintf(const char *fmt, va_list args);

int bkf_snprintf(char *buf, size_t size, const char *fmt, ...)
    __attribute__((format(printf, 3, 4)));
int bkf_vsnprintf(char *buf, size_t size, const char *fmt, va_list args);

int bkf_vcbprintf(void (*put)(void *ctx, char c), void *ctx, const char *fmt, va_list args);

#ifdef __cplusplus
}
#endif

#endif
