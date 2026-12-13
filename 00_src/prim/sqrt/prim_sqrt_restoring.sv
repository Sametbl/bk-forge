/*
 * Filename    : prim_sqrt_restoring.sv
 * Module Name : prim_sqrt_restoring
 * Author      : Luong Thanh Vy (HCMUT - K22)
 * Description : Iterative unsigned integer square root, one root bit per cycle (restoring, digit by digit).
 */

module prim_sqrt_restoring #(
    parameter int WIDTH = 52
)(
    input  logic                   i_clk       ,
    input  logic                   i_rstn      ,
    input  logic                   i_start     ,
    input  logic [WIDTH -1:0]      i_radicand  ,
    output logic [(WIDTH>>1) -1:0] o_root      ,
    output logic [(WIDTH>>1) +3:0] o_remainder ,
    output logic                   o_busy      ,
    output logic                   o_done
);

localparam int STEPS  = WIDTH >> 1                                    ;
localparam int ROOT_W = WIDTH >> 1                                    ;
localparam int REM_W  = (WIDTH >> 1) + 4                              ;
localparam int CNT_W  = $clog2(STEPS + 1)                             ;
localparam int ADD_W  = (REM_W <= 32) ? 32 : (REM_W <= 64) ? 64 : 128 ;

logic [WIDTH -1:0]  rad         ;
logic [REM_W -1:0]  rem         ;
logic [ROOT_W -1:0] root        ;
logic [1:0]         next_pair   ;
logic [REM_W -1:0]  rem_shifted ;
logic [REM_W -1:0]  trial       ;
logic [ADD_W -1:0]  rem_ext     ;
logic [ADD_W -1:0]  trial_ext   ;
logic [ADD_W -1:0]  diff_ext    ;
logic               digit       ;

assign next_pair   = (rad[WIDTH -1:WIDTH -2])                  ;
assign rem_shifted = ({rem[REM_W -3:0], next_pair})            ;
assign trial       = ({{(REM_W-ROOT_W-2){1'b0}}, root, 2'b01}) ;

assign rem_ext   = ({{(ADD_W-REM_W){1'b0}}, rem_shifted}) ;
assign trial_ext = ({{(ADD_W-REM_W){1'b0}}, trial      }) ;

generate
    if (ADD_W == 32) begin : gen_add_32
        prim_adder_32bit u_trial_sub (
            .i_a    (rem_ext   ),
            .i_b    (trial_ext ),
            .i_sub  (1'b1      ),
            .o_sum  (diff_ext  ),
            .o_cout (          )
        );
    end
    else if (ADD_W == 64) begin : gen_add_64
        prim_adder_64bit u_trial_sub (
            .i_a    (rem_ext   ),
            .i_b    (trial_ext ),
            .i_sub  (1'b1      ),
            .o_sum  (diff_ext  ),
            .o_cout (          )
        );
    end
    else begin : gen_add_128
        prim_adder_128bit u_trial_sub (
            .i_a    (rem_ext   ),
            .i_b    (trial_ext ),
            .i_sub  (1'b1      ),
            .o_sum  (diff_ext  ),
            .o_cout (          )
        );
    end
endgenerate

assign digit = (~diff_ext[ADD_W -1]) ;

logic [WIDTH -1:0]  rad_next  ;
logic [REM_W -1:0]  rem_next  ;
logic [ROOT_W -1:0] root_next ;
logic [CNT_W -1:0]  step      ;
logic [CNT_W -1:0]  step_next ;
logic               running   ;
logic               last_step ;
logic               step_en   ;

assign rem_next  = (digit) ? diff_ext[REM_W -1:0] : rem_shifted ;
assign root_next = ({root[ROOT_W -2:0], digit})                 ;
assign rad_next  = ({rad[WIDTH -3:0], 2'b00})                   ;

assign last_step = (step == CNT_W'(STEPS - 1))                ;
assign step_en   = (i_start | running)                        ;
assign step_next = (i_start) ? CNT_W'(0) : (step + CNT_W'(1)) ;

prim_register #(.WIDTH(CNT_W)) u_step_reg (
    .i_clk  (i_clk     ),
    .i_rstn (i_rstn    ),
    .i_en   (step_en   ),
    .i_d    (step_next ),
    .o_q    (step      )
);

prim_register #(.WIDTH(WIDTH)) u_rad_reg (
    .i_clk  (i_clk                           ),
    .i_rstn (i_rstn                          ),
    .i_en   (step_en                         ),
    .i_d    (i_start ? i_radicand : rad_next ),
    .o_q    (rad                             )
);

prim_register #(.WIDTH(REM_W)) u_rem_reg (
    .i_clk  (i_clk                              ),
    .i_rstn (i_rstn                             ),
    .i_en   (step_en                            ),
    .i_d    (i_start ? {REM_W{1'b0}} : rem_next ),
    .o_q    (rem                                )
);

prim_register #(.WIDTH(ROOT_W)) u_root_reg (
    .i_clk  (i_clk                                ),
    .i_rstn (i_rstn                               ),
    .i_en   (step_en                              ),
    .i_d    (i_start ? {ROOT_W{1'b0}} : root_next ),
    .o_q    (root                                 )
);

logic done_q ;

always_ff @(posedge i_clk, negedge i_rstn) begin : busy_flag
    if      (!i_rstn            ) running <= 1'b0    ;
    else if (i_start            ) running <= 1'b1    ;
    else if (running & last_step) running <= 1'b0    ;
    else                          running <= running ;
end

always_ff @(posedge i_clk, negedge i_rstn) begin : done_pulse
    if      (!i_rstn) done_q <= 1'b0                  ;
    else              done_q <= (running & last_step) ;
end

assign o_root      = (root            ) ;
assign o_remainder = (rem             ) ;
assign o_busy      = (running | done_q) ;
assign o_done      = (done_q          ) ;

endmodule
