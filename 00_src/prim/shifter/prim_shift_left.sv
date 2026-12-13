/*
 * Filename    : prim_shift_left.sv
 * Module Name : prim_shift_left
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Logical left shift of any width by i_shamt (0 .. WIDTH), a log-shifter.
 */

module prim_shift_left #(
    parameter int WIDTH   = 78                ,
    parameter int SHAMT_W = $clog2(WIDTH + 1)
)(
    input  logic [WIDTH -1:0]   i_data  ,
    input  logic [SHAMT_W -1:0] i_shamt ,
    output logic [WIDTH -1:0]   o_data
);

logic [WIDTH -1:0] stage_data [0:SHAMT_W] ;

assign stage_data[0] = (i_data) ;

genvar k ;
generate
    for (k = 0; k < SHAMT_W; k++) begin : gen_shift_stage
        localparam int SH = (1 << k) ;

        logic [WIDTH -1:0] shifted ;

        if (SH >= WIDTH) begin : gen_full_stage
            assign shifted = ({WIDTH{1'b0}}) ;
        end
        else begin : gen_partial_stage
            assign shifted = ({stage_data[k][WIDTH -1 -SH:0], {SH{1'b0}}}) ;
        end

        assign stage_data[k +1] = (i_shamt[k]) ? shifted : stage_data[k] ;
    end
endgenerate

assign o_data = (stage_data[SHAMT_W]) ;

endmodule
