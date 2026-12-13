/*
 * Filename    : runtime_trace_pkg.sv
 * Module Name : runtime_trace_pkg
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Verifies the runtime trace pkg block.
 */

`timescale 1ns / 1ps
`include "bench_defines.svh"

`include "global_defines.svh"

package runtime_trace_pkg;

localparam int SB_XLEN = `SB_XLEN ;
localparam int SB_FLEN = `SB_FLEN ;

typedef logic [SB_XLEN -1:0] sb_data_t;
typedef logic [SB_FLEN -1:0] flt_data_t;

function automatic string sb_hex(input sb_data_t value);
    if (SB_XLEN == 64) return $sformatf("%016h", value);
    else               return $sformatf("%08h",  value);
endfunction

function automatic string flt_hex(input flt_data_t value);
    if (SB_FLEN == 64) return $sformatf("%016h", value);
    else               return $sformatf("%08h",  value);
endfunction

typedef struct {
    sb_data_t data ;
    string    tag  ;
} sb_entry_t ;

sb_entry_t sb_queue [32][$] ;

int     sb_pass     = 0;
int     sb_fail     = 0;
int     sb_warn     = 0;
int     sb_total    = 0;
int     sb_total_x0 = 0;
string  sb_progname = "";

task automatic rf_expect(
    input int       rd   ,
    input sb_data_t data ,
    input string    tag = ""
);
    sb_entry_t e ;
    e.data = data ;
    e.tag  = tag  ;
    sb_queue[rd].push_back(e);
endtask

task automatic scoreboard_sample(
    input logic  [4:0] rd_addr ,
    input sb_data_t    rd_data ,
    input logic        valid   ,
    input logic        rd_wren ,
    input logic        rd_is_float = 1'b0
);
    sb_entry_t expected ;
    int        addr     ;

    if (!valid | !rd_wren | rd_is_float) return;

    addr = int'(rd_addr) ;
    sb_total++;

    if (addr == 0) begin
        sb_total_x0++;
        return;
    end
    if (sb_queue[addr].size() == 0) begin
        $display("%s[WARN] time = %9t | Unexpected write to x%-2d = 0x%s  (no expectation queued)%s",
                 `COLOR_YELLOW, $time, addr, sb_hex(rd_data), `COLOR_RESET);
        sb_warn++;
        return;
    end

    expected = sb_queue[addr].pop_front() ;

    if (rd_data === expected.data) begin
        sb_pass++;
    end else begin
        $display("%s[FAIL] time = %9t | x%-2d  [got = 0x%s] =/= [expect = 0x%s] (%s)%s", `COLOR_RED, $time, addr, sb_hex(rd_data), sb_hex(expected.data), expected.tag, `COLOR_RESET);
        sb_fail++;
    end
endtask

task automatic scoreboard_report();
    int leftover       ;
    int total_leftover ;
    int fd             ;

    fd = $fopen("register_report.txt", "w") ;
    if (fd == 0) begin
        $display("%s[WARN] could not open register_report.txt for writing%s",
                 `COLOR_YELLOW, `COLOR_RESET);
    end

    $display("");
    $display("============================================================");
    $display("  Integer scoreboard report : %s", sb_progname);
    $display("============================================================");
    $display("  Retire events seen : %0d (Retire to x0 events = %0d)", sb_total, sb_total_x0);
    $display("%s  PASS               : %0d%s", `COLOR_GREEN,  sb_pass, `COLOR_RESET);
    $display("%s  FAIL               : %0d%s", `COLOR_RED,    sb_fail, `COLOR_RESET);
    $display("%s  WARN (unexpected)  : %0d%s", `COLOR_YELLOW, sb_warn, `COLOR_RESET);

    if (fd) begin
        $fwrite(fd, "============================================================\n");
        $fwrite(fd, "  Integer scoreboard report : %s\n", sb_progname);
        $fwrite(fd, "============================================================\n");
        $fwrite(fd, "  Retire events seen : %0d (Retire to x0 events = %0d)\n", sb_total, sb_total_x0);
        $fwrite(fd, "  PASS               : %0d\n", sb_pass);
        $fwrite(fd, "  FAIL               : %0d\n", sb_fail);
        $fwrite(fd, "  WARN (unexpected)  : %0d\n", sb_warn);
    end

    total_leftover = 0 ;
    for (int r = 1; r < 32; r++) begin
        leftover = sb_queue[r].size() ;
        if (leftover > 0) begin
            total_leftover += leftover ;
            $display("%s  MISSING  x%0d : %0d expectation(s) never consumed%s",
                     `COLOR_RED, r, leftover, `COLOR_RESET);
            if (fd) $fwrite(fd, "  MISSING  x%0d : %0d expectation(s) never consumed\n",
                            r, leftover);
            for (int i = 0; i < sb_queue[r].size(); i++) begin
                $display("%s             -> 0x%s  (%s)%s",
                         `COLOR_RED, sb_hex(sb_queue[r][i].data),
                         sb_queue[r][i].tag, `COLOR_RESET);
                if (fd) $fwrite(fd, "             -> 0x%s  (%s)\n",
                                sb_hex(sb_queue[r][i].data), sb_queue[r][i].tag);
            end
        end
    end

    if (total_leftover > 0) begin
        $display("%s  MISSING total      : %0d expectation(s)%s",
                 `COLOR_RED, total_leftover, `COLOR_RESET);
        if (fd) $fwrite(fd, "  MISSING total      : %0d expectation(s)\n", total_leftover);
    end

    $display("------------------------------------------------------------");
    if (fd) $fwrite(fd, "------------------------------------------------------------\n");

    if (sb_fail == 0 && total_leftover == 0 && sb_warn == 0) begin
        $display("%s  RESULT : ALL PASS  (%0d pass)%s", `BOLD_GREEN, sb_pass, `COLOR_RESET);
        if (fd) $fwrite(fd, "  RESULT : ALL PASS  (%0d pass)\n", sb_pass);
    end else begin
        $display("%s  RESULT : FAIL  (%0d pass, %0d fail, %0d missing, %0d warn)%s",
                 `BOLD_RED, sb_pass, sb_fail, total_leftover, sb_warn, `COLOR_RESET);
        if (fd) $fwrite(fd, "  RESULT : FAIL  (%0d pass, %0d fail, %0d missing, %0d warn)\n",
                        sb_pass, sb_fail, total_leftover, sb_warn);
    end

    $display("============================================================");
    $display("");
    if (fd) $fwrite(fd, "============================================================\n");

    $display("--- Stale queue entries at end of simulation ---");
    if (fd) $fwrite(fd, "\n--- Stale queue entries at end of simulation ---\n");
    for (int r = 1; r < 32; r++) begin
        if (sb_queue[r].size() > 0) begin
            $display("%s  x%0d has %0d unconsumed: oldest tag = \"%s\"%s",
                     `COLOR_YELLOW, r, sb_queue[r].size(),
                     sb_queue[r][0].tag, `COLOR_RESET);
            if (fd) $fwrite(fd, "  x%0d has %0d unconsumed: oldest tag = \"%s\"\n",
                            r, sb_queue[r].size(), sb_queue[r][0].tag);
        end
    end

    if (fd) begin
        $fclose(fd);
        $display("  Report also written to register_report.txt");
    end
endtask

task automatic scoreboard_reset();
    for (int r = 0; r < 32; r++)        sb_queue[r].delete();
    sb_pass     = 0 ;
    sb_fail     = 0 ;
    sb_warn     = 0 ;
    sb_total    = 0 ;
    sb_total_x0 = 0 ;
endtask

typedef struct {
    flt_data_t data ;
    string     tag  ;
} flt_entry_t ;

flt_entry_t flt_queue [32][$] ;

int    flt_pass  = 0;
int    flt_fail  = 0;
int    flt_warn  = 0;
int    flt_total = 0;
int    flt_queued    = 0;
int    flt_unchecked = 0;
string flt_progname  = "";

task automatic flt_expect(
    input int        rd   ,
    input flt_data_t data ,
    input string     tag = ""
);
    flt_entry_t e ;
    e.data = data ;
    e.tag  = tag  ;
    flt_queue[rd].push_back(e);
    flt_queued++;
endtask

task automatic flt_scoreboard_sample(
    input logic  [4:0] rd_addr     ,
    input flt_data_t   rd_data     ,
    input logic        valid       ,
    input logic        rd_wren     ,
    input logic        rd_is_float
);
    flt_entry_t expected ;
    int         addr     ;

    if (!valid | !rd_wren | !rd_is_float) return;

    addr = int'(rd_addr) ;
    flt_total++;

    if (flt_queued == 0) begin
        flt_unchecked++;
        return;
    end

    if (flt_queue[addr].size() == 0) begin
        $display("%s[WARN] time = %9t | Unexpected write to f%-2d = 0x%s  (no expectation queued)%s",
                 `COLOR_YELLOW, $time, addr, flt_hex(rd_data), `COLOR_RESET);
        flt_warn++;
        return;
    end

    expected = flt_queue[addr].pop_front() ;

    if (rd_data === expected.data) begin
        flt_pass++;
    end else begin
        $display("%s[FAIL] time = %9t | f%-2d  [got = 0x%s] =/= [expect = 0x%s] (%s)%s",
                 `COLOR_RED, $time, addr, flt_hex(rd_data), flt_hex(expected.data),
                 expected.tag, `COLOR_RESET);
        flt_fail++;
    end
endtask

task automatic flt_scoreboard_report();
    int leftover       ;
    int total_leftover ;
    int fd             ;
    bit any_activity   ;
    string progname       ;

    progname     = (flt_progname == "") ? sb_progname : flt_progname ;
    any_activity = (flt_total > 0) || (flt_queued > 0)               ;

    if (!any_activity) begin
        fd = $fopen("float_report.txt", "w") ;
        if (fd) begin
            $fwrite(fd, "  Float scoreboard : no float activity in %s\n", progname);
            $fclose(fd);
        end
        return;
    end

    fd = $fopen("float_report.txt", "w") ;
    if (fd == 0) begin
        $display("%s[WARN] could not open float_report.txt for writing%s",
                 `COLOR_YELLOW, `COLOR_RESET);
    end

    $display("");
    $display("============================================================");
    $display("  Float scoreboard report : %s", progname);
    $display("============================================================");
    $display("  Float writeback events : %0d", flt_total);

    if (flt_queued == 0 && flt_total > 0) begin
        $display("%s  NOT CHECKED            : %0d float write(s)%s",
                 `COLOR_YELLOW, flt_unchecked, `COLOR_RESET);
        $display("%s  The loaded reference package queued NO flt_expect() calls, so this%s",
                 `COLOR_YELLOW, `COLOR_RESET);
        $display("%s  program's float results were not compared against anything. It was%s",
                 `COLOR_YELLOW, `COLOR_RESET);
        $display("%s  generated before the float scoreboard existed. Regenerate it with%s",
                 `COLOR_YELLOW, `COLOR_RESET);
        $display("%s      the reference trace generator%s", `COLOR_YELLOW, `COLOR_RESET);
        $display("%s  in the test folder.%s", `COLOR_YELLOW, `COLOR_RESET);
        $display("============================================================");
        $display("");
        if (fd) begin
            $fwrite(fd, "============================================================\n");
            $fwrite(fd, "  Float scoreboard report : %s\n", progname);
            $fwrite(fd, "============================================================\n");
            $fwrite(fd, "  Float writeback events : %0d\n", flt_total);
            $fwrite(fd, "  NOT CHECKED            : %0d float write(s)\n", flt_unchecked);
            $fwrite(fd, "  The loaded reference package queued NO flt_expect() calls.\n");
            $fwrite(fd, "  Regenerate the reference trace.\n");
            $fwrite(fd, "============================================================\n");
            $fclose(fd);
        end
        return;
    end

    $display("%s  PASS                   : %0d%s", `COLOR_GREEN,  flt_pass, `COLOR_RESET);
    $display("%s  FAIL                   : %0d%s", `COLOR_RED,    flt_fail, `COLOR_RESET);
    $display("%s  WARN (unexpected)      : %0d%s", `COLOR_YELLOW, flt_warn, `COLOR_RESET);

    if (fd) begin
        $fwrite(fd, "============================================================\n");
        $fwrite(fd, "  Float scoreboard report : %s\n", progname);
        $fwrite(fd, "============================================================\n");
        $fwrite(fd, "  Float writeback events : %0d\n", flt_total);
        $fwrite(fd, "  PASS                   : %0d\n", flt_pass);
        $fwrite(fd, "  FAIL                   : %0d\n", flt_fail);
        $fwrite(fd, "  WARN (unexpected)      : %0d\n", flt_warn);
    end

    total_leftover = 0 ;
    for (int r = 0; r < 32; r++) begin
        leftover = flt_queue[r].size() ;
        if (leftover > 0) begin
            total_leftover += leftover ;
            $display("%s  MISSING  f%0d : %0d expectation(s) never consumed%s",
                     `COLOR_RED, r, leftover, `COLOR_RESET);
            if (fd) $fwrite(fd, "  MISSING  f%0d : %0d expectation(s) never consumed\n",
                            r, leftover);
            for (int i = 0; i < flt_queue[r].size(); i++) begin
                $display("%s             -> 0x%s  (%s)%s",
                         `COLOR_RED, flt_hex(flt_queue[r][i].data),
                         flt_queue[r][i].tag, `COLOR_RESET);
                if (fd) $fwrite(fd, "             -> 0x%s  (%s)\n",
                                flt_hex(flt_queue[r][i].data), flt_queue[r][i].tag);
            end
        end
    end

    if (total_leftover > 0) begin
        $display("%s  MISSING total          : %0d expectation(s)%s",
                 `COLOR_RED, total_leftover, `COLOR_RESET);
        if (fd) $fwrite(fd, "  MISSING total          : %0d expectation(s)\n", total_leftover);
    end

    $display("------------------------------------------------------------");
    if (fd) $fwrite(fd, "------------------------------------------------------------\n");

    if (flt_fail == 0 && total_leftover == 0 && flt_warn == 0) begin
        $display("%s  RESULT : ALL PASS  (%0d pass)%s", `BOLD_GREEN, flt_pass, `COLOR_RESET);
        if (fd) $fwrite(fd, "  RESULT : ALL PASS  (%0d pass)\n", flt_pass);
    end else begin
        $display("%s  RESULT : FAIL  (%0d pass, %0d fail, %0d missing, %0d warn)%s",
                 `BOLD_RED, flt_pass, flt_fail, total_leftover, flt_warn, `COLOR_RESET);
        if (fd) $fwrite(fd, "  RESULT : FAIL  (%0d pass, %0d fail, %0d missing, %0d warn)\n",
                        flt_pass, flt_fail, total_leftover, flt_warn);
    end

    $display("============================================================");
    $display("");
    if (fd) begin
        $fwrite(fd, "============================================================\n");
        $fclose(fd);
        $display("  Report also written to float_report.txt");
    end
endtask

task automatic flt_scoreboard_reset();
    for (int r = 0; r < 32; r++) flt_queue[r].delete();
    flt_pass      = 0 ;
    flt_fail      = 0 ;
    flt_warn      = 0 ;
    flt_total     = 0 ;
    flt_queued    = 0 ;
    flt_unchecked = 0 ;
endtask

typedef enum int {
    CSR_MSTATUS       = 0  ,
    CSR_MISA          = 1  ,
    CSR_MIE           = 2  ,
    CSR_MTVEC         = 3  ,
    CSR_MSCRATCH      = 4  ,
    CSR_MEPC          = 5  ,
    CSR_MCAUSE        = 6  ,
    CSR_MTVAL         = 7  ,
    CSR_MIP           = 8  ,
    CSR_FFLAGS        = 9  ,
    CSR_FRM           = 10 ,
    CSR_FCSR          = 11 ,
    CSR_MCOUNTINHIBIT = 12 ,
    CSR_MCYCLE        = 13 ,
    CSR_MCYCLEH       = 14 ,
    CSR_MINSTRET      = 15 ,
    CSR_MINSTRETH     = 16 ,
    CSR_COUNT         = 17
} csr_id_e ;

string csr_name [CSR_COUNT] = '{
    "mstatus",
    "misa",
    "mie",
    "mtvec",
    "mscratch",
    "mepc",
    "mcause",
    "mtval",
    "mip",
    "fflags",
    "frm",
    "fcsr",
    "mcountinhibit",
    "mcycle",
    "mcycleh",
    "minstret",
    "minstreth"
};

logic [11:0] csr_addr [CSR_COUNT] = '{
    12'h300,
    12'h301,
    12'h304,
    12'h305,
    12'h340,
    12'h341,
    12'h342,
    12'h343,
    12'h344,
    12'h001,
    12'h002,
    12'h003,
    12'h320,
    12'hB00,
    12'hB80,
    12'hB02,
    12'hB82
};

function automatic string csr_name_of(input int address);
    logic [11:0] a ;
    a = 12'(address) ;
    for (int i = 0; i < CSR_COUNT; i++) begin
        if (csr_addr[i] == a) return csr_name[i];
    end
    case (a)
        12'hC00 : return "cycle";
        12'hC01 : return "time";
        12'hC02 : return "instret";
        12'hC80 : return "cycleh";
        12'hC81 : return "timeh";
        12'hC82 : return "instreth";
        12'h306 : return "mcounteren";
        12'h302 : return "medeleg";
        12'h303 : return "mideleg";
        12'h310 : return "mstatush";
        12'hF11 : return "mvendorid";
        12'hF12 : return "marchid";
        12'hF13 : return "mimpid";
        12'hF14 : return "mhartid";
        12'hF15 : return "mconfigptr";
        default : return $sformatf("csr_0x%03h", a);
    endcase
endfunction

typedef struct {
    sb_data_t data ;
    string    tag  ;
} csr_entry_t ;

csr_entry_t csr_queue  [int][$] ;
int         csr_pass   [int]    ;
int         csr_fail   [int]    ;
int         csr_warn   [int]    ;
int         csr_total  [int]    ;
bit         csr_tapped [int]    ;
int         csr_reorder[int]    ;

string csr_progname = "";

task automatic csr_touch(input int key);
    if (!csr_total.exists(key)) begin
        csr_total[key]   = 0 ;
        csr_pass[key]    = 0 ;
        csr_fail[key]    = 0 ;
        csr_warn[key]    = 0 ;
        csr_reorder[key] = 0 ;
    end
endtask

task automatic csr_declare_tap(input logic [11:0] address);
    int key ;
    key             = int'(address) ;
    csr_tapped[key] = 1'b1          ;
    csr_touch(key);
endtask

task automatic csr_expect_addr(
    input logic [11:0] address ,
    input sb_data_t    data    ,
    input string       tag = ""
);
    csr_entry_t e   ;
    int         key ;
    e.data = data          ;
    e.tag  = tag           ;
    key    = int'(address) ;
    csr_queue[key].push_back(e);
    csr_touch(key);
endtask

task automatic csr_expect(
    input csr_id_e  id   ,
    input sb_data_t data ,
    input string    tag = ""
);
    csr_expect_addr(csr_addr[id], data, tag);
endtask

function automatic sb_data_t csr_accum_mask_of(input int key);
    case (key)
        12'h001 : return sb_data_t'(5'b1_1111);
        12'h003 : return sb_data_t'(5'b1_1111);
        default : return '0;
    endcase
endfunction

function automatic sb_data_t csr_run_ceiling(input int key, input sb_data_t first);
    sb_data_t mask, run, nxt ;
    mask = csr_accum_mask_of(key) ;
    run  = first & mask           ;
    if (csr_queue.exists(key)) begin
        for (int j = 0; j < csr_queue[key].size(); j++) begin
            nxt = csr_queue[key][j].data & mask ;
            if ((nxt & run) !== run) break;
            run = nxt ;
        end
    end
    return run;
endfunction

function automatic bit csr_reorder_ok(
    input int       key ,
    input sb_data_t got ,
    input sb_data_t exp
);
    sb_data_t mask, ceiling ;
    mask = csr_accum_mask_of(key) ;
    if (mask === '0)                        return 1'b0;
    if ((got & ~mask) !== (exp & ~mask))    return 1'b0;
    if ((exp & mask & ~got) !== '0)         return 1'b0;
    ceiling = csr_run_ceiling(key, exp) ;
    if ((got & mask & ~ceiling) !== '0)     return 1'b0;
    return 1'b1;
endfunction

task automatic csr_check_addr(
    input logic [11:0] address ,
    input logic        wren    ,
    input sb_data_t    wdata
);
    csr_entry_t expected ;
    int         key      ;

    if (!wren) return;

    key = int'(address) ;
    csr_touch(key);

    csr_tapped[key] = 1'b1 ;

    csr_total[key]++;

    if (csr_queue[key].size() == 0) begin
        $display("%s[WARN] time = %9t | Unexpected write to %-8s = 0x%s  (no expectation queued)%s",
                 `COLOR_YELLOW, $time, csr_name_of(key), sb_hex(wdata), `COLOR_RESET);
        csr_warn[key]++;
        return;
    end

    expected = csr_queue[key].pop_front() ;

    if (wdata === expected.data) begin
        csr_pass[key]++;
    end else if (csr_reorder_ok(key, wdata, expected.data)) begin

        csr_pass   [key]++;
        csr_reorder[key]++;
    end else begin
        $display("%s[FAIL] time = %9t | %-8s  [got = 0x%s] =/= [expect = 0x%s] (%s)%s",
                 `COLOR_RED, $time, csr_name_of(key), sb_hex(wdata), sb_hex(expected.data),
                 expected.tag, `COLOR_RESET);
        csr_fail[key]++;
    end
endtask

task automatic csr_check_one(
    input csr_id_e  id    ,
    input logic     wren  ,
    input sb_data_t wdata
);
    csr_check_addr(csr_addr[id], wren, wdata);
endtask

task automatic csr_scoreboard_sample(
    input logic     mstatus_wren , input sb_data_t mstatus_wdata  ,
    input logic     misa_wren    , input sb_data_t misa_wdata     ,
    input logic     mie_wren     , input sb_data_t mie_wdata      ,
    input logic     mtvec_wren   , input sb_data_t mtvec_wdata    ,
    input logic     mscratch_wren, input sb_data_t mscratch_wdata ,
    input logic     mepc_wren    , input sb_data_t mepc_wdata     ,
    input logic     mcause_wren  , input sb_data_t mcause_wdata   ,
    input logic     mtval_wren   , input sb_data_t mtval_wdata    ,
    input logic     mip_wren     , input sb_data_t mip_wdata      ,
    input logic     fflags_wren  = 1'b0, input sb_data_t fflags_wdata = '0,
    input logic     frm_wren     = 1'b0, input sb_data_t frm_wdata    = '0,
    input logic     fcsr_wren    = 1'b0, input sb_data_t fcsr_wdata   = '0
);

    csr_check_one(CSR_MSTATUS , mstatus_wren , mstatus_wdata );
    csr_check_one(CSR_MISA    , misa_wren    , misa_wdata    );
    csr_check_one(CSR_MIE     , mie_wren     , mie_wdata     );
    csr_check_one(CSR_MTVEC   , mtvec_wren   , mtvec_wdata   );
    csr_check_one(CSR_MSCRATCH, mscratch_wren, mscratch_wdata);
    csr_check_one(CSR_MEPC    , mepc_wren    , mepc_wdata    );
    csr_check_one(CSR_MCAUSE  , mcause_wren  , mcause_wdata  );
    csr_check_one(CSR_MTVAL   , mtval_wren   , mtval_wdata   );
    csr_check_one(CSR_MIP     , mip_wren     , mip_wdata     );
    csr_check_one(CSR_FFLAGS  , fflags_wren  , fflags_wdata  );
    csr_check_one(CSR_FRM     , frm_wren     , frm_wdata     );
    csr_check_one(CSR_FCSR    , fcsr_wren    , fcsr_wdata    );
endtask

task automatic csr_scoreboard_report();
    int tot_pass, tot_fail, tot_warn, tot_leftover, tot_unsampled, tot_reorder ;
    int leftover ;
    int fd       ;
    string                                                         progname    ;
    logic [11:0] a ;

    progname = (csr_progname == "") ? sb_progname : csr_progname ;

    if (csr_total.num() == 0) begin

        fd = $fopen("csr_report.txt", "w") ;
        if (fd) begin
            $fwrite(fd, "  CSR scoreboard : no CSR activity in %s\n", progname);
            $fclose(fd);
        end
        return;
    end

    fd = $fopen("csr_report.txt", "w") ;
    if (fd == 0) begin
        $display("%s[WARN] could not open csr_report.txt for writing%s",
                 `COLOR_YELLOW, `COLOR_RESET);
    end

    tot_pass    = 0; tot_fail = 0; tot_warn = 0; tot_leftover = 0; tot_unsampled = 0 ;
    tot_reorder = 0                                                                  ;

    $display("");
    $display("============================================================");
    $display("  CSR scoreboard report : %s", progname);
    $display("============================================================");

    if (fd) begin
        $fwrite(fd, "============================================================\n");
        $fwrite(fd, "  CSR scoreboard report : %s\n", progname);
        $fwrite(fd, "============================================================\n");
    end

    foreach (csr_total[key]) begin
        a        = 12'(key)                                          ;
        leftover = csr_queue.exists(key) ? csr_queue[key].size() : 0 ;
        tot_pass    += csr_pass[key] ;
        tot_fail    += csr_fail[key] ;
        tot_warn    += csr_warn[key] ;
        tot_reorder += csr_reorder.exists(key) ? csr_reorder[key] : 0;

        if (!csr_tapped.exists(key) && leftover > 0 && csr_total[key] == 0) begin

            tot_unsampled += leftover ;
            $display("%s  %-8s (0x%03h) : NOT SAMPLED - %0d expectation(s), no testbench tap%s",
                     `COLOR_YELLOW, csr_name_of(key), a, leftover, `COLOR_RESET);
            if (fd) $fwrite(fd, "  %-8s (0x%03h) : NOT SAMPLED - %0d expectation(s), no testbench tap\n",
                            csr_name_of(key), a, leftover);
            continue;
        end

        tot_leftover += leftover ;

        if (csr_total[key] > 0 || leftover > 0) begin
            $display("  %-8s (0x%03h) : writes=%0d  pass=%0d  fail=%0d  warn=%0d  missing=%0d",
                     csr_name_of(key), a, csr_total[key], csr_pass[key] ,
                     csr_fail[key], csr_warn[key], leftover);
            if (fd) $fwrite(fd, "  %-8s (0x%03h) : writes=%0d  pass=%0d  fail=%0d  warn=%0d  missing=%0d\n",
                            csr_name_of(key), a, csr_total[key], csr_pass[key] ,
                            csr_fail[key], csr_warn[key], leftover);
            if (csr_reorder.exists(key) && csr_reorder[key] > 0) begin
                $display("        -> %0d of those passed as an out-of-order accumulation",
                         csr_reorder[key]);
                if (fd) $fwrite(fd, "        -> %0d of those passed as an out-of-order accumulation\n",
                                csr_reorder[key]);
            end
            for (int j = 0; j < leftover; j++) begin
                $display("%s        -> MISSING 0x%s  (%s)%s",
                         `COLOR_RED, sb_hex(csr_queue[key][j].data),
                         csr_queue[key][j].tag, `COLOR_RESET);
                if (fd) $fwrite(fd, "        -> MISSING 0x%s  (%s)\n",
                                sb_hex(csr_queue[key][j].data), csr_queue[key][j].tag);
            end
        end
    end

    $display("------------------------------------------------------------");
    $display("  TOTAL : pass=%0d  fail=%0d  warn=%0d  missing=%0d  not-sampled=%0d",
             tot_pass, tot_fail, tot_warn, tot_leftover, tot_unsampled);
    if (fd) begin
        $fwrite(fd, "------------------------------------------------------------\n");
        $fwrite(fd, "  TOTAL : pass=%0d  fail=%0d  warn=%0d  missing=%0d  not-sampled=%0d\n",
                tot_pass, tot_fail, tot_warn, tot_leftover, tot_unsampled);
    end

    if (tot_reorder > 0) begin
        $display("%s  NOTE : %0d write(s) matched as an OUT-OF-ORDER ACCUMULATION. The floating%s",
                 `COLOR_YELLOW, tot_reorder, `COLOR_RESET);
        $display("%s         point lanes retire out of order, so an accumulate-only CSR can%s",
                 `COLOR_YELLOW, `COLOR_RESET);
        $display("%s         reach a flag before the reference does. No flag was lost and none%s",
                 `COLOR_YELLOW, `COLOR_RESET);
        $display("%s         was invented; see csr_accum_mask_of() in regfile_trace_pkg.sv.%s",
                 `COLOR_YELLOW, `COLOR_RESET);
        if (fd) begin
            $fwrite(fd, "  NOTE : %0d write(s) matched as an OUT-OF-ORDER ACCUMULATION.\n", tot_reorder);
            $fwrite(fd, "         Floating lanes may update accumulate-only CSRs before the reference.\n");
            $fwrite(fd, "         No flag was lost or invented; see csr_accum_mask_of().\n");
        end
    end

    if (tot_unsampled > 0) begin
        $display("%s  NOTE : NOT SAMPLED means the trace expects that CSR but the testbench%s",
                 `COLOR_YELLOW, `COLOR_RESET);
        $display("%s         passes no wren/wdata for it. Wire it into%s",
                 `COLOR_YELLOW, `COLOR_RESET);
        $display("%s         csr_scoreboard_sample(), or drop it with --csr-deny.%s",
                 `COLOR_YELLOW, `COLOR_RESET);
        if (fd) begin
            $fwrite(fd, "  NOTE : NOT SAMPLED means the expected CSR has no testbench sample.\n");
            $fwrite(fd, "         Add its wren/wdata tap or exclude it with --csr-deny.\n");
        end
    end

    if (tot_fail == 0 && tot_leftover == 0 && tot_warn == 0) begin
        $display("%s  RESULT : ALL PASS  (%0d pass)%s",
                 `BOLD_GREEN, tot_pass, `COLOR_RESET);
        if (fd) $fwrite(fd, "  RESULT : ALL PASS  (%0d pass)\n", tot_pass);
    end else begin
        $display("%s  RESULT : FAIL  (%0d pass, %0d fail, %0d missing, %0d warn)%s",
                 `BOLD_RED, tot_pass, tot_fail, tot_leftover, tot_warn, `COLOR_RESET);
        if (fd) $fwrite(fd, "  RESULT : FAIL  (%0d pass, %0d fail, %0d missing, %0d warn)\n",
                        tot_pass, tot_fail, tot_leftover, tot_warn);
    end

    $display("============================================================");
    $display("");
    if (fd) begin
        $fwrite(fd, "============================================================\n");
        $fclose(fd);
        $display("  Report also written to csr_report.txt");
    end
endtask

task automatic csr_scoreboard_reset();
    csr_queue.delete();
    csr_pass.delete();
    csr_fail.delete();
    csr_warn.delete();
    csr_total.delete();
    csr_tapped.delete();
    csr_reorder.delete();
endtask

function automatic string trace_decode_token(input string encoded);
    string decoded ;
    decoded = "" ;
    for (int i = 0; i < encoded.len(); i++) begin
        if      (encoded.getc(i) == 8'h7e) decoded = {decoded, " "}                  ;
        else                               decoded = {decoded, encoded.substr(i, i)} ;
    end
    return decoded;
endfunction

task automatic runtime_trace_load(input string default_path);
    int          fd              ;
    int          fields          ;
    int          version         ;
    int          trace_xlen      ;
    int          trace_flen      ;
    int          expected_events ;
    int          loaded_events   ;
    int          target          ;
    logic [63:0] value           ;
    string       magic           ;
    string       program_name    ;
    string       kind            ;
    string       encoded_tag     ;
    string       tag             ;
    string       trace_path      ;

    trace_path = default_path ;
    void'($value$plusargs("TRACEFILE=%s", trace_path));

    scoreboard_reset_all();
    fd = $fopen(trace_path, "r") ;
    if (fd == 0) begin
        $fatal(1, "%s[FATAL] Cannot open runtime reference trace: %s%s",
               `COLOR_RED, trace_path, `COLOR_RESET);
    end

    fields = $fscanf(fd, "%s %d %s %d %d %d\n", magic, version, program_name, trace_xlen, trace_flen, expected_events) ;
    if ((fields != 6) || (magic != "MARS_TRACE") || (version != 1)) begin
        $fatal(1, "%s[FATAL] Invalid runtime trace header in %s%s",
               `COLOR_RED, trace_path, `COLOR_RESET);
    end
    if (trace_xlen != SB_XLEN) begin
        $fatal(1, "%s[FATAL] Trace XLEN mismatch in %s: trace=%0d, bench=%0d%s",
               `COLOR_RED, trace_path, trace_xlen, SB_XLEN, `COLOR_RESET);
    end

    program_name  = trace_decode_token(program_name) ;
    sb_progname   = program_name                     ;
    flt_progname  = program_name                     ;
    csr_progname  = program_name                     ;
    loaded_events = 0                                ;

    while (!$feof(fd)) begin
        fields = $fscanf(fd, "%s %h %h %s\n", kind, target, value, encoded_tag) ;
        if (fields == -1) break;
        if (fields != 4) begin
            $fatal(1, "%s[FATAL] Malformed runtime trace event %0d in %s%s",
                   `COLOR_RED, loaded_events + 1, trace_path, `COLOR_RESET);
        end

        tag = trace_decode_token(encoded_tag) ;
        if (kind == "X") begin
            if ((target < 1) || (target > 31))
                $fatal(1, "Invalid GPR x%0d at trace event %0d", target, loaded_events + 1);
            rf_expect(target, sb_data_t'(value), tag);
        end else if (kind == "F") begin
            if (trace_flen != SB_FLEN)
                $fatal(1, "Trace FLEN mismatch at FPR event %0d: trace=%0d, bench=%0d",
                       loaded_events + 1, trace_flen, SB_FLEN);
            if ((target < 0) || (target > 31))
                $fatal(1, "Invalid FPR f%0d at trace event %0d", target, loaded_events + 1);
            flt_expect(target, flt_data_t'(value), tag);
        end else if (kind == "C") begin
            if ((target < 0) || (target > 12'hfff))
                $fatal(1, "Invalid CSR 0x%0h at trace event %0d", target, loaded_events + 1);
            csr_expect_addr(target[11:0], sb_data_t'(value), tag);
        end else begin
            $fatal(1, "Unknown trace event kind '%s' at event %0d", kind, loaded_events + 1);
        end
        loaded_events++;
    end
    $fclose(fd);

    if (loaded_events != expected_events) begin
        $fatal(1, "%s[FATAL] Runtime trace %s declares %0d events but contains %0d%s",
               `COLOR_RED, trace_path, expected_events, loaded_events, `COLOR_RESET);
    end

    $display("%s[TRACE] Loaded %0d reference events for %s from %s%s",
             `COLOR_CYAN, loaded_events, program_name, trace_path, `COLOR_RESET);
endtask

task automatic scoreboard_report_all();
    scoreboard_report();
    flt_scoreboard_report();
    csr_scoreboard_report();
endtask

task automatic scoreboard_reset_all();
    scoreboard_reset();
    flt_scoreboard_reset();
    csr_scoreboard_reset();
endtask

endpackage
