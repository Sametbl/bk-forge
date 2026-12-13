/*
 * Filename    : prim_shift_right_jam.sv
 * Module Name : prim_shift_right_jam
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Right shift of any width that ORs every bit shifted out into bit 0 (sticky).
 */

module prim_shift_right_jam #(
    parameter int WIDTH   = 27                ,
    parameter int SHAMT_W = $clog2(WIDTH + 1)
)(
    input  logic [WIDTH -1:0]   i_data  ,
    input  logic [SHAMT_W -1:0] i_shamt ,
    output logic [WIDTH -1:0]   o_data  ,
    output logic                o_lost
);

logic [WIDTH -1:0] stage_data [0:SHAMT_W] ;
logic [SHAMT_W :0] stage_lost             ;

assign stage_data[0] = (i_data) ;
assign stage_lost[0] = (1'b0  ) ;

genvar k ;
generate
    for (k = 0; k < SHAMT_W; k++) begin : gen_shift_stage
        localparam int SH = (1 << k) ;

        logic [WIDTH -1:0] shifted ;
        logic              dropped ;
        logic [WIDTH -1:0] jammed  ;

        if (SH >= WIDTH) begin : gen_full_stage
            assign shifted = {WIDTH{1'b0}}      ;
            assign dropped = (|stage_data[k]  ) ;
        end
        else begin : gen_partial_stage
            assign shifted = {{SH{1'b0}}, stage_data[k][WIDTH -1:SH]}  ;
            assign dropped = (|stage_data[k][SH -1:0]                ) ;
        end

        assign jammed           = (shifted | {{(WIDTH-1){1'b0}}, dropped})                 ;
        assign stage_data[k +1] = (i_shamt[k]) ? jammed                    : stage_data[k] ;
        assign stage_lost[k +1] = (i_shamt[k]) ? (stage_lost[k] | dropped) : stage_lost[k] ;
    end
endgenerate

assign o_data = (stage_data[SHAMT_W]) ;
assign o_lost = (stage_lost[SHAMT_W]) ;

endmodule
