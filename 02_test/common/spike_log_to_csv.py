#!/usr/bin/env python3
"""
spike_log_to_csv.py  --  turn a Spike commit log into a readable table.

Run Spike like this to get the input:
    spike --isa=rv32i_zicsr -l --log-commits program.elf 2> spike.log

Then:
    python3 spike_log_to_csv.py spike.log trace.txt --xlen 32

WHAT THIS SCRIPT DOES
---------------------
Spike prints TWO lines for every instruction it runs:

    core 0: 0x00002000 (0x00000093) li  ra, 0      <- what the instruction IS
    core 0: 3 0x00002000 (0x00000093) x1  0x0      <- what it CHANGED

The first line is the disassembly. The second is the commit record: it
lists every register or CSR the instruction wrote. We read both, pair
them up, and print one table row per WRITE.

One instruction can write several things at once, so it can produce
several rows. They all share the same Seq number.

CSRs
----
EVERY CSR in the log is kept by default -- fflags, frm, fcsr, the
counters, the PMP registers, anything. A CSR whose name Spike does not
print is named from the built-in address map, and an address that is in
neither is still kept, under the name csr_0xNNN.

Narrow that with --csr-allow / --csr-deny when you want to:

    --csr-allow @machine            only the machine mode CSRs
    --csr-allow mstatus,mepc,0x340  three CSRs, by name and by address
    --csr-deny  @counter,time       everything except the free running
                                    counters, whose value never replays

ABI NAMES
---------
Spike writes the disassembly with ABI names (ra, sp, t0, a0...). This
script rewrites them to x1, x2, x5, x10... so the table matches the
x0-x31 naming used everywhere else. Turn it off with --keep-abi.

XLEN
----
Pass --xlen 32 or --xlen 64. It affects CSR field decoding (where the
vtype vill bit and the mstatus SD bit sit) and is recorded for the next
script in the flow.
"""

import argparse
import csv
import fnmatch
import re

def _build_csr_address_map():
    """Return {address: name} for the whole architectural CSR space."""
    csr = {}

    csr[0x001] = 'fflags'
    csr[0x002] = 'frm'
    csr[0x003] = 'fcsr'

    csr[0x008] = 'vstart'
    csr[0x009] = 'vxsat'
    csr[0x00A] = 'vxrm'
    csr[0x00F] = 'vcsr'
    csr[0xC20] = 'vl'
    csr[0xC21] = 'vtype'
    csr[0xC22] = 'vlenb'

    csr[0xC00] = 'cycle'
    csr[0xC01] = 'time'
    csr[0xC02] = 'instret'
    csr[0xC80] = 'cycleh'
    csr[0xC81] = 'timeh'
    csr[0xC82] = 'instreth'
    for n in range(3, 32):
        csr[0xC00 + n] = 'hpmcounter%d' % n
        csr[0xC80 + n] = 'hpmcounter%dh' % n

    csr[0x100] = 'sstatus'
    csr[0x104] = 'sie'
    csr[0x105] = 'stvec'
    csr[0x106] = 'scounteren'
    csr[0x10A] = 'senvcfg'
    csr[0x140] = 'sscratch'
    csr[0x141] = 'sepc'
    csr[0x142] = 'scause'
    csr[0x143] = 'stval'
    csr[0x144] = 'sip'
    csr[0x180] = 'satp'
    csr[0x5A8] = 'scontext'

    csr[0x200] = 'vsstatus'
    csr[0x204] = 'vsie'
    csr[0x205] = 'vstvec'
    csr[0x240] = 'vsscratch'
    csr[0x241] = 'vsepc'
    csr[0x242] = 'vscause'
    csr[0x243] = 'vstval'
    csr[0x244] = 'vsip'
    csr[0x280] = 'vsatp'
    csr[0x600] = 'hstatus'
    csr[0x602] = 'hedeleg'
    csr[0x603] = 'hideleg'
    csr[0x604] = 'hie'
    csr[0x605] = 'htimedelta'
    csr[0x606] = 'hcounteren'
    csr[0x607] = 'hgeie'
    csr[0x615] = 'htimedeltah'
    csr[0x643] = 'htval'
    csr[0x644] = 'hip'
    csr[0x645] = 'hvip'
    csr[0x64A] = 'htinst'
    csr[0x680] = 'hgatp'
    csr[0x6A8] = 'hcontext'
    csr[0xE12] = 'hgeip'

    csr[0xF11] = 'mvendorid'
    csr[0xF12] = 'marchid'
    csr[0xF13] = 'mimpid'
    csr[0xF14] = 'mhartid'
    csr[0xF15] = 'mconfigptr'

    csr[0x300] = 'mstatus'
    csr[0x301] = 'misa'
    csr[0x302] = 'medeleg'
    csr[0x303] = 'mideleg'
    csr[0x304] = 'mie'
    csr[0x305] = 'mtvec'
    csr[0x306] = 'mcounteren'
    csr[0x30A] = 'menvcfg'
    csr[0x310] = 'mstatush'
    csr[0x312] = 'medelegh'
    csr[0x31A] = 'menvcfgh'

    csr[0x340] = 'mscratch'
    csr[0x341] = 'mepc'
    csr[0x342] = 'mcause'
    csr[0x343] = 'mtval'
    csr[0x344] = 'mip'
    csr[0x34A] = 'mtinst'
    csr[0x34B] = 'mtval2'

    csr[0x320] = 'mcountinhibit'
    csr[0xB00] = 'mcycle'
    csr[0xB02] = 'minstret'
    csr[0xB80] = 'mcycleh'
    csr[0xB82] = 'minstreth'
    for n in range(3, 32):
        csr[0xB00 + n] = 'mhpmcounter%d' % n
        csr[0xB80 + n] = 'mhpmcounter%dh' % n
        csr[0x320 + n] = 'mhpmevent%d' % n

    for n in range(0, 16):
        csr[0x3A0 + n] = 'pmpcfg%d' % n
    for n in range(0, 64):
        csr[0x3B0 + n] = 'pmpaddr%d' % n

    csr[0x7A0] = 'tselect'
    csr[0x7A1] = 'tdata1'
    csr[0x7A2] = 'tdata2'
    csr[0x7A3] = 'tdata3'
    csr[0x7A4] = 'tinfo'
    csr[0x7A5] = 'tcontrol'
    csr[0x7A8] = 'mcontext'
    csr[0x7B0] = 'dcsr'
    csr[0x7B1] = 'dpc'
    csr[0x7B2] = 'dscratch0'
    csr[0x7B3] = 'dscratch1'

    return csr

CSR_ADDR_TO_NAME = _build_csr_address_map()
CSR_NAME_TO_ADDR = dict((name, addr)
                        for addr, name in CSR_ADDR_TO_NAME.items())

def csr_name_for_address(address):
    """The best name we have for a numeric CSR address."""
    name = CSR_ADDR_TO_NAME.get(address)
    if name is not None:
        return name
    return 'csr_0x%03x' % address

def csr_address_for_name(name):
    """Numeric address for a CSR name, or None if we do not know it."""
    name = name.lower()
    address = CSR_NAME_TO_ADDR.get(name)
    if address is not None:
        return address

    match = re.match(r'^csr_0x([0-9a-f]+)$', name)
    if match is not None:
        return int(match.group(1), 16)
    return None

CSR_GROUPS = {
    'all':          lambda a, n: True,
    'none':         lambda a, n: False,
    'float':        lambda a, n: a in (0x001, 0x002, 0x003),
    'vector':       lambda a, n: a in (0x008, 0x009, 0x00A, 0x00F,
                                       0xC20, 0xC21, 0xC22),
    'counter':      lambda a, n: ((0xC00 <= a <= 0xC9F
                                   and a not in (0xC20, 0xC21, 0xC22))
                                  or 0xB00 <= a <= 0xB9F),
    'unprivileged': lambda a, n: a <= 0x0FF or 0xC00 <= a <= 0xCFF,
    'user':         lambda a, n: a <= 0x0FF or 0xC00 <= a <= 0xCFF,
    'supervisor':   lambda a, n: (0x100 <= a <= 0x1FF
                                  or 0x500 <= a <= 0x5FF
                                  or 0xD00 <= a <= 0xDFF),
    'hypervisor':   lambda a, n: (0x200 <= a <= 0x2FF
                                  or 0x600 <= a <= 0x6FF
                                  or 0xE00 <= a <= 0xEFF),
    'machine':      lambda a, n: (0x300 <= a <= 0x3FF
                                  or 0x700 <= a <= 0x79F
                                  or 0xB00 <= a <= 0xBFF
                                  or 0xF00 <= a <= 0xFFF),
    'trap':         lambda a, n: a in (0x300, 0x304, 0x305, 0x310,
                                       0x340, 0x341, 0x342, 0x343, 0x344),
    'pmp':          lambda a, n: 0x3A0 <= a <= 0x3EF,
    'debug':        lambda a, n: 0x7A0 <= a <= 0x7BF,
    'readonly':     lambda a, n: (a >> 10) == 3,
}

def _parse_csr_number(text):
    if text.startswith('0x'):
        return int(text, 16)
    return int(text, 10)

class CsrSelector(object):
    """
    One --csr-allow or --csr-deny expression, compiled into something
    that can answer "does this CSR match?".

    A selector is a comma separated list of TERMS, and a CSR matches the
    selector if it matches any one of them:

        all                  every CSR (also written * or any)
        none                 no CSR at all
        @machine             a named group, see CSR_GROUPS
        mstatus              a CSR by name
        pmpaddr*             a CSR name glob
        0x340                a CSR by address
        832                  the same address, in decimal
        0x300-0x344          an inclusive address range
    """

    def __init__(self, text, empty_matches_everything):
        self.source = text
        self.matches_everything = False
        self.matches_nothing = False
        self.groups = []
        self.name_globs = []
        self.addresses = set()
        self.ranges = []

        terms = [term.strip().lower()
                 for term in text.split(',') if term.strip()]

        if not terms:
            self.matches_everything = empty_matches_everything
            self.matches_nothing = not empty_matches_everything
            return

        for term in terms:
            self._add_term(term)

        if not (self.matches_everything or self.groups or self.name_globs
                or self.addresses or self.ranges):
            self.matches_nothing = True

    def _add_term(self, term):

        if term in ('all', '*', 'any'):
            self.matches_everything = True
            return
        if term == 'none':
            return

        if term.startswith('@'):
            group = term[1:]
            if group not in CSR_GROUPS:
                raise SystemExit(
                    'ERROR: unknown CSR group %r.\n  known groups: %s'
                    % (term, ', '.join('@' + key
                                       for key in sorted(CSR_GROUPS))))
            self.groups.append(CSR_GROUPS[group])
            return

        match = re.match(r'^(0x[0-9a-f]+|\d+)\s*-\s*(0x[0-9a-f]+|\d+)$',
                         term)
        if match is not None:
            low = _parse_csr_number(match.group(1))
            high = _parse_csr_number(match.group(2))
            if low > high:
                low, high = high, low
            self.ranges.append((low, high))
            return

        if re.match(r'^(0x[0-9a-f]+|\d+)$', term):
            self.addresses.add(_parse_csr_number(term))
            return

        self.name_globs.append(term)

    def matches(self, address, name):
        if self.matches_nothing:
            return False
        if self.matches_everything:
            return True

        name = name.lower()

        if address in self.addresses:
            return True
        for low, high in self.ranges:
            if low <= address <= high:
                return True
        for glob in self.name_globs:
            if fnmatch.fnmatchcase(name, glob):
                return True
        for predicate in self.groups:
            if predicate(address, name):
                return True
        return False

class CsrFilter(object):
    """
    The pair of selectors that decides whether a CSR is kept.

    The DEFAULT is --csr-allow all with an empty --csr-deny, so every
    CSR in the log comes through. Narrow it when you want to: allow is
    applied first, then deny removes from what allow let in.
    """

    def __init__(self, allow_text='all', deny_text=''):
        self.allow = CsrSelector(allow_text, empty_matches_everything=True)
        self.deny = CsrSelector(deny_text, empty_matches_everything=False)

    def accepts(self, address, name):
        if not self.allow.matches(address, name):
            return False
        if self.deny.matches(address, name):
            return False
        return True

    def is_default(self):
        return self.allow.matches_everything and self.deny.matches_nothing

    def describe(self):
        allow = self.allow.source.strip() or 'all'
        deny = self.deny.source.strip() or '(none)'
        return 'allow=%s  deny=%s' % (allow, deny)

def add_csr_filter_arguments(parser):
    """The two CSR options every script in this flow shares."""
    parser.add_argument(
        '--csr-allow', default='all', metavar='LIST',
        help='which CSRs to keep. DEFAULT "all", meaning every CSR the '
             'log contains. Comma separated; a term is a name '
             '(mstatus), a name glob (pmpaddr*), an address (0x340), an '
             'address range (0x300-0x344), or a group (@float @machine '
             '@counter @vector @trap @pmp @debug @supervisor @readonly)')
    parser.add_argument(
        '--csr-deny', default='', metavar='LIST',
        help='CSRs to drop from what --csr-allow kept. Same syntax. '
             'DEFAULT empty, so nothing is dropped. Use it for CSRs '
             'whose value is not reproducible, e.g. '
             '--csr-deny @counter,time')

ABI_TO_X = {
    'zero': 'x0',   'ra': 'x1',   'sp': 'x2',   'gp': 'x3',
    'tp':   'x4',   't0': 'x5',   't1': 'x6',   't2': 'x7',
    's0':   'x8',   'fp': 'x8',   's1': 'x9',
    'a0':  'x10',   'a1': 'x11',  'a2': 'x12',  'a3': 'x13',
    'a4':  'x14',   'a5': 'x15',  'a6': 'x16',  'a7': 'x17',
    's2':  'x18',   's3': 'x19',  's4': 'x20',  's5': 'x21',
    's6':  'x22',   's7': 'x23',  's8': 'x24',  's9': 'x25',
    's10': 'x26',  's11': 'x27',  't3': 'x28',  't4': 'x29',
    't5':  'x30',   't6': 'x31',
}

ABI_TO_F = {}
for _n in range(8):
    ABI_TO_F['ft%d' % _n] = 'f%d' % _n
for _n in range(2):
    ABI_TO_F['fs%d' % _n] = 'f%d' % (8 + _n)
for _n in range(8):
    ABI_TO_F['fa%d' % _n] = 'f%d' % (10 + _n)
for _n in range(2, 12):
    ABI_TO_F['fs%d' % _n] = 'f%d' % (16 + _n)
for _n in range(8, 12):
    ABI_TO_F['ft%d' % _n] = 'f%d' % (20 + _n)

ABI_TO_REG = {}
ABI_TO_REG.update(ABI_TO_X)
ABI_TO_REG.update(ABI_TO_F)

SEW_MAP = {0: 8, 1: 16, 2: 32, 3: 64}
LMUL_MAP = {0: '1', 1: '2', 2: '4', 3: '8',
            4: 'RESERVED', 5: '1/8', 6: '1/4', 7: '1/2'}

FRM_MAP = {0: 'RNE', 1: 'RTZ', 2: 'RDN', 3: 'RUP', 4: 'RMM',
           5: 'RESERVED', 6: 'RESERVED', 7: 'DYN'}

FFLAG_BITS = [(4, 'NV'), (3, 'DZ'), (2, 'OF'), (1, 'UF'), (0, 'NX')]

EXT_STATE_MAP = {0: 'Off', 1: 'Initial', 2: 'Clean', 3: 'Dirty'}

PRIV_MAP = {0: 'U', 1: 'S', 2: 'RESERVED', 3: 'M'}

MTVEC_MODE_MAP = {0: 'Direct', 1: 'Vectored'}

INTERRUPT_BITS = [(1, 'SSI'), (3, 'MSI'), (5, 'STI'),
                  (7, 'MTI'), (9, 'SEI'), (11, 'MEI')]

EXCEPTION_CAUSES = {
    0:  'instruction address misaligned',
    1:  'instruction access fault',
    2:  'illegal instruction',
    3:  'breakpoint',
    4:  'load address misaligned',
    5:  'load access fault',
    6:  'store/AMO address misaligned',
    7:  'store/AMO access fault',
    8:  'ecall from U',
    9:  'ecall from S',
    11: 'ecall from M',
    12: 'instruction page fault',
    13: 'load page fault',
    15: 'store/AMO page fault',
}

INTERRUPT_CAUSES = {
    1: 'supervisor software', 3: 'machine software',
    5: 'supervisor timer',    7: 'machine timer',
    9: 'supervisor external', 11: 'machine external',
}

COUNTER_BITS = [(0, 'CY'), (1, 'TM'), (2, 'IR')]

HEADER = ['Seq', 'PC', 'Encoding', 'Instruction', 'Type', 'Target',
          'CSR Addr', 'CSR Name', 'Val (hex)', 'Val (dec)', 'Decoded']

def convert_abi_names(text):
    """
    Rewrite ABI register names to numbers inside a disassembly string.

        "addi   a1, t0, 32"    ->  "addi   x11, x5, 32"
        "fmadd.s fa0, fa1, fa2, fa3"
                               ->  "fmadd.s f10, f11, f12, f13"

    We split the text into "words" and replace any word that is exactly
    an ABI name. Splitting on word boundaries means 'a1' inside a number
    or a label is left alone, and it is also what keeps 'fa0' from being
    read as the integer 'a0': the f is part of the word.
    """
    def replace_one(match):
        word = match.group(0)
        return ABI_TO_REG.get(word, word)

    return re.sub(r'\b[a-z]+\d*\b', replace_one, text)

def set_bit_names(value, bit_table):
    """Names of the bits that are set, e.g. 'MIE MPIE' -- or '-'."""
    names = [name for bit, name in bit_table if (value >> bit) & 1]
    if not names:
        return '-'
    return ' '.join(names)

def decode_vtype(value, xlen):
    """Break a vtype CSR value into readable fields."""
    vill_bit = (value >> (xlen - 1)) & 1
    if vill_bit:
        return 'vill=1 (illegal vtype, vl forced to 0)'

    lmul = value & 0b111
    sew = (value >> 3) & 0b111
    ta = (value >> 6) & 1
    ma = (value >> 7) & 1

    return 'SEW=%s LMUL=%s %s %s' % (
        SEW_MAP.get(sew, '?'),
        LMUL_MAP.get(lmul, '?'),
        'ta' if ta else 'tu',
        'ma' if ma else 'mu',
    )

def decode_mstatus(value, xlen):
    return 'MIE=%d MPIE=%d MPP=%s FS=%s VS=%s XS=%s SD=%d' % (
        (value >> 3) & 1,
        (value >> 7) & 1,
        PRIV_MAP.get((value >> 11) & 0b11, '?'),
        EXT_STATE_MAP[(value >> 13) & 0b11],
        EXT_STATE_MAP[(value >> 9) & 0b11],
        EXT_STATE_MAP[(value >> 15) & 0b11],
        (value >> (xlen - 1)) & 1,
    )

def decode_mcause(value, xlen):
    is_interrupt = (value >> (xlen - 1)) & 1
    code = value & ((1 << (xlen - 1)) - 1)
    if is_interrupt:
        return 'interrupt %d (%s)' % (
            code, INTERRUPT_CAUSES.get(code, 'reserved/platform'))
    return 'exception %d (%s)' % (
        code, EXCEPTION_CAUSES.get(code, 'reserved/platform'))

def decode_mtvec(value):
    return 'BASE=0x%x MODE=%s' % (
        value & ~0b11, MTVEC_MODE_MAP.get(value & 0b11, 'reserved'))

def decode_misa(value, xlen):
    letters = ''
    for index in range(26):
        if (value >> index) & 1:
            letters += chr(ord('A') + index)
    mxl = (value >> (xlen - 2)) & 0b11
    width = {1: 32, 2: 64, 3: 128}.get(mxl, '?')
    return 'MXL=%s extensions=%s' % (width, letters or '(none)')

def decode_satp(value, xlen):
    if xlen == 32:
        return 'MODE=%s ASID=0x%x PPN=0x%x' % (
            'Sv32' if (value >> 31) & 1 else 'Bare',
            (value >> 22) & 0x1FF,
            value & 0x3FFFFF)
    mode = (value >> 60) & 0xF
    mode_name = {0: 'Bare', 8: 'Sv39', 9: 'Sv48', 10: 'Sv57'}.get(mode, '?')
    return 'MODE=%s ASID=0x%x PPN=0x%x' % (
        mode_name, (value >> 44) & 0xFFFF, value & 0xFFFFFFFFFFF)

def decode_csr(name, address, value, xlen):
    """
    Return a human-readable note about a CSR value, or '' if we have
    nothing useful to say about that CSR.
    """
    name = name.lower()

    if name == 'fflags':
        return 'flags=%s' % set_bit_names(value, FFLAG_BITS)
    if name == 'frm':
        return 'rounding=%s' % FRM_MAP.get(value & 0b111, '?')
    if name == 'fcsr':
        return 'flags=%s rounding=%s' % (
            set_bit_names(value & 0x1F, FFLAG_BITS),
            FRM_MAP.get((value >> 5) & 0b111, '?'))

    if name == 'vtype':
        return decode_vtype(value, xlen)
    if name == 'vl':
        return 'vl=%d' % value
    if name == 'vstart':
        return 'vstart=%d' % value
    if name == 'vlenb':
        return 'VLEN=%d bits' % (value * 8)
    if name == 'vcsr':
        return 'vxsat=%d vxrm=%d' % (value & 1, (value >> 1) & 0b11)

    if name in ('mstatus', 'sstatus', 'vsstatus'):
        return decode_mstatus(value, xlen)
    if name == 'mstatush':
        return 'MBE=%d SBE=%d' % ((value >> 5) & 1, (value >> 4) & 1)
    if name == 'misa':
        return decode_misa(value, xlen)
    if name in ('mcause', 'scause', 'vscause'):
        return decode_mcause(value, xlen)
    if name in ('mtvec', 'stvec', 'vstvec'):
        return decode_mtvec(value)
    if name in ('mie', 'mip', 'sie', 'sip', 'vsie', 'vsip',
                'mideleg', 'hie', 'hip', 'hvip'):
        return 'bits=%s' % set_bit_names(value, INTERRUPT_BITS)
    if name in ('mepc', 'sepc', 'vsepc', 'dpc'):
        return 'epc=0x%08x' % value

    if name in ('mcounteren', 'scounteren', 'hcounteren', 'mcountinhibit'):
        return 'bits=%s' % set_bit_names(value, COUNTER_BITS)

    if name in ('satp', 'vsatp', 'hgatp'):
        return decode_satp(value, xlen)

    return ''

def decode_float(value, flen=32):
    """
    A short, readable rendering of an IEEE-754 bit pattern.

    Special values are named rather than printed, because that is what
    you actually need to see: an FMA that returned a quiet NaN instead of
    an infinity is a different bug from one that was merely inexact.

    Denormals are named too, since flush-to-zero is the classic hardware
    shortcut and it shows up here as "denormal" against Spike's exact
    value.
    """
    if flen == 64:
        sign_bit, exp_bits, man_bits, bias = 63, 11, 52, 1023
    else:
        sign_bit, exp_bits, man_bits, bias = 31, 8, 23, 127

    sign = (value >> sign_bit) & 1
    exponent = (value >> man_bits) & ((1 << exp_bits) - 1)
    mantissa = value & ((1 << man_bits) - 1)
    text_sign = '-' if sign else '+'

    if exponent == (1 << exp_bits) - 1:
        if mantissa == 0:
            return '%sInf' % text_sign

        if (mantissa >> (man_bits - 1)) & 1:
            return 'NaN(quiet)'
        return 'NaN(signalling)'

    if exponent == 0:
        if mantissa == 0:
            return '%s0.0' % text_sign
        real = float(mantissa) * (2.0 ** (1 - bias - man_bits))
        return '%s%.9g denormal' % (text_sign, real)

    real = (1.0 + float(mantissa) / float(1 << man_bits)) * (2.0 ** (exponent - bias))
    return '%s%.9g' % (text_sign, real)

def make_row(seq, pc, encoding, instruction, row_type, target,
             csr_addr='', csr_name='', val_hex='', val_dec='', decoded=''):
    """Build one table row. Every field is a string."""
    return [str(seq), pc, encoding, instruction, row_type, target,
            csr_addr, csr_name, val_hex, val_dec, decoded]

def match_disassembly(line):
    """
    A disassembly line has NO privilege digit after "core N:".

        core   0: 0x00002000 (0x00000093) li  ra, 0

    Returns (pc, encoding, text) or None.
    """
    pattern = r'^core\s+\d+:\s+(0x[0-9a-fA-F]+)\s+\((0x[0-9a-fA-F]+)\)\s*(.*)$'
    match = re.match(pattern, line)
    if match is None:
        return None
    return match.group(1), match.group(2), match.group(3).strip()

def match_commit(line):
    """
    A commit line HAS a privilege digit (0, 1 or 3) after "core N:".

        core   0: 3 0x00002000 (0x00000093) x1  0x00000000

    Returns (pc, encoding, writes_text) or None.
    The writes_text is everything after the encoding.
    """
    pattern = r'^core\s+\d+:\s+\d+\s+(0x[0-9a-fA-F]+)\s+\((0x[0-9a-fA-F]+)\)(.*)$'
    match = re.match(pattern, line)
    if match is None:
        return None
    return match.group(1), match.group(2), match.group(3)

def match_isa_string(line):
    """
    The ISA advertisement Spike prints when it enters the program.

        core   0: >>>>  $xrv32i2p1_zicsr2p0

    Returns the isa string or None.
    """
    match = re.match(r'^core\s+\d+:\s+>>>>\s+\$x(\S+)', line)
    if match is None:
        return None
    return match.group(1)

def match_exception(line):
    """Returns (exception_name, epc) or None."""
    match = re.match(r'^core\s+\d+:\s+exception\s+(\S+),\s+epc\s+(0x[0-9a-fA-F]+)',
                     line)
    if match is None:
        return None
    return match.group(1), match.group(2)

def match_tval(line):
    """Returns the tval hex string or None."""
    match = re.match(r'^core\s+\d+:\s+tval\s+(0x[0-9a-fA-F]+)', line)
    if match is None:
        return None
    return match.group(1)

def find_csr_writes(text):
    """
    Returns a list of (address, name, hex_value).

    The address comes back as an int and the name is always filled in:
    when Spike prints the CSR without a name we look the address up in
    CSR_ADDR_TO_NAME, and when that fails too we invent csr_0xNNN. That
    is the whole reason no CSR can fall out of the table any more.
    """
    writes = []
    pattern = r'\bc(\d+)(?:_(\w+))?\s+(0x[0-9a-fA-F]+)'
    for number, name, val_hex in re.findall(pattern, text):
        address = int(number)
        if not name:
            name = csr_name_for_address(address)
        writes.append((address, name, val_hex))
    return writes

def find_gpr_writes(text):
    """Returns a list of (number, hex_value)."""
    return re.findall(r'\bx(\d{1,2})\s+(0x[0-9a-fA-F]+)', text)

def find_fpr_writes(text):
    """Returns a list of (number, hex_value)."""
    return re.findall(r'\bf(\d{1,2})\s+(0x[0-9a-fA-F]+)', text)

def find_vreg_writes(text):
    """Returns a list of (number, hex_value)."""
    return re.findall(r'\bv(\d{1,2})\s+(0x[0-9a-fA-F]+)', text)

def find_memory_accesses(text):
    """Returns a list of (address, data). data is '' for a load."""
    return re.findall(r'\bmem\s+(0x[0-9a-fA-F]+)(?:\s+(0x[0-9a-fA-F]+))?', text)

def parse_log(lines, xlen, convert_abi, csr_filter):
    """
    Walk the log line by line and build the list of table rows.

    We remember the most recent disassembly line, because the commit
    line that follows it does not repeat the instruction text.

    Returns (rows, csr_seen, csr_dropped) where the last two count CSR
    writes per name, so main() can tell you what the filter did.
    """
    rows = []
    seq = 0

    last_pc = '-'
    last_instruction = '-'
    exception_row = None

    csr_seen = {}
    csr_dropped = {}

    for raw_line in lines:
        line = raw_line.rstrip('\n')

        if not line.strip():
            continue
        if line.startswith('warning:'):
            continue

        isa = match_isa_string(line)
        if isa is not None:
            rows.append(make_row('-', '-', '-', '(spike ISA string)',
                                 'ISA', '-', decoded=isa))
            continue

        exception = match_exception(line)
        if exception is not None:
            name, epc = exception
            seq += 1
            exception_row = make_row(seq, epc, '-', 'EXCEPTION: ' + name,
                                     'EXCEPTION', name)
            rows.append(exception_row)
            continue

        tval = match_tval(line)
        if tval is not None:
            if exception_row is not None:
                exception_row[8] = tval
                exception_row[9] = str(int(tval, 16))
                exception_row[10] = 'tval'
                exception_row = None
            continue

        commit = match_commit(line)
        if commit is not None:
            pc, encoding, writes = commit
            seq += 1
            exception_row = None

            if pc == last_pc:
                instruction = last_instruction
            else:
                instruction = '-'

            rows_before = len(rows)

            for address, name, val_hex in find_csr_writes(writes):
                csr_seen[name] = csr_seen.get(name, 0) + 1

                if not csr_filter.accepts(address, name):
                    csr_dropped[name] = csr_dropped.get(name, 0) + 1
                    continue

                value = int(val_hex, 16)
                rows.append(make_row(
                    seq, pc, encoding, instruction, 'CSR',
                    'c%d_%s' % (address, name),
                    '0x%03x' % address,
                    name,
                    val_hex, str(value),
                    decode_csr(name, address, value, xlen)))

            for number, val_hex in find_gpr_writes(writes):
                rows.append(make_row(
                    seq, pc, encoding, instruction, 'GPR',
                    'x' + number, '', '',
                    val_hex, str(int(val_hex, 16))))

            for number, val_hex in find_fpr_writes(writes):
                value = int(val_hex, 16)
                rows.append(make_row(
                    seq, pc, encoding, instruction, 'FPR',
                    'f' + number, '', '',
                    val_hex, str(value),
                    decode_float(value, 4 * (len(val_hex) - 2))))

            for number, val_hex in find_vreg_writes(writes):
                rows.append(make_row(
                    seq, pc, encoding, instruction, 'VREG',
                    'v' + number, '', '',
                    val_hex, str(int(val_hex, 16))))

            for address, data in find_memory_accesses(writes):
                if data:
                    rows.append(make_row(
                        seq, pc, encoding, instruction, 'MEM',
                        address, '', '',
                        data, str(int(data, 16)), 'store'))
                else:
                    rows.append(make_row(
                        seq, pc, encoding, instruction, 'MEM',
                        address, '', '', '', '', 'load'))

            if len(rows) == rows_before:
                rows.append(make_row(seq, pc, encoding, instruction,
                                     'NONE', '-'))
            continue

        disassembly = match_disassembly(line)
        if disassembly is not None:
            pc, encoding, text = disassembly
            last_pc = pc
            if convert_abi:
                text = convert_abi_names(text)
            last_instruction = text if text else '-'
            continue

    return rows, csr_seen, csr_dropped

def drop_boot_instructions(rows, count):
    """
    Remove the first `count` instructions -- Spike's reset trampoline.

    We filter by Seq, not by row, because one instruction can span
    several rows and we must not cut it in half. The ISA row has
    Seq '-' and is always kept.
    """
    if count <= 0:
        return rows, 0

    def keep(row):
        return row[0] == '-' or int(row[0]) > count

    kept = [row for row in rows if keep(row)]

    seqs_before = set(row[0] for row in rows if row[0] != '-')
    seqs_after = set(row[0] for row in kept if row[0] != '-')
    return kept, len(seqs_before) - len(seqs_after)

def keep_only_vector_rows(rows):
    """Keep only vset instructions, vector CSRs, ISA and exception rows."""
    def keep(row):
        instruction = row[3]
        row_type = row[4]
        csr_name = row[7].lower()
        address = CSR_NAME_TO_ADDR.get(csr_name, -1)
        return (instruction.startswith('vset')
                or (csr_name and CSR_GROUPS['vector'](address, csr_name))
                or row_type in ('ISA', 'EXCEPTION'))

    return [row for row in rows if keep(row)]

def renumber_seq(rows):
    """Renumber Seq so the first remaining instruction is 1."""
    old_to_new = {}
    next_number = 0

    for row in rows:
        old = row[0]
        if old == '-':
            continue
        if old not in old_to_new:
            next_number += 1
            old_to_new[old] = next_number
        row[0] = str(old_to_new[old])

    return rows

def format_table(rows):
    """
    Turn the rows into a fixed-width table.

    Each column is padded to the width of its widest cell, and a line
    of dashes separates the header from the data. The next script in
    the flow finds the columns by measuring that dashed line.
    """
    gap = '  '

    widths = []
    for index, name in enumerate(HEADER):
        widest = len(name)
        for row in rows:
            if len(row[index]) > widest:
                widest = len(row[index])
        widths.append(widest)

    def format_row(row):
        padded = []
        for index, cell in enumerate(row):
            padded.append(cell.ljust(widths[index]))
        return gap.join(padded).rstrip()

    lines = []
    lines.append(format_row(HEADER))
    lines.append(gap.join('-' * width for width in widths))
    for row in rows:
        lines.append(format_row(row))

    return '\n'.join(lines) + '\n'

def write_csv_file(rows, path):
    with open(path, 'w', newline='') as f:
        writer = csv.writer(f)
        writer.writerow(HEADER)
        writer.writerows(rows)

def main():
    parser = argparse.ArgumentParser(
        description='Convert a Spike commit log into a readable table. '
                    'Every CSR in the log is kept unless you narrow it '
                    'with --csr-allow / --csr-deny.')
    parser.add_argument('input', help='the Spike log file')
    parser.add_argument('output', nargs='?', default=None,
                        help='output file (default: input name with .txt)')
    parser.add_argument('--xlen', type=int, default=32, choices=[32, 64],
                        help='register width of your core (default 32)')
    parser.add_argument('--skip-boot', type=int, default=5, metavar='N',
                        help='drop the first N instructions, which are '
                             "Spike's reset trampoline (default 5)")
    parser.add_argument('--format', choices=['table', 'csv'], default='table')
    parser.add_argument('--keep-abi', action='store_true',
                        help='keep ABI names (ra, sp, t0) in the '
                             'Instruction column instead of x0-x31')
    parser.add_argument('--only-vector', action='store_true',
                        help='keep only vector-related rows')
    add_csr_filter_arguments(parser)
    args = parser.parse_args()

    csr_filter = CsrFilter(args.csr_allow, args.csr_deny)

    if args.output is not None:
        output_path = args.output
    elif args.format == 'csv':
        output_path = args.input.rsplit('.', 1)[0] + '.csv'
    else:
        output_path = args.input.rsplit('.', 1)[0] + '.txt'

    with open(args.input) as f:
        lines = f.readlines()

    rows, csr_seen, csr_dropped = parse_log(
        lines, args.xlen, convert_abi=not args.keep_abi,
        csr_filter=csr_filter)
    rows, skipped = drop_boot_instructions(rows, args.skip_boot)

    if args.only_vector:
        rows = keep_only_vector_rows(rows)

    rows = renumber_seq(rows)

    if args.format == 'csv':
        write_csv_file(rows, output_path)
    else:
        with open(output_path, 'w', newline='') as f:
            f.write(format_table(rows))

    instruction_count = len(set(row[0] for row in rows if row[0] != '-'))
    message = 'Wrote %d rows (%d instructions) to %s' % (
        len(rows), instruction_count, output_path)
    if skipped:
        message += ' (skipped %d boot instructions)' % skipped
    print(message)

    if csr_seen:
        print('  CSR filter : %s' % csr_filter.describe())
        for name in sorted(csr_seen):
            total = csr_seen[name]
            dropped = csr_dropped.get(name, 0)
            address = csr_address_for_name(name)
            address_text = '0x%03x' % address if address is not None else '?'
            if dropped:
                print('      %-14s %-7s %6d write(s), %d DROPPED by filter'
                      % (name, address_text, total, dropped))
            else:
                print('      %-14s %-7s %6d write(s)'
                      % (name, address_text, total))

if __name__ == '__main__':
    main()
