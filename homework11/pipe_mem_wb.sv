// Stage 5 pipeline
// data memory -> writeback
module pipe_mem_wb
   #(
    parameter BITS=32,                          // default number of bits per word
    parameter REG_WORDS=32,                     // default number of words in the regfile
    parameter ADDR_LEFT=$clog2(REG_WORDS)-1,    // log base 2 of the number of words
                                                // which is # of bits needed to address
                                                // the memory for read and write
    parameter OP_BITS=4                         // bits needed to define operations
    )
    (
    output reg [BITS-1:0]              alu_out_s5,
    output reg                         atomic_s5,
    output reg [BITS-1:0]              d_mem_rdata_s5,
    output reg                         link_rw_s5,         // TODO: ACTIVE LOW (_)!!!
    output reg                         sel_mem_s5,
    output reg                         rw_s5,              // TODO: ACTIVE LOW (_)!!!
    output reg [ADDR_LEFT:0]           waddr_s5,
    output reg [OP_BITS-1:0]           byte_en_s5,
    output reg                         halt_s5,            // TODO: halt in CPU module is connected to this!!!
    output reg                         do_mtc0_s5,

    input                              clk,
    input                              rst_,
    input [BITS-1:0]                   alu_out_s4,
    input                              atomic_s4,
    input [BITS-1:0]                   d_mem_rdata,
    input                              link_rw_,
    input                              sel_mem_s4,
    input                              rw_s4,
    input [ADDR_LEFT:0]                waddr_s4,
    input [OP_BITS-1:0]                byte_en_s4,
    input                              halt_s4,
    input                              do_mtc0_s4
    );

    always @ ( posedge clk or negedge rst_ )
    begin
        alu_out_s5 <= 32'b0;
        atomic_s5 <= 1'b0;
        d_mem_rdata_s5 <= 32'b0;
        link_rw_s5 <= 1'b1;
        sel_mem_s5 <= 1'b0;
        rw_s5 <= 1'b1;
        waddr_s5 <= 32'b0;
        byte_en_s5 <= 1'b0;
        halt_s5 <= 1'b0;
        do_mtc0_s5 <= 1'b0;

        if ( rst_ ) // Load values if not being reset (rst_ is at active high (1))
        begin
            alu_out_s5 <= alu_out_s4;
            atomic_s5 <= atomic_s4;
            d_mem_rdata_s5 <= d_mem_rdata;
            link_rw_s5 <= link_rw_;
            sel_mem_s5 <= sel_mem_s4;
            rw_s5 <= rw_s4;
            waddr_s5 <= waddr_s4;
            byte_en_s5 <= byte_en_s4;
            halt_s5 <= halt_s4;
            do_mtc0_s5 <= do_mtc0_s4;
        end
    end

endmodule