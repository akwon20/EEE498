// Stage 4 pipeline
// execution unit -> data memory
module pipe_ex_mem
   #(
    parameter BITS=32,                          // default number of bits per word
    parameter REG_WORDS=32,                     // default number of words in the regfile
    parameter ADDR_LEFT=$clog2(REG_WORDS)-1,    // log base 2 of the number of words
                                                // which is # of bits needed to address
                                                // the memory for read and write
    parameter OP_BITS=4                         // bits needed to define operations
    )
    (
    output reg [BITS-1:0]               alu_out_s4,
    output reg                          atomic_s4,
    output reg                          sel_mem_s4,
    output reg                          check_link_s4,
    output reg                          mem_rw_s4,          // TODO: ACTIVE LOW (_)!!!
    output reg                          rw_s4,              // TODO: ACTIVE LOW (_)!!!
    output reg [ADDR_LEFT:0]            waddr_s4,
    output reg                          load_link_s4,       // TODO: ACTIVE LOW (_)!!!
    output reg [BITS-1:0]               r2_data_s4,
    output reg [OP_BITS-1:0]            byte_en_s4,
    output reg                          halt_s4,
    output reg                          do_mtc0_s4,

    input                   clk,
    input                   rst_,
    input [BITS-1:0]        alu_out,
    input                   atomic_s3,
    input                   sel_mem_s3,
    input                   check_link_s3,
    input                   mem_rw_s3,
    input                   rw_s3,
    input [ADDR_LEFT:0]     waddr_s3,
    input                   load_link_s3,
    input [BITS-1:0]        r2_data_s3,
    input [OP_BITS-1:0]     byte_en_s3,
    input                   halt_s3,
    input                   do_mtc0_s3
    );

    always @ ( posedge clk or negedge rst_ )
    begin
        alu_out_s4 <= 32'b0;
        atomic_s4 <= 1'b0;
        sel_mem_s4 <= 1'b0;
        check_link_s4 <= 1'b0;
        mem_rw_s4 <= 1'b1;
        rw_s4 <= 1'b1;
        waddr_s4 <= 1'b0;
        load_link_s4 <= 1'b1;
        r2_data_s4 <= 32'b0;
        byte_en_s4 <= 1'b0;
        halt_s4 <= 1'b0;
        do_mtc0_s4 <= 1'b0;

        if ( rst_ ) // Load values if not being reset (rst_ is at active high (1))
        begin
            alu_out_s4 <= alu_out;
            atomic_s4 <= atomic_s3;
            sel_mem_s4 <= sel_mem_s3;
            check_link_s4 <= check_link_s3;
            mem_rw_s4 <= mem_rw_s3;
            rw_s4 <= rw_s3;
            waddr_s4 <= waddr_s3;
            load_link_s4 <= load_link_s3;
            r2_data_s4 <= r2_data_s3;
            byte_en_s4 <= byte_en_s3;
            halt_s4 <= halt_s3;
            do_mtc0_s4 <= do_mtc0_s3;
        end
    end


endmodule