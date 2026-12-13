/* bkf_printf.c : BK-Forge SoC test support */
#include "bkf_printf.h"
#include "bkf_soc.h"

#include <stdint.h>

#define ZEROPAD   (1 << 0)
#define SIGN      (1 << 1)
#define PLUS      (1 << 2)
#define SPACE     (1 << 3)
#define LEFT      (1 << 4)
#define ALTFORM   (1 << 5)
#define UPPERCASE (1 << 6)

#define is_digit(c) ((c) >= '0' && (c) <= '9')

static const char lower_digits[] = "0123456789abcdef";
static const char upper_digits[] = "0123456789ABCDEF";

typedef struct {
    void (*put)(void *ctx, char c);
    void  *ctx;
    int    count;
} sink_t;

static void emit(sink_t *o, char c){
    o->put(o->ctx, c);
    o->count++;
}

static void emit_pad(sink_t *o, char c, int n){
    while (n-- > 0) emit(o, c);
}

static void emit_buf(sink_t *o, const char *s, int n){
    while (n-- > 0) emit(o, *s++);
}

static void fmt_number(sink_t *o, uint64_t num, int base, int width, int precision,
                       int flags, int negative)
{
    char        tmp[24];
    const char *dig  = (flags & UPPERCASE) ? upper_digits : lower_digits;
    char        sign = 0;
    int         len  = 0;
    int         prefix_len = 0;
    char        prefix[2];
    int         i;

    if (precision >= 0) flags &= ~ZEROPAD;
    if (flags & LEFT)   flags &= ~ZEROPAD;

    if (flags & SIGN) {
        if      (negative)      sign = '-';
        else if (flags & PLUS)  sign = '+';
        else if (flags & SPACE) sign = ' ';
    }

    if (flags & ALTFORM) {
        if (base == 16) {
            prefix[0] = '0';
            prefix[1] = (flags & UPPERCASE) ? 'X' : 'x';
            prefix_len = 2;
        }
        else if (base == 8 && num != 0u) {
            prefix[0]  = '0';
            prefix_len = 1;
        }
    }

    if (num == 0u) {
        if (precision != 0) tmp[len++] = '0';
    }
    else {
        while (num != 0u) {
            tmp[len++] = dig[num % (uint64_t)base];
            num       /= (uint64_t)base;
        }
    }

    {
        int zeros = (precision > len) ? (precision - len) : 0;
        int body  = len + zeros + prefix_len + (sign ? 1 : 0);
        int space = (width > body) ? (width - body) : 0;

        if (!(flags & (LEFT | ZEROPAD))) emit_pad(o, ' ', space);
        if (sign)       emit(o, sign);
        if (prefix_len) emit_buf(o, prefix, prefix_len);
        if (flags & ZEROPAD) emit_pad(o, '0', space);
        emit_pad(o, '0', zeros);
        for (i = len - 1; i >= 0; i--) emit(o, tmp[i]);
        if (flags & LEFT) emit_pad(o, ' ', space);
    }
}

#if BKF_PRINTF_FLOAT

#define CVTBUFSIZE 80

static double bkf_modf(double x, double *ipart){
    double i;

    if (x >= 4503599627370496.0 || x <= -4503599627370496.0) {
        *ipart = x;
        return 0.0;
    }
    i      = (double)(long long)x;
    *ipart = i;
    return x - i;
}

static char *cvt(double arg, int ndigits, int *decpt, int *sign, char *buf, int eflag){
    int    r2;
    double fi, fj;
    char  *p, *p1;

    if (ndigits < 0)               ndigits = 0;
    if (ndigits >= CVTBUFSIZE - 1) ndigits = CVTBUFSIZE - 2;

    r2    = 0;
    *sign = 0;
    p     = &buf[0];

    if (arg < 0) {
        *sign = 1;
        arg   = -arg;
    }

    arg = bkf_modf(arg, &fi);
    p1  = &buf[CVTBUFSIZE];

    if (fi != 0) {
        p1 = &buf[CVTBUFSIZE];
        while (fi != 0) {
            fj    = bkf_modf(fi / 10, &fi);
            *--p1 = (int)((fj + .03) * 10) + '0';
            r2++;
        }
        while (p1 < &buf[CVTBUFSIZE]) *p++ = *p1++;
    }
    else if (arg > 0) {
        while ((fj = arg * 10) < 1) {
            arg = fj;
            r2--;
        }
    }

    p1 = &buf[ndigits];
    if (eflag == 0) p1 += r2;
    *decpt = r2;

    if (p1 < &buf[0]) {
        buf[0] = '\0';
        return buf;
    }

    while (p <= p1 && p < &buf[CVTBUFSIZE]) {
        arg *= 10;
        arg  = bkf_modf(arg, &fj);
        *p++ = (int)fj + '0';
    }

    if (p1 >= &buf[CVTBUFSIZE]) {
        buf[CVTBUFSIZE - 1] = '\0';
        return buf;
    }

    p    = p1;
    *p1 += 5;
    while (*p1 > '9') {
        *p1 = '0';
        if (p1 > buf) {
            ++*--p1;
        }
        else {
            *p1 = '1';
            (*decpt)++;
            if (eflag == 0) {
                if (p > buf) *p = '0';
                p++;
            }
        }
    }
    *p = '\0';
    return buf;
}

static int bkf_strnlen(const char *s, int max){
    int n = 0;
    while (n < max && s[n]) n++;
    return n;
}

static void bufcpy(char *d, const char *s, int count){
    while (count-- > 0) *d++ = *s++;
}

static void parse_float(double value, char *buffer, char fmt, int precision){
    int   decpt, sign, exp, pos;
    char *digits = NULL;
    char  cvtbuf[CVTBUFSIZE];
    int   capexp = 0;
    int   magnitude;

    if (fmt == 'G' || fmt == 'E') {
        capexp = 1;
        fmt   += 'a' - 'A';
    }

    if (fmt == 'g') {
        digits    = cvt(value, precision, &decpt, &sign, cvtbuf, 1);
        magnitude = decpt - 1;
        if (magnitude < -4 || magnitude > precision - 1) {
            fmt        = 'e';
            precision -= 1;
        }
        else {
            fmt        = 'f';
            precision -= decpt;
            if (precision < 0) precision = 0;
        }
    }

    if (fmt == 'e') {
        digits = cvt(value, precision + 1, &decpt, &sign, cvtbuf, 1);

        *buffer++ = *digits;
        if (precision > 0) *buffer++ = '.';
        bufcpy(buffer, digits + 1, precision);
        buffer   += precision;
        *buffer++ = capexp ? 'E' : 'e';

        if (decpt == 0) exp = (value == 0.0) ? 0 : -1;
        else            exp = decpt - 1;

        if (exp < 0) { *buffer++ = '-'; exp = -exp; }
        else         { *buffer++ = '+'; }

        buffer[2] = (exp % 10) + '0';  exp /= 10;
        buffer[1] = (exp % 10) + '0';  exp /= 10;
        buffer[0] = (exp % 10) + '0';
        buffer   += 3;
    }
    else {
        digits = cvt(value, precision, &decpt, &sign, cvtbuf, 0);

        if (*digits) {
            if (decpt <= 0) {
                *buffer++ = '0';
                *buffer++ = '.';
                for (pos = 0; pos < -decpt; pos++) *buffer++ = '0';
                while (*digits) *buffer++ = *digits++;
            }
            else {
                pos = 0;
                while (*digits) {
                    if (pos++ == decpt) *buffer++ = '.';
                    *buffer++ = *digits++;
                }

                while (pos < decpt) { *buffer++ = '0'; pos++; }
            }
        }
        else {
            *buffer++ = '0';
            if (precision > 0) {
                *buffer++ = '.';
                for (pos = 0; pos < precision; pos++) *buffer++ = '0';
            }
        }
    }

    *buffer = '\0';
}

static void force_decimal_point(char *buffer){
    while (*buffer) {
        if (*buffer == '.')                       return;
        if (*buffer == 'e' || *buffer == 'E')     break;
        buffer++;
    }

    if (*buffer) {
        int n = bkf_strnlen(buffer, CVTBUFSIZE);
        while (n > 0) { buffer[n + 1] = buffer[n]; n--; }
        *buffer = '.';
    }
    else {
        *buffer++ = '.';
        *buffer   = '\0';
    }
}

static void cropzeros(char *buffer){
    char *stop;

    while (*buffer && *buffer != '.') buffer++;
    if (*buffer++) {
        while (*buffer && *buffer != 'e' && *buffer != 'E') buffer++;
        stop = buffer--;
        while (*buffer == '0') buffer--;
        if (*buffer == '.') buffer--;
        while (buffer != stop) *++buffer = 0;
    }
}

static void fmt_float(sink_t *o, double num, int width, int precision, char fmt, int flags){
    char     tmp[CVTBUFSIZE + 16];
    char     sign = 0;
    char     pad;
    int      n, body, space;
    uint64_t bits;

    if (flags & LEFT) flags &= ~ZEROPAD;
    pad = (flags & ZEROPAD) ? '0' : ' ';

    bits = bkf_f64_bits(num);
    if (bits >> 63) {
        sign = '-';
        num  = -num;
    }
    else if (flags & PLUS)  sign = '+';
    else if (flags & SPACE) sign = ' ';

    if (((bits >> 52) & 0x7FFu) == 0x7FFu) {
        const char *s;
        int         upper = (fmt == 'E' || fmt == 'G');

        if (bits & 0x000FFFFFFFFFFFFFull) {
            s    = upper ? "NAN" : "nan";
            sign = 0;
        }
        else {
            s = upper ? "INF" : "inf";
        }

        n     = 3;
        body  = n + (sign ? 1 : 0);
        space = (width > body) ? (width - body) : 0;

        if (!(flags & LEFT)) emit_pad(o, ' ', space);
        if (sign) emit(o, sign);
        emit_buf(o, s, n);
        if (flags & LEFT) emit_pad(o, ' ', space);
        return;
    }

    if (precision < 0) precision = 6;

    if ((fmt == 'g' || fmt == 'G') && precision == 0) precision = 1;

    parse_float(num, tmp, fmt, precision);

    if ((flags & ALTFORM) && precision == 0)                force_decimal_point(tmp);
    if ((fmt == 'g' || fmt == 'G') && !(flags & ALTFORM))   cropzeros(tmp);

    n     = bkf_strnlen(tmp, (int)sizeof(tmp));
    body  = n + (sign ? 1 : 0);
    space = (width > body) ? (width - body) : 0;

    if (!(flags & (ZEROPAD | LEFT))) emit_pad(o, ' ', space);
    if (sign) emit(o, sign);
    if (flags & ZEROPAD)             emit_pad(o, pad, space);
    emit_buf(o, tmp, n);
    if (flags & LEFT)                emit_pad(o, ' ', space);
}

#endif

int bkf_vcbprintf(void (*put)(void *ctx, char c), void *ctx, const char *fmt, va_list args){
    sink_t o;

    o.put   = put;
    o.ctx   = ctx;
    o.count = 0;

    for (; *fmt; fmt++) {
        int      flags       = 0;
        int      width       = 0;
        int      precision   = -1;
        int      qualifier   = 0;
        int      base        = 10;
        int      negative    = 0;
        uint64_t num;

        if (*fmt != '%') {
            emit(&o, *fmt);
            continue;
        }

        for (;;) {
            fmt++;
            if      (*fmt == '-') flags |= LEFT;
            else if (*fmt == '+') flags |= PLUS;
            else if (*fmt == ' ') flags |= SPACE;
            else if (*fmt == '#') flags |= ALTFORM;
            else if (*fmt == '0') flags |= ZEROPAD;
            else break;
        }

        if (is_digit(*fmt)) {
            while (is_digit(*fmt)) width = width * 10 + (*fmt++ - '0');
        }
        else if (*fmt == '*') {
            fmt++;
            width = va_arg(args, int);

            if (width < 0) { width = -width; flags |= LEFT; }
        }

        if (*fmt == '.') {
            fmt++;
            if (is_digit(*fmt)) {
                precision = 0;
                while (is_digit(*fmt)) precision = precision * 10 + (*fmt++ - '0');
            }
            else if (*fmt == '*') {
                fmt++;
                precision = va_arg(args, int);
            }
            else {
                precision = 0;
            }
            if (precision < 0) precision = -1;
        }

        if (*fmt == 'h') {
            fmt++;
            if (*fmt == 'h') fmt++;

        }
        else if (*fmt == 'l') {
            fmt++;
            if (*fmt == 'l') { qualifier = 'q'; fmt++; }
            else               qualifier = 'l';
        }
        else if (*fmt == 'z' || *fmt == 't' || *fmt == 'j') {
            qualifier = 'z';
            fmt++;
        }

        switch (*fmt) {
            case 'c': {
                char c = (char)va_arg(args, int);
                int  space = (width > 1) ? (width - 1) : 0;
                if (!(flags & LEFT)) emit_pad(&o, ' ', space);
                emit(&o, c);
                if (flags & LEFT)    emit_pad(&o, ' ', space);
                continue;
            }

            case 's': {
                const char *s = va_arg(args, const char *);
                int         n = 0;
                int         space;

                if (s == NULL) s = "(null)";

                while (s[n] && (precision < 0 || n < precision)) n++;

                space = (width > n) ? (width - n) : 0;
                if (!(flags & LEFT)) emit_pad(&o, ' ', space);
                emit_buf(&o, s, n);
                if (flags & LEFT)    emit_pad(&o, ' ', space);
                continue;
            }

            case 'p': {
                uintptr_t p = (uintptr_t)va_arg(args, void *);
                fmt_number(&o, (uint64_t)p, 16, (width > 0) ? width : 10,
                           8, flags | ALTFORM, 0);
                continue;
            }

            case '%':
                emit(&o, '%');
                continue;

#if BKF_PRINTF_FLOAT
            case 'f': case 'F':
            case 'e': case 'E':
            case 'g': case 'G':
                fmt_float(&o, va_arg(args, double), width, precision, *fmt, flags | SIGN);
                continue;
#endif

            case 'o': base = 8;                        break;
            case 'X': flags |= UPPERCASE;
            case 'x': base = 16;                       break;
            case 'u':                                  break;
            case 'd': case 'i': flags |= SIGN;         break;

            default:
                emit(&o, '%');
                if (*fmt) emit(&o, *fmt);
                else      fmt--;
                continue;
        }

        if (flags & SIGN) {
            int64_t s;
            if      (qualifier == 'q') s = (int64_t)va_arg(args, long long);
            else if (qualifier == 'l') s = (int64_t)va_arg(args, long);
            else if (qualifier == 'z') s = (int64_t)va_arg(args, ptrdiff_t);
            else                       s = (int64_t)va_arg(args, int);

            if (s < 0) {
                negative = 1;

                num = (uint64_t)0 - (uint64_t)s;
            }
            else {
                num = (uint64_t)s;
            }
        }
        else {
            if      (qualifier == 'q') num = (uint64_t)va_arg(args, unsigned long long);
            else if (qualifier == 'l') num = (uint64_t)va_arg(args, unsigned long);
            else if (qualifier == 'z') num = (uint64_t)va_arg(args, size_t);
            else                       num = (uint64_t)va_arg(args, unsigned int);
        }

        fmt_number(&o, num, base, width, precision, flags, negative);
    }

    return o.count;
}

static void put_uart(void *ctx, char c){
    (void)ctx;

    if (c == '\n') uart0_putc('\r');
    uart0_putc(c);
}

typedef struct {
    char  *buf;
    size_t size;
    size_t pos;
} strsink_t;

static void put_str(void *ctx, char c){
    strsink_t *s = (strsink_t *)ctx;

    if (s->size != 0u && s->pos < s->size - 1u) s->buf[s->pos] = c;
    s->pos++;
}

int bkf_vprintf(const char *fmt, va_list args){
    return bkf_vcbprintf(put_uart, NULL, fmt, args);
}

int bkf_printf(const char *fmt, ...){
    va_list args;
    int     n;

    va_start(args, fmt);
    n = bkf_vcbprintf(put_uart, NULL, fmt, args);
    va_end(args);
    return n;
}

int bkf_vsnprintf(char *buf, size_t size, const char *fmt, va_list args){
    strsink_t s;
    int       n;

    s.buf  = buf;
    s.size = size;
    s.pos  = 0u;

    n = bkf_vcbprintf(put_str, &s, fmt, args);

    if (size != 0u) {
        buf[(s.pos < size - 1u) ? s.pos : size - 1u] = '\0';
    }
    return n;
}

int bkf_snprintf(char *buf, size_t size, const char *fmt, ...){
    va_list args;
    int     n;

    va_start(args, fmt);
    n = bkf_vsnprintf(buf, size, fmt, args);
    va_end(args);
    return n;
}
