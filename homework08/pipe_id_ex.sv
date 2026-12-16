// Stage 3 pipeline
// instruction decode -> execution unit
module pipe_id_ex
   #(
    parameter BITS=32,                          // default number of bits per word
    parameter REG_WORDS=32,                     // default number of words in the regfile
    parameter ADDR_LEFT=$clog2(REG_WORDS)-1,    // log base 2 of the number of words
                                                // which is # of bits needed to address
                                                // the memory for read and write
    parameter OP_BITS=4,                        // bits needed to define operations
    parameter SHIFT_BITS=5                      // bits needed to define shift amount
    )
    (
    output reg                  atomic_s3,
    output reg                  sel_mem_s3,
    output reg                  check_link_s3,
    output reg                  mem_rw_s3,      // TODO: ACTIVE LOW (_)!!!
    output reg                  rw_s3,          // TODO: ACTIVE LOW (_)!!!
    output reg [ADDR_LEFT:0]    waddr_s3,
    output reg                  load_link_s3,   // TODO: ACTIVE LOW (_)!!!
    output reg [BITS-1:0]       r2_data_s3,
    output reg [BITS-1:0]       r1_data_s3,
    output reg                  alu_imm_s3,
    output reg [BITS-1:0]       sign_ext_imm_s3,
    output reg [SHIFT_BITS-1:0] shamt_s3,
    output reg [OP_BITS-1:0]    alu_op_s3,
    output reg [OP_BITS-1:0]    byte_en_s3,
    output reg                  halt_s3,
    output reg [ADDR_LEFT:0]    r1_addr_s3,     // Added for hazard handling
    output reg [ADDR_LEFT:0]    r2_addr_s3,

    input                       clk,            // system clock
    input                       rst_,           // system reset
    input                       atomic,
    input                       sel_mem,
    input                       check_link,
    input                       mem_rw_,
    input                       rw_,
    input [ADDR_LEFT:0]         waddr,
    input                       load_link_,
    input [BITS-1:0]            r2_data,
    input [BITS-1:0]            r1_data,
    input                       alu_imm,
    input [BITS-1:0]            sign_ext_imm,
    input [SHIFT_BITS-1:0]      shamt,
    input [OP_BITS-1:0]         alu_op,
    input [OP_BITS-1:0]         byte_en,
    input                       halt_s2,            // We want our halt instruction to get all the way through the pipeline before we halt execution

    input [ADDR_LEFT:0]         r1_addr,            // Added for hazard handling
    input [ADDR_LEFT:0]         r2_addr,

    input                       r1_fwd_s6,
    input                       r2_fwd_s6,
    input [BITS-1:0]            reg_wdata,

    input                       stall_pipe          // Stall to handle memory hazards
    );

    always @ ( posedge clk or negedge rst_ )
    begin
        atomic_s3 <= 1'b0;
        sel_mem_s3 <= 1'b0;
        check_link_s3 <= 1'b0;
        mem_rw_s3 <= 1'b1;
        rw_s3 <= 1'b1;
        waddr_s3 <= 1'b0;
        load_link_s3 <= 1'b1;
        r2_data_s3 <= 32'b0;
        r1_data_s3 <= 32'b0;
        alu_imm_s3 <= 1'b0;
        sign_ext_imm_s3 <= 1'b0;
        shamt_s3 <= 5'b0;
        alu_op_s3 <= 4'h0;
        byte_en_s3 <= 1'b0;
        halt_s3 <= 1'b0;

        r1_addr_s3 <= 32'b0;
        r2_addr_s3 <= 32'b0;

        if ( rst_ ) // Load values if not being reset (rst_ is at active high (1))
        begin
            // atomic_s3 <= atomic;
            // sel_mem_s3 <= sel_mem;
            // check_link_s3 <= check_link;
            atomic_s3 <= atomic & ~(stall_pipe);
            sel_mem_s3 <= sel_mem & ~(stall_pipe);
            check_link_s3 <= check_link & ~(stall_pipe);

            // mem_rw_s3 <= mem_rw_;
            // rw_s3 <= rw_;
            // waddr_s3 <= waddr;
            // load_link_s3 <= load_link_;
            mem_rw_s3 <= mem_rw_ | stall_pipe;
            rw_s3 <= rw_ | stall_pipe;
            waddr_s3 <= waddr;
            load_link_s3 <= load_link_ | stall_pipe;

            r2_data_s3 <= r2_fwd_s6 ? reg_wdata : r2_data;
            r1_data_s3 <= r1_fwd_s6 ? reg_wdata : r1_data;
            alu_imm_s3 <= alu_imm;
            sign_ext_imm_s3 <= sign_ext_imm;
            shamt_s3 <= shamt;
            alu_op_s3 <= alu_op;
            byte_en_s3 <= byte_en;
            halt_s3 <= halt_s2;

            r1_addr_s3 <= r1_addr;
            r2_addr_s3 <= r2_addr;
        end
    end

endmodule