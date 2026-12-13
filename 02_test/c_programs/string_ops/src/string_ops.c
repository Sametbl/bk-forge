/* string_ops.c : BK-Forge SoC test program */
#include "bkf_soc.h"
#include "bkf_printf.h"

void  *memcpy (void *dst, const void *src, size_t n);
void  *memset (void *dst, int c, size_t n);
void  *memmove(void *dst, const void *src, size_t n);
int    memcmp (const void *a, const void *b, size_t n);
size_t strlen (const char *s);
int    strcmp (const char *a, const char *b);

static const char  msg1[] = "The quick brown fox jumps over the lazy dog";
static const char  msg2[] = "The quick brown fox jumps over the lazy dof";
static const char  msg3[] = "";
static const char  check9[] = "123456789";

static const unsigned char high[] = { 0x80u, 0xFFu, 0x7Fu, 0x81u, 0x00u, 0xC3u, 0xA9u, 0x01u };

static char buf [128];
static char buf2[128];
static char big [512];

static uint32_t crc_table[256];

static void crc32_init(void){
    uint32_t i, j, c;
    for (i = 0u; i < 256u; i++) {
        c = i;
        for (j = 0u; j < 8u; j++) {
            c = (c & 1u) ? (0xEDB88320u ^ (c >> 1)) : (c >> 1);
        }
        crc_table[i] = c;
    }
}

static uint32_t crc32(const void *data, size_t n){
    const uint8_t *p = (const uint8_t *)data;
    uint32_t       c = 0xFFFFFFFFu;
    while (n--) c = crc_table[(c ^ *p++) & 0xFFu] ^ (c >> 8);
    return c ^ 0xFFFFFFFFu;
}

static uint32_t fnv1a(const void *data, size_t n){
    const uint8_t *p = (const uint8_t *)data;
    uint32_t       h = 0x811C9DC5u;
    while (n--) h = (h ^ *p++) * 16777619u;
    return h;
}

static uint32_t djb2(const char *s){
    uint32_t h = 5381u;
    while (*s) h = h * 33u + (uint32_t)(unsigned char)*s++;
    return h;
}

static void str_reverse(char *s){
    size_t i = 0u, j = strlen(s);
    if (j == 0u) return;
    j--;
    while (i < j) { char t = s[i]; s[i] = s[j]; s[j] = t; i++; j--; }
}

static int is_palindrome(const char *s){
    size_t i = 0u, j = strlen(s);
    if (j == 0u) return 1;
    j--;
    while (i < j) {
        if (s[i] != s[j]) return 0;
        i++; j--;
    }
    return 1;
}

static void itoa10(int32_t v, char *out){
    char     tmp[12];
    uint32_t u   = (v < 0) ? ((uint32_t)0 - (uint32_t)v) : (uint32_t)v;
    int      n   = 0;
    int      k   = 0;

    do { tmp[n++] = (char)('0' + (u % 10u)); u /= 10u; } while (u != 0u);
    if (v < 0) out[k++] = '-';
    while (n > 0) out[k++] = tmp[--n];
    out[k] = '\0';
}

static int32_t atoi10(const char *s){
    int32_t  sign = 1;
    uint32_t acc  = 0u;

    while (*s == ' ' || *s == '\t') s++;
    if      (*s == '-') { sign = -1; s++; }
    else if (*s == '+') {            s++; }
    while (*s >= '0' && *s <= '9') acc = acc * 10u + (uint32_t)(*s++ - '0');

    return (sign < 0) ? (int32_t)((uint32_t)0 - acc) : (int32_t)acc;
}

int main(void){
    bkf_stamp_t t;
    uint32_t     i;

    bkf_banner("string_ops");

    crc32_init();

    bkf_printf("  Checksums over \"%s\":\n", check9);
    bkf_check_u32("CRC-32                  ", crc32(check9, 9u),  0xCBF43926u);
    bkf_check_u32("FNV-1a 32               ", fnv1a(check9, 9u),  0xBB86B11Cu);
    bkf_check_u32("djb2                    ", djb2 (check9),      0x35CDBB82u);
    bkf_check_u32("CRC-32 of nothing       ", crc32(msg3, 0u),    0x00000000u);

    bkf_printf("\n  Over the pangram:\n");
    bkf_printf("    \"%s\"\n", msg1);
    bkf_printf("    CRC-32 0x%08x   FNV-1a 0x%08x   djb2 0x%08x\n\n",
                crc32(msg1, strlen(msg1)), fnv1a(msg1, strlen(msg1)), djb2(msg1));

    bkf_check_u32("one byte changes the CRC",
                   (uint32_t)(crc32(msg1, strlen(msg1)) != crc32(msg2, strlen(msg2))), 1u);

    bkf_check_u32("strlen(pangram) == 43   ", (uint32_t)strlen(msg1), 43u);
    bkf_check_u32("strlen(\"\") == 0         ", (uint32_t)strlen(msg3), 0u);
    bkf_check_u32("strcmp(a,a) == 0        ", (uint32_t)(strcmp(msg1, msg1) == 0), 1u);

    bkf_check_u32("strcmp(a,b) > 0         ", (uint32_t)(strcmp(msg1, msg2) >  0), 1u);
    bkf_check_u32("strcmp(b,a) < 0         ", (uint32_t)(strcmp(msg2, msg1) <  0), 1u);

    {
        const signed char   *sp = (const signed char   *)high;
        const unsigned char *up = (const unsigned char *)high;

        bkf_check_i32("(signed char)0x80 == -128", (int32_t)sp[0], -128);
        bkf_check_i32("(signed char)0xFF == -1  ", (int32_t)sp[1],   -1);
        bkf_check_i32("(signed char)0x7F == 127 ", (int32_t)sp[2],  127);
        bkf_check_u32("(uchar)0x80 == 128       ", (uint32_t)up[0], 128u);
        bkf_check_u32("(uchar)0xFF == 255       ", (uint32_t)up[1], 255u);
        bkf_check_u32("signed: 0x80 <  0x7F     ", (uint32_t)(sp[0] < sp[2]), 1u);
        bkf_check_u32("unsigned: 0x80 > 0x7F    ", (uint32_t)(up[0] > up[2]), 1u);

        {
            volatile uint16_t h[4] = { 0x8000u, 0xFFFFu, 0x7FFFu, 0x0001u };
            const int16_t *shp = (const int16_t *)h;
            bkf_check_i32("(int16)0x8000 == -32768 ", (int32_t)shp[0], -32768);
            bkf_check_i32("(int16)0xFFFF == -1     ", (int32_t)shp[1],      -1);
            bkf_check_i32("(int16)0x7FFF == 32767  ", (int32_t)shp[2],   32767);
            bkf_check_u32("(uint16)0x8000 == 32768 ", (uint32_t)h[0],   32768u);
        }
    }

    {
        volatile uint32_t word;
        volatile uint8_t *bp = (volatile uint8_t *)&word;
        uint32_t          bad = 0u;

        for (i = 0u; i < 4u; i++) {
            uint32_t expect;
            word  = 0xAABBCCDDu;
            bp[i] = 0x5Au;

            expect = (0xAABBCCDDu & ~(0xFFu << (8u * i))) | (0x5Au << (8u * i));
            if (word != expect) {
                bkf_printf("    %sbyte store at offset %u : 0x%08x, expected 0x%08x%s\n",
                            C_RED, i, word, expect, C_RESET);
                bad++;
            }
        }
        bkf_check_u32("byte stores, 4 offsets  ", bad, 0u);

        bad = 0u;
        for (i = 0u; i < 2u; i++) {
            volatile uint16_t *hp = (volatile uint16_t *)&word;
            uint32_t expect;
            word    = 0xAABBCCDDu;
            hp[i]   = 0x1234u;
            expect  = (0xAABBCCDDu & ~(0xFFFFu << (16u * i))) | (0x1234u << (16u * i));
            if (word != expect) {
                bkf_printf("    %shalf store at offset %u : 0x%08x, expected 0x%08x%s\n",
                            C_RED, i * 2u, word, expect, C_RESET);
                bad++;
            }
        }
        bkf_check_u32("half stores, 2 offsets  ", bad, 0u);
    }

    bkf_tic(&t);
    {
        uint32_t bad = 0u, so, dof, len;

        for (i = 0u; i < sizeof(big); i++) big[i] = (char)(i * 7u + 3u);

        for (so = 0u; so < 4u; so++) {
            for (dof = 0u; dof < 4u; dof++) {
                for (len = 0u; len <= 40u; len++) {
                    uint32_t k;
                    memset(buf, 0x5A, sizeof(buf));
                    memcpy(buf + dof, big + so, len);
                    for (k = 0u; k < len; k++) {
                        if (buf[dof + k] != big[so + k]) { bad++; break; }
                    }

                    for (k = 0u; k < dof; k++)          if (buf[k] != 0x5A) { bad++; break; }
                    if (buf[dof + len] != 0x5A)           bad++;
                }
            }
        }
        bkf_check_u32("memcpy, 16 alignments   ", bad, 0u);
    }
    bkf_toc(&t);
    bkf_report_time("memcpy sweep", &t);

    {
        int32_t  shift;
        uint32_t bad = 0u;

        for (shift = -8; shift <= 8; shift++) {
            uint32_t k;
            for (k = 0u; k < 64u; k++) buf[k] = (char)(k + 1u);
            memmove(buf + 16 + shift, buf + 16, 32u);
            for (k = 0u; k < 32u; k++) {
                if (buf[16 + shift + (int32_t)k] != (char)(16u + k + 1u)) { bad++; break; }
            }
        }
        bkf_check_u32("memmove, shift -8..+8   ", bad, 0u);
    }

    {
        uint32_t bad = 0u, len, off;

        for (off = 0u; off < 4u; off++) {
            for (len = 0u; len <= 20u; len++) {
                uint32_t k;
                memset(buf, 0x11, sizeof(buf));
                memset(buf + off, 0xEE, len);
                for (k = 0u; k < off; k++)            if ((uint8_t)buf[k] != 0x11u) bad++;
                for (k = 0u; k < len; k++)            if ((uint8_t)buf[off+k] != 0xEEu) bad++;
                if ((uint8_t)buf[off + len] != 0x11u) bad++;
            }
        }
        bkf_check_u32("memset, 4 alignments    ", bad, 0u);

        memset(buf,  0xA5, 64u);
        memset(buf2, 0xA5, 64u);
        bkf_check_i32("memcmp equal == 0       ", memcmp(buf, buf2, 64u), 0);
        buf2[63] = (char)0xA6;
        bkf_check_u32("memcmp a<b  <  0        ", (uint32_t)(memcmp(buf, buf2, 64u) < 0), 1u);
        bkf_check_u32("memcmp b>a  >  0        ", (uint32_t)(memcmp(buf2, buf, 64u) > 0), 1u);

        buf [0] = (char)0x7F;
        buf2[0] = (char)0x80;
        bkf_check_u32("memcmp is unsigned      ", (uint32_t)(memcmp(buf, buf2, 1u) < 0), 1u);
    }

    {
        static const char pal1[] = "ablewasiereisawelba";
        static const char pal2[] = "abcdefghijkjihgfedcba";

        memcpy(buf, msg1, strlen(msg1) + 1u);
        str_reverse(buf);
        bkf_printf("\n  Reversed: \"%s\"\n", buf);
        bkf_check_u32("reverse twice == original",
                       (uint32_t)(str_reverse(buf), strcmp(buf, msg1) == 0), 1u);

        bkf_check_u32("palindrome recognised   ", (uint32_t)is_palindrome(pal1), 1u);
        bkf_check_u32("palindrome, odd length  ", (uint32_t)is_palindrome(pal2), 1u);
        bkf_check_u32("non palindrome rejected ", (uint32_t)is_palindrome(msg1), 0u);
        bkf_check_u32("empty is a palindrome   ", (uint32_t)is_palindrome(msg3), 1u);
    }

    {
        static const int32_t vals[] = {
            0, 1, -1, 9, 10, -10, 99, 100, 12345, -12345,
            2147483647, (int32_t)0x80000000, 1000000000, -1000000000
        };
        uint32_t bad = 0u;

        for (i = 0u; i < sizeof(vals) / sizeof(vals[0]); i++) {
            itoa10(vals[i], buf);
            if (atoi10(buf) != vals[i]) {
                bkf_printf("    %sitoa/atoi %d -> \"%s\" -> %d%s\n",
                            C_RED, vals[i], buf, atoi10(buf), C_RESET);
                bad++;
            }
        }
        itoa10((int32_t)0x80000000, buf);
        bkf_printf("  INT_MIN prints as \"%s\"\n", buf);
        bkf_check_u32("itoa/atoi round trip    ", bad, 0u);
        bkf_check_u32("INT_MIN prints correctly", (uint32_t)(strcmp(buf, "-2147483648") == 0),
                       1u);
    }

    {
        uint32_t bad = 0u;
        struct { int n; } r;

        r.n = bkf_snprintf(buf, sizeof(buf), "%d|%5d|%-5d|%05d|%+d", 42, 42, 42, 42, 42);
        if (strcmp(buf, "42|   42|42   |00042|+42") != 0) { bad++;
            bkf_printf("    %sgot \"%s\"%s\n", C_RED, buf, C_RESET); }

        bkf_snprintf(buf, sizeof(buf), "%x|%X|%#x|%08x|%o", 0xDEADu, 0xDEADu, 0xDEADu,
                      0xDEADu, 8u);
        if (strcmp(buf, "dead|DEAD|0xdead|0000dead|10") != 0) { bad++;
            bkf_printf("    %sgot \"%s\"%s\n", C_RED, buf, C_RESET); }

        bkf_snprintf(buf, sizeof(buf), "%llu|%lld", 18446744073709551615ull,
                      -9223372036854775807ll - 1ll);
        if (strcmp(buf, "18446744073709551615|-9223372036854775808") != 0) { bad++;
            bkf_printf("    %sgot \"%s\"%s\n", C_RED, buf, C_RESET); }

        bkf_snprintf(buf, sizeof(buf), "%s|%10s|%-10s|%.3s|%c", "ab", "ab", "ab", "abcdef",
                      'Z');
        if (strcmp(buf, "ab|        ab|ab        |abc|Z") != 0) { bad++;
            bkf_printf("    %sgot \"%s\"%s\n", C_RED, buf, C_RESET); }

        r.n = bkf_snprintf(buf, 8u, "0123456789");
        if (r.n != 10 || strcmp(buf, "0123456") != 0) { bad++;
            bkf_printf("    %ssnprintf truncation: n=%d \"%s\"%s\n", C_RED, r.n, buf,
                        C_RESET); }

        bkf_check_u32("bkf_snprintf conversions", bad, 0u);
    }

    bkf_tic(&t);
    {
        uint32_t c = 0u;
        for (i = 0u; i < 64u; i++) c = crc32(big, sizeof(big));
        bkf_printf("\n  CRC-32 of the 512 byte block : 0x%08x\n", c);
    }
    bkf_toc(&t);
    bkf_report_time("64 x CRC-32 of 512 B", &t);

    return bkf_summary("string_ops");
}
