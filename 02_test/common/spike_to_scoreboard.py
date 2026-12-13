#!/usr/bin/env python3
"""
spike_to_scoreboard.py  --  turn the trace table into a SystemVerilog task.

Input  : the table written by spike_log_to_csv.py
Output : one SystemVerilog task that feeds all THREE scoreboards in
         regfile_trace_pkg, in program order:

             rf_expect()       the integer register file, x0 .. x31
             flt_expect()      the float register file,   f0 .. f31
             csr_expect()      a CSR with a csr_id_e name
             csr_expect_addr() any other CSR, by 12-bit address

Example:
    python3 spike_to_scoreboard.py trace.txt load_test_add_sub out.sv --xlen 32

WHAT IT PRODUCES
----------------
    task automatic load_test_add_sub();
        #1;
        sb_progname  = "isa_test_add_sub";
        flt_progname = "isa_test_add_sub";
        csr_progname = "isa_test_add_sub";

        rf_expect( 1, 32'h0000_0000, "seq1 | PC=0x2000 | x1: li x1, 0");
        rf_expect( 2, 32'h0000_0001, "seq2 | PC=0x2004 | x2: li x2, 1");
        flt_expect(10, 32'h3F80_0000, "seq7 | PC=0x2018 | f10=+1: fmv.w.x f10, x5");
        csr_expect(CSR_MSCRATCH, 32'h0000_0004, "seq12 | ...");
        csr_expect_addr(12'h7C0, 32'h0000_0010, "seq13 | ...");

    endtask

THE FLOAT REGISTER FILE IS A SEPARATE NAMESPACE
-----------------------------------------------
f5 and x5 are different architectural registers. They get different
calls, into different queues, checked against different writeback ports
in the testbench. An FPR row is NEVER emitted as rf_expect(): doing so
would let a float result pop the expectation queued for an integer
instruction, and the failure would be reported against the wrong file.

One asymmetry to keep in mind: writes to x0 are dropped, because x0 is
hardwired to zero. Writes to f0 are NOT, because f0 is an ordinary
register. Turn float checking off entirely with --no-float.

CSRs
----
EVERY CSR in the trace is checked by default. That includes fflags, frm
and fcsr, which the F extension writes on almost every instruction, and
which earlier versions of this script silently commented out.

There are two ways to name a CSR in the generated code, and --csr-mode
picks between them:

    auto    (default) the enum name, CSR_MSTATUS, for the CSRs that
            regfile_trace_pkg declares one for; csr_expect_addr with the
            12-bit address for every other CSR. Nothing is dropped and
            the familiar CSRs still read the familiar way.
    enum    always the enum name. Only use this if you have added every
            CSR in the trace to the csr_id_e enum yourself, otherwise
            the generated file will not compile.
    addr    always the address. Needs nothing from the enum at all.

Narrow the set with --csr-allow / --csr-deny:

    --csr-allow @machine             only machine mode CSRs
    --csr-allow mstatus,mepc,0x340   three CSRs, by name and by address
    --csr-deny  @counter,time        drop the free running counters,
                                     whose value never replays

--no-csr is still accepted and means --csr-allow none.

A CSR NAMED IN THE TRACE BUT NOT SAMPLED BY THE TESTBENCH
---------------------------------------------------------
Generating an expectation is only half the job: the testbench also has
to tap that CSR's write-enable and write-data and hand them to
csr_scoreboard_sample(). regfile_trace_pkg reports an expectation on a
CSR it was never given a tap for as "NOT SAMPLED" rather than as a
failure, so turning a new CSR on here tells you what is missing instead
of drowning the run in false errors.
"""

import argparse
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

CSR_TB_ENUM_NAMES = set([
    'mstatus', 'misa', 'mie', 'mtvec', 'mscratch',
    'mepc', 'mcause', 'mtval', 'mip',

    'fflags', 'frm', 'fcsr',

    'mcountinhibit', 'mcycle', 'mcycleh', 'minstret', 'minstreth',
])

def csr_enum_name(name):
    """'mscratch' -> 'CSR_MSCRATCH'."""
    return 'CSR_' + re.sub(r'\W', '_', name).upper()

COLUMN_NAMES = ['Seq', 'PC', 'Encoding', 'Instruction', 'Type', 'Target',
                'CSR Addr', 'CSR Name', 'Val (hex)', 'Val (dec)', 'Decoded']

def find_column_positions(dash_line):
    """
    Look at the dashed separator line and return a list of
    (start, end) positions, one per column.

        '---  ----------  ------'
         ^^^  ^^^^^^^^^^  ^^^^^^
    """
    positions = []
    for match in re.finditer(r'-+', dash_line):
        positions.append((match.start(), match.end()))
    return positions

def split_row(line, positions):
    """Cut one line into its cells using the column positions."""
    cells = []
    for index, (start, end) in enumerate(positions):
        is_last_column = (index == len(positions) - 1)
        if is_last_column:
            cells.append(line[start:].strip())
        else:
            cells.append(line[start:end].strip())
    return cells

def read_table(path):
    """
    Read the trace table and return a list of dictionaries, one per row,
    keyed by column name. This is friendlier than remembering that
    column 5 is the Target.
    """
    with open(path) as f:
        lines = [line.rstrip('\n') for line in f]

    if len(lines) < 2:
        raise SystemExit('ERROR: %s has no data (need a header and a '
                         'dashed line).' % path)

    header_line = lines[0]
    dash_line = lines[1]

    positions = find_column_positions(dash_line)

    if len(positions) != len(COLUMN_NAMES):
        found = [header_line[start:end].strip() for start, end in positions]
        raise SystemExit(
            'ERROR: expected %d columns but the table has %d.\n'
            '  expected: %s\n'
            '  found:    %s\n'
            'Update COLUMN_NAMES if the table format changed.'
            % (len(COLUMN_NAMES), len(positions), COLUMN_NAMES, found))

    rows = []
    for line in lines[2:]:
        if not line.strip():
            continue
        cells = split_row(line, positions)
        row = {}
        for index, name in enumerate(COLUMN_NAMES):
            row[name] = cells[index]
        rows.append(row)

    return rows

def csr_address_from_row(row):
    """
    The numeric address of the CSR a table row describes.

    We prefer the CSR Addr column, fall back to looking the name up, and
    give up only if neither works -- in which case the row is reported
    rather than quietly skipped.
    """
    text = row['CSR Addr'].strip().lower()
    if text:
        try:
            return int(text, 16)
        except ValueError:
            pass

    address = csr_address_for_name(row['CSR Name'].strip())
    if address is not None:
        return address

    raise SystemExit(
        'ERROR: cannot work out the address of CSR %r at seq %s.\n'
        '  The CSR Addr column said %r.\n'
        '  Regenerate the trace with the current spike_log_to_csv.py.'
        % (row['CSR Name'], row['Seq'], row['CSR Addr']))

def collect_writes(rows, stop_at_exception):
    """
    Walk the table rows and return two things:

      writes           - a list of dictionaries describing each write
                         we want to check, in program order
      first_exception  - (seq, instruction) of the first EXCEPTION row,
                         or None if there was no exception

    Row types we ignore: ISA, NONE, MEM, VREG.

    Writes to x0 are ignored, because x0 is hardwired to zero. Writes to
    f0 are KEPT, because f0 is an ordinary register -- that asymmetry is
    the single most common bug when float support is cloned from integer
    support, and it silently drops every result destined for f0.
    """
    writes = []
    first_exception = None

    for row in rows:
        row_type = row['Type']

        if row_type == 'EXCEPTION':
            if first_exception is None:
                first_exception = (row['Seq'], row['Instruction'])
            if stop_at_exception:
                break
            continue

        if row_type in ('ISA', 'NONE', 'MEM', 'VREG'):
            continue

        if row_type == 'GPR':
            target = row['Target']
            match = re.match(r'^x(\d+)$', target)
            if match is None:
                raise SystemExit('ERROR: bad GPR target %r at seq %s'
                                 % (target, row['Seq']))

            number = int(match.group(1))
            if number == 0:
                continue

            writes.append({
                'kind': 'GPR',
                'seq': row['Seq'],
                'pc': row['PC'],
                'instruction': row['Instruction'],
                'register': number,
                'value': int(row['Val (hex)'], 16),
            })
            continue

        if row_type == 'FPR':
            target = row['Target']
            match = re.match(r'^f(\d+)$', target)
            if match is None:
                raise SystemExit('ERROR: bad FPR target %r at seq %s'
                                 % (target, row['Seq']))

            number = int(match.group(1))
            if not 0 <= number <= 31:
                raise SystemExit('ERROR: float register f%d out of range '
                                 'at seq %s' % (number, row['Seq']))

            writes.append({
                'kind': 'FPR',
                'seq': row['Seq'],
                'pc': row['PC'],
                'instruction': row['Instruction'],
                'register': number,
                'value': int(row['Val (hex)'], 16),
                'decoded': row['Decoded'].strip(),
            })
            continue

        if row_type == 'CSR':
            writes.append({
                'kind': 'CSR',
                'seq': row['Seq'],
                'pc': row['PC'],
                'instruction': row['Instruction'],
                'csr_address': csr_address_from_row(row),
                'csr_addr_text': row['CSR Addr'],
                'csr_name': row['CSR Name'].lower(),
                'value': int(row['Val (hex)'], 16),
            })
            continue

        raise SystemExit('ERROR: unknown row type %r at seq %s'
                         % (row_type, row['Seq']))

    return writes, first_exception

def apply_csr_filter(writes, csr_filter, keep_float=True):
    """
    Split the writes into the ones we will emit and a per-CSR tally of
    what the filter removed.

    Integer register writes always survive. CSRs are filtered by the CSR
    filter, and float writes are dropped wholesale when keep_float is
    False (--no-float), which is what you want for a testbench that has
    not wired the float writeback port yet.
    """
    kept = []
    seen = {}
    denied = {}

    for write in writes:
        if write['kind'] == 'FPR':
            if keep_float:
                kept.append(write)
            continue

        if write['kind'] != 'CSR':
            kept.append(write)
            continue

        name = write['csr_name']
        seen[name] = seen.get(name, 0) + 1

        if csr_filter.accepts(write['csr_address'], name):
            kept.append(write)
        else:
            denied[name] = denied.get(name, 0) + 1

    return kept, seen, denied

def format_hex(value, xlen):
    """
    Format a value as a SystemVerilog literal with underscores every
    four digits, which makes long constants readable.

        32 bits -> 32'h0000_0004
        64 bits -> 64'h0000_0000_0000_0004
    """
    digits = xlen // 4
    mask = (1 << xlen) - 1
    text = '%0*X' % (digits, value & mask)

    groups = []
    for start in range(0, len(text), 4):
        groups.append(text[start:start + 4])

    return "%d'h%s" % (xlen, '_'.join(groups))

def make_tag(write, tag_prefix):
    """
    Build the comment string that appears as the third argument of
    rf_expect / csr_expect. It is what you will read in the simulator
    log when a check fails, so it names the instruction and its PC.
    """
    instruction = write['instruction'].strip().replace('"', "'")

    if tag_prefix:
        prefix = tag_prefix + ' '
    else:
        prefix = ''

    if write['kind'] == 'GPR':
        return '%sseq%s | PC=%s | x%d: %s' % (
            prefix, write['seq'], write['pc'],
            write['register'], instruction)

    if write['kind'] == 'FPR':

        decoded = write.get('decoded', '')
        if decoded:
            target = 'f%d=%s' % (write['register'], decoded)
        else:
            target = 'f%d' % write['register']
        return '%sseq%s | PC=%s | %s: %s' % (
            prefix, write['seq'], write['pc'], target, instruction)

    else:
        return '%sseq%s | PC=%s | %s(%s): %s' % (
            prefix, write['seq'], write['pc'],
            write['csr_name'], write['csr_addr_text'], instruction)

def _trace_token(text):
    """Encode free-form text as one whitespace-free trace token."""
    return (text.replace('%', '%25')
                .replace('~', '%7E')
                .replace('\t', '~')
                .replace('\r', '')
                .replace('\n', '')
                .replace(' ', '~'))

def generate_runtime_trace(writes, program_name, tag_prefix, xlen, flen):
    """Build the compact text file loaded directly by runtime_trace_pkg.

    The current core has independent integer, floating-point and CSR completion
    paths. Therefore the file records the same three architectural write
    streams as the proven scoreboard packages; the testbench loads them into
    per-destination FIFOs at time zero instead of compiling thousands of
    generated SystemVerilog calls.
    """
    lines = ['MARS_TRACE 1 %s %d %d %d' %
             (_trace_token(program_name), xlen, flen, len(writes))]

    for write in writes:
        if write['kind'] == 'GPR':
            kind = 'X'
            target = write['register']
            width = xlen
        elif write['kind'] == 'FPR':
            kind = 'F'
            target = write['register']
            width = flen
        else:
            kind = 'C'
            target = write['csr_address']
            width = xlen

        value_mask = (1 << width) - 1
        tag = _trace_token(make_tag(write, tag_prefix))
        lines.append('%s %03x %0*x %s' % (
            kind, target, width // 4, write['value'] & value_mask, tag))

    return '\n'.join(lines) + '\n'

def csr_call_for(write, csr_mode):
    """
    Decide how one CSR write is written in SystemVerilog.

    Returns (call_text, target_key) where target_key is the same string
    --diff-against reads back out of an existing .sv file.
    """
    name = write['csr_name']
    address = write['csr_address']

    use_enum = (csr_mode == 'enum'
                or (csr_mode == 'auto' and name in CSR_TB_ENUM_NAMES))

    if use_enum:
        enum = csr_enum_name(name)
        return 'csr_expect(%s, ' % enum, enum

    return "csr_expect_addr(12'h%03x, " % address, '%03x' % address

def generate_task(writes, task_name, program_name, tag_prefix,
                  csr_mode, strict_csr, xlen, flen=32):
    """
    Build the SystemVerilog text.

    Returns the text and a dictionary counting each CSR that --strict-csr
    forced us to comment out.
    """
    lines = []
    lines.append('task automatic %s();' % task_name)
    lines.append('    #1;')

    lines.append('    sb_progname  = "%s";' % program_name)
    lines.append('    flt_progname = "%s";' % program_name)
    lines.append('    csr_progname = "%s";' % program_name)
    lines.append('')

    unsupported = {}

    for write in writes:
        tag = make_tag(write, tag_prefix)
        value = format_hex(write['value'], xlen)

        if write['kind'] == 'GPR':
            lines.append('    rf_expect(%2d, %s, "%s");'
                         % (write['register'], value, tag))
            continue

        if write['kind'] == 'FPR':
            lines.append('    flt_expect(%2d, %s, "%s");'
                         % (write['register'], format_hex(write['value'], flen), tag))
            continue

        name = write['csr_name']

        if strict_csr and name not in CSR_TB_ENUM_NAMES:
            unsupported[name] = unsupported.get(name, 0) + 1
            lines.append("    // UNSUPPORTED CSR '%s' (%s) -- not in "
                         'csr_trace_pkg enum, not checked (--strict-csr).'
                         % (name, write['csr_addr_text']))
            lines.append('    // %s%s, "%s");'
                         % (csr_call_for(write, 'addr')[0], value, tag))
            continue

        call, _ = csr_call_for(write, csr_mode)
        lines.append('    %s%s, "%s");' % (call, value, tag))

    lines.append('')
    lines.append('endtask')
    lines.append('')

    return '\n'.join(lines), unsupported

def wrap_in_package(task_text, package_name, guard=None, task_name=None):
    """
    Wrap the task in the package the simulator filelist expects.

    Without this the script emits a bare task and somebody has to paste
    it by hand into 01_bench/reference/<name>_test_pkg.sv. That step
    is why the checked-in reference package and the generated task drift:
    the task file gets regenerated, the package does not, and the two
    disagree about which CSRs are even checked.

    GUARD is the `ifdef that selects this test, e.g. ISA_TEST_DOUBLE_LOGICAL.
    Every reference package in the filelist is COMPILED into every build even
    though a run LOADS exactly one, and these files are enormous - the nine
    float and double packages come to roughly 200 000 expectation statements.
    Guarding the body with the same macro test_dispatch_pkg uses to call the
    task means a build only pays for the package it actually uses.

    The `else branch still DECLARES the task, so the package keeps satisfying
    its import, and makes it $fatal instead of returning quietly. An empty
    task would report a clean pass having checked nothing, which is precisely
    the failure mode the no-selector branch of test_dispatch_pkg exists to
    prevent - it must not be reintroduced here by the back door.
    """
    lines = []
    lines.append('`timescale 1ns / 1ps')
    lines.append('')
    lines.append('// GENERATED by 02_test/common/spike_to_scoreboard.py -- do not edit.')
    lines.append('// Regenerate with "make trace log scoreboard" in the test folder.')
    lines.append('')
    lines.append('package %s;' % package_name)
    lines.append('')
    lines.append('import regfile_trace_pkg::*;')
    lines.append('')
    if guard:
        lines.append('// THE BODY IS COMPILED ONLY WHEN THIS TEST IS THE SELECTED ONE. See')
        lines.append('// wrap_in_package() in spike_to_scoreboard.py for why, and note that the')
        lines.append('// `else stub FATALS rather than returning - a silent empty task would')
        lines.append('// report a pass having checked nothing.')
        lines.append('`ifdef %s' % guard)
    lines.append('')
    lines.append(task_text.rstrip('\n'))
    lines.append('')
    if guard:
        lines.append('`else')
        lines.append('')
        lines.append('task automatic %s();' % task_name)
        msg = ('%s was called but %s is not defined, so the package body was '
               'not compiled and there is no expectation to check against.'
               % (task_name, guard))
        lines.append('    $fatal(1, "%s");' % msg)
        lines.append('endtask')
        lines.append('')
        lines.append('`endif  // %s' % guard)
        lines.append('')
    lines.append('endpackage')
    lines.append('')
    return '\n'.join(lines)

def read_expectations_from_sv(path, xlen):
    """
    Pull the (target, value) pairs back out of an existing .sv file, so
    we can compare it against what we just generated.

    Understands all four call shapes. The key is PREFIXED by which file
    the write goes to, so rf_expect(5,...) and flt_expect(5,...) are not
    the same entry -- they are writes to two different registers.

        rf_expect( 5, 32'h...)              -> ('x5',           value)
        flt_expect( 5, 32'h...)             -> ('f5',           value)
        csr_expect(CSR_MSCRATCH, 32'h...)   -> ('CSR_MSCRATCH', value)
        csr_expect_addr(12'h340, 32'h...)   -> ('340',          value)
    """
    with open(path) as f:
        text = f.read()

    pattern = (r"\b(rf_expect|flt_expect|csr_expect_addr|csr_expect)"
               r"\(\s*(?:\d+'h)?([A-Za-z0-9x_]+)\s*,\s*\d+'h([0-9A-Fa-f_]+)")

    pairs = []
    for match in re.finditer(pattern, text):
        call = match.group(1)
        target = match.group(2)
        digits = match.group(3).replace('_', '')
        if call == 'rf_expect':
            target = 'x' + target
        elif call == 'flt_expect':
            target = 'f' + target
        pairs.append((target, int(digits, 16)))

    return pairs

def expectations_from_writes(writes, csr_mode):
    """The same (target, value) list, but from the writes we just read."""
    pairs = []
    for write in writes:
        if write['kind'] == 'GPR':
            pairs.append(('x%d' % write['register'], write['value']))
        elif write['kind'] == 'FPR':
            pairs.append(('f%d' % write['register'], write['value']))
        else:
            _, target = csr_call_for(write, csr_mode)
            pairs.append((target, write['value']))
    return pairs

def compare_expectations(new_pairs, old_pairs, other_path):
    print('')
    print('Diff against %s:' % other_path)
    print('  this run:   %d entries' % len(new_pairs))
    print('  other file: %d entries' % len(old_pairs))

    if new_pairs == old_pairs:
        print('  MATCH: identical (target, value) sequence')
        return

    shortest = min(len(new_pairs), len(old_pairs))
    first_difference = shortest
    for index in range(shortest):
        if new_pairs[index] != old_pairs[index]:
            first_difference = index
            break

    print('  MISMATCH starting at entry %d:' % first_difference)

    if first_difference < len(new_pairs):
        print('    this run:   %s' % (new_pairs[first_difference],))
    else:
        print('    this run:   (end)')

    if first_difference < len(old_pairs):
        print('    other file: %s' % (old_pairs[first_difference],))
    else:
        print('    other file: (end)')

def main():
    parser = argparse.ArgumentParser(
        description='Generate a SystemVerilog scoreboard task from a '
                    'Spike trace table. Every CSR in the trace is '
                    'checked unless you narrow it with --csr-allow / '
                    '--csr-deny.')
    parser.add_argument('trace_path', help='the table from spike_log_to_csv.py')
    parser.add_argument('task_name', help='name of the generated task')
    parser.add_argument('output_path', help='the .sv file to write')
    parser.add_argument('--xlen', type=int, default=32, choices=[32, 64],
                        help='integer register width of your core '
                             '(default 32)')
    parser.add_argument('--flen', type=int, default=32, choices=[32, 64],
                        help='FLOAT register width (default 32). Not the '
                             'same knob as --xlen: RV32D has 32-bit '
                             'integer registers and 64-bit float ones. '
                             'Must match SB_FLEN in regfile_trace_pkg')
    parser.add_argument('--no-float', dest='keep_float', action='store_false',
                        help='skip every float register write. Use this '
                             'if the testbench does not sample the float '
                             'writeback port yet, otherwise every '
                             'flt_expect stays unconsumed and the float '
                             'report is a wall of MISSING')
    parser.add_argument('--progname', default=None,
                        help='value for sb_progname (default: isa_<task>)')
    parser.add_argument('--tag-prefix', default='',
                        help='text put at the front of every tag')
    parser.add_argument('--csr-mode', choices=['auto', 'enum', 'addr'],
                        default='auto',
                        help='how a CSR is named in the generated code: '
                             '"auto" (default) uses the csr_id_e enum '
                             'name where one exists and the 12-bit '
                             'address otherwise, "enum" always uses the '
                             'enum name, "addr" always uses the address')
    parser.add_argument('--strict-csr', action='store_true',
                        help='comment out any CSR that has no csr_id_e '
                             'value instead of emitting it by address. '
                             'This is what the script used to do to '
                             'fflags and frm; it is off by default now')
    parser.add_argument('--no-csr', dest='no_csr', action='store_true',
                        help='only check registers, skip all CSRs '
                             '(same as --csr-allow none)')
    parser.add_argument('--skip-csr', default='', metavar='LIST',
                        help='DEPRECATED spelling of --csr-deny, kept so '
                             'existing makefiles keep working; both are '
                             'applied')
    parser.add_argument('--no-stop-at-exception', dest='stop_at_exception',
                        action='store_false',
                        help='keep going past the first exception')
    parser.add_argument('--diff-against', default=None,
                        help='compare the result against an existing .sv')
    parser.add_argument('--package', default=None, metavar='NAME',
                        help='also write a complete, compilable package '
                             'NAME around the task (needs --package-out). '
                             'This is what 01_bench/reference/ holds, '
                             'and generating it removes the hand copy that '
                             'lets the reference package drift away from '
                             'the task file')
    parser.add_argument('--package-out', default=None, metavar='PATH',
                        help='where to write the --package file')
    parser.add_argument('--guard', default=None, metavar='MACRO',
                        help='wrap the package body in `ifdef MACRO, so it is '
                             'compiled only in the build that selects this '
                             'test (e.g. ISA_TEST_DOUBLE_LOGICAL). Every '
                             'reference package is compiled into every build '
                             'but only one is ever loaded, and they are large '
                             'enough for that to dominate the build.')
    parser.add_argument('--runtime-trace', action='store_true',
                        help='write a compact MARS_TRACE file for direct '
                             'testbench loading instead of SystemVerilog')
    add_csr_filter_arguments(parser)
    parser.set_defaults(stop_at_exception=True, keep_float=True)
    args = parser.parse_args()

    allow_text = args.csr_allow
    if args.no_csr:
        allow_text = 'none'

    deny_terms = [term for term in (args.csr_deny, args.skip_csr)
                  if term.strip()]
    deny_text = ','.join(deny_terms)

    csr_filter = CsrFilter(allow_text, deny_text)

    if args.progname is not None:
        program_name = args.progname
    else:
        base = args.task_name
        if base.startswith('load_'):
            base = base[len('load_'):]
        program_name = 'isa_' + base

    rows = read_table(args.trace_path)
    all_writes, first_exception = collect_writes(rows, args.stop_at_exception)
    writes, csr_seen, csr_denied = apply_csr_filter(
        all_writes, csr_filter, args.keep_float)

    if args.runtime_trace:
        text = generate_runtime_trace(
            writes, program_name, args.tag_prefix, args.xlen, args.flen)
        unsupported = {}
    else:
        text, unsupported = generate_task(
            writes, args.task_name, program_name, args.tag_prefix,
            args.csr_mode, args.strict_csr, args.xlen, args.flen)

    with open(args.output_path, 'w') as f:
        f.write(text)

    if (args.package is None) != (args.package_out is None):
        raise SystemExit('ERROR: --package and --package-out go together.')

    if args.runtime_trace and args.package is not None:
        raise SystemExit('ERROR: --runtime-trace cannot generate an SV package.')

    if args.package is not None:
        with open(args.package_out, 'w') as f:
            f.write(wrap_in_package(text, args.package,
                                    args.guard, args.task_name))

    gpr_count = 0
    fpr_count = 0
    fpr_dropped = sum(1 for w in all_writes if w['kind'] == 'FPR')
    csr_emitted_by_name = {}
    for write in writes:
        if write['kind'] == 'GPR':
            gpr_count += 1
        elif write['kind'] == 'FPR':
            fpr_count += 1
        else:
            name = write['csr_name']
            csr_emitted_by_name[name] = csr_emitted_by_name.get(name, 0) + 1

    csr_unsupported = sum(unsupported.values())
    csr_emitted = sum(csr_emitted_by_name.values()) - csr_unsupported

    print('Parsed trace: %s' % args.trace_path)
    print('  XLEN / FLEN        : %d / %d' % (args.xlen, args.flen))
    print('  GPR writes emitted : %d  (x0 .. x31, rf_expect)' % gpr_count)
    if args.keep_float:
        print('  FPR writes emitted : %d  (f0 .. f31, flt_expect)' % fpr_count)
    else:
        print('  FPR writes emitted : 0  (--no-float dropped %d)' % fpr_dropped)
    print('  CSR writes emitted : %d' % csr_emitted)
    print('  CSR filter         : %s' % csr_filter.describe())
    print('  CSR naming         : --csr-mode %s' % args.csr_mode)

    needs_enum_you_do_not_have = []

    if csr_seen:
        for name in sorted(csr_seen):
            address = csr_address_for_name(name)
            address_text = '0x%03x' % address if address is not None else '?'
            emitted = csr_emitted_by_name.get(name, 0)
            denied = csr_denied.get(name, 0)
            blocked = unsupported.get(name, 0)

            use_enum = (args.csr_mode == 'enum'
                        or (args.csr_mode == 'auto'
                            and name in CSR_TB_ENUM_NAMES))

            note = ''
            if denied:
                note += '  (%d denied by filter)' % denied
            if blocked:
                note += '  (%d commented out by --strict-csr)' % blocked
            elif use_enum:
                note += '  [enum %s]' % csr_enum_name(name)
                if name not in CSR_TB_ENUM_NAMES and emitted:
                    needs_enum_you_do_not_have.append(name)
            else:
                note += '  [by address]'

            print('      %-14s %-7s %6d emitted%s'
                  % (name, address_text, emitted - blocked, note))

    if unsupported:
        print('  NOTE: --strict-csr commented out %d write(s). Drop the '
              'flag to check them by address instead.' % csr_unsupported)

    if needs_enum_you_do_not_have:
        print('  WARNING: --csr-mode enum wrote %s, which regfile_trace_pkg '
              'does not declare.' % ', '.join(
                  csr_enum_name(name)
                  for name in needs_enum_you_do_not_have))
        print('           The generated file will NOT compile until you add '
              'them to csr_id_e.')
        print('           Use --csr-mode auto (the default) to write them by '
              'address instead.')

    if first_exception is not None:
        seq, instruction = first_exception
        print('WARNING: EXCEPTION at seq %s: %s' % (seq, instruction.strip()))
        if args.stop_at_exception:
            print('  Generation STOPPED here (use --no-stop-at-exception).')

    print('Output written to: %s' % args.output_path)
    if args.package is not None:
        print('Package written to: %s  (package %s)'
              % (args.package_out, args.package))

    if args.diff_against is not None:
        new_pairs = expectations_from_writes(writes, args.csr_mode)
        old_pairs = read_expectations_from_sv(args.diff_against, args.xlen)
        compare_expectations(new_pairs, old_pairs, args.diff_against)

if __name__ == '__main__':
    main()
