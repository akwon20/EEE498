// the top level cpu
module cpu2
   (
   output logic      halt,      // halt signal to end simulation
   output logic      exception, // the exception interupt signal

   input             clk,  // system clock
   input             rst_  // system reset
   );

   `include "cpu_params.vh"

   logic [BITS-1:0]            pc_addr;      // current address
   logic [BITS-1:0]            i_mem_rdata;  // instruction memory read data
   logic [BITS-1:0]            d_mem_rdata;  // data memory read data
   logic [BITS-1:0]            r1_data;      // register file read data 1
   logic [BITS-1:0]            r2_data;      // register file read data 2
   logic [BITS-1:0]            alu_out;      // alu output
   logic [BITS-1:0]            alu_in_1;     // alu input 1
   logic [BITS-1:0]            alu_in_2;     // alu input 2
   logic [REG_ADDR_LEFT:0]     r1_addr;      // register file read addr 1
   logic [REG_ADDR_LEFT:0]     r2_addr;      // register file read addr 2
   logic [REG_ADDR_LEFT:0]     waddr;        // register file write addr
   logic [SHIFT_BITS-1:0]      shamt;        // shift amount
   logic [OP_BITS-1:0]         alu_op;       // alu operation
   logic [IMM_LEFT-1:0]        imm;          // immediate data
   logic [JMP_LEFT:0]          addr;         // jump address to program counter
   logic                       rw_;          // register file read write signal
   logic                       mem_rw_;      // data memory read write signal
   logic                       sel_mem;      // select the output from the memory
   logic                       alu_imm;      // use immediate data for the alu
   logic [BITS-1:0]            reg_wdata;    // data to write to the register file
   logic [BITS-1:0]            sign_ext_imm; // immediate data that has been sign extended
   logic                       signed_ext;   // whether or not to extend the sign bit
   logic [ 3:0]                byte_en;      // byte enables
   logic                       load_link_;   // load the link register
   logic                       check_link;   // check if link register is same as address
   logic                       atomic;       // force value to 0 or 1 for atomic operation
   logic                       jmp;          // doing a jump
   logic                       equal;        // values were equal for branches
   logic                       breq;         // doing a branch on equal
   logic                       not_equal;    // values were not equal for branches
   logic                       brne;         // doing a branch on not equal
   logic                       jal;          // doing a jump and link
   logic                       jreg;         // jumping to an address in a register

   reg [BITS-1:0]              link_addr;           // 32-bit register; keep track of the link address that ll tried to load from
   reg                         link_valid;          // Single bit (1'b1 or 1'b0); check if the link address is valid

   logic                       link_rw_;            // We're trying to do a write to that particular address
   logic                       use_mem_rw_;         // Do a write to the memory; otherwise, kill mem_rw_ if sc is supposed to fail
                                                    // TODO: use mem_rw_ in conjunction with link_rw_ to create use_mem_rw_

   logic                       addr_match;          // Extra logic to check if the link address matches

   // the program counter
   // which instruction to read from the instruction memory
   pc #(.BITS(BITS) ) pc (
          .pc_addr(pc_addr), .clk(clk), .addr(addr), .rst_(rst_),
          .jmp(jmp), .load_instr(1'b1), .sign_ext_imm(sign_ext_imm),
          .equal(equal), .not_equal(not_equal), .breq(breq), .brne(brne),
          .jreg(jreg), .r1_data(r1_data) );

   // the instruction memory
   // holds the program
   // NOTE: not currently enabling writes to the instruction memory
   memory #( .BASE_ADDR(I_MEM_BASE_ADDR), .BITS(BITS), .WORDS(I_MEM_WORDS) ) i_memory(
       .rdata(i_mem_rdata), .clk(clk), .wdata(32'b0), .rw_(1'b1),
       .addr(pc_addr), .byte_en(4'b0) );

   // the instruction register - includes instruction decode
   // gets instruction to execute and decodes it, telling the rest of the design what to do
   instr_reg #( .BITS(BITS), .REG_WORDS(REG_WORDS), .OP_BITS(OP_BITS),
                .SHIFT_BITS(SHIFT_BITS), .JMP_LEFT(JMP_LEFT) ) instr_reg (
       .r1_addr(r1_addr), .r2_addr(r2_addr), .waddr(waddr),
       .jal(jal), .jreg(jreg), .exception(exception),
       .shamt(shamt), .alu_op(alu_op), .imm(imm), .addr(addr),
       .rw_(rw_), .sel_mem(sel_mem), .alu_imm(alu_imm),
       .signed_ext(signed_ext), .byte_en(byte_en), .halt(halt),
       .clk(clk), .load_instr(1'b1), .mem_rw_(mem_rw_),
       .load_link_(load_link_), .check_link(check_link),
       .atomic(atomic), .jmp(jmp), .breq(breq), .equal(equal),
       .brne(brne), .not_equal(not_equal),
       .mem_data(i_mem_rdata), .rst_(rst_) );

   // link_valid
   // set on ll
   // clear on sc
   // clear on write to link address
   // Note: address 0 could still be a valid link address! Doesn't necessarily mean it's invalid!
   always @ ( posedge clk or negedge rst_ )
   begin
        if ( !rst_ )
        begin
            link_valid <= 1'b0;
            link_addr <= 32'b0;
        end
        else if ( !load_link_ )             // set on ll
        begin
            link_valid <= 1'b1;
            link_addr <= alu_out;
        end
        else if ( check_link )              // clear link_valid on sc
        begin
            link_valid <= 1'b0;
            link_addr <= 32'b0;
        end
        else if ( !mem_rw_ && addr_match )    // writing to link address; clear link_valid
        begin
            link_valid <= 1'b0;
            link_addr <= 32'b0;
        end
   end

   // link_rw_, mem_rw_, use_mem_rw_
   /*
   Write to memory (use_mem_rw_ == 0) if and only if:
   mem_rw_ is 0 and not sc
   mem_rw_ is 0, sc, link_valid, address in link address register matches the address we're trying to write to
   Otherwise, kill the write

   link_rw_ = 0 when checking, link_valid, address match
   check_link = 1, link_valid = 1, link_addr = alu_out

   Never use sc without prior matching ll!!!
   Never see checking, valid, and not same!!! (If this combo comes up, something weird is happening; mem_rw_ should be killed in that case)
   */
   assign addr_match = ( link_addr == alu_out );                   // Check if link address matches

   assign link_rw_ = check_link & ~( link_valid & addr_match );    // mem_rw_ is 0, sc, link_valid, addresses match
   assign use_mem_rw_ = mem_rw_ | link_rw_;

   /*
   Select the data to write to the register file:
   From data memory or atomic value (write a 0 or 1) or swapped else from the alu
   Atomic signal is set for sc
   Select 0 or 1 for reg_wdata
   Value: ~link_rw_
   */
   assign reg_wdata = sel_mem ? d_mem_rdata :
                        atomic ? { {(BITS-1){1'b0}}, (~link_rw_) } : alu_out;

   // the register file
   // holds the 32 registers that you can read or write
   regfile #( .WORDS(REG_WORDS), .BITS(BITS) ) regfile(
       .r1_data(r1_data), .r2_data(r2_data), .clk(clk), .rst_(rst_),
       .rw_(rw_), .wdata(reg_wdata), .waddr(waddr),
       .r1_addr(r1_addr), .r2_addr(r2_addr), .byte_en(byte_en),
       .jal(jal), .pc_addr(pc_addr) );

   assign sign_ext_imm = signed_ext ? { {(BITS - IMM_LEFT){imm[IMM_LEFT - 1]}}, imm } : { {(BITS - IMM_LEFT){1'b0}}, imm }; // do sign extension

   equality #( .BITS(BITS) ) equality(
       .equal(equal), .not_equal(not_equal),
       .r1_data(r1_data), .r2_data(r2_data)
   );

   assign alu_in_1 = r1_data;
   assign alu_in_2 = alu_imm ? sign_ext_imm : r2_data;

   // the alu
   // does the math
   alu #( .NUM_BITS(BITS), .OP_BITS(OP_BITS), .SHIFT_BITS(SHIFT_BITS) ) alu (
       .alu_out(alu_out),
       .data1(alu_in_1), .data2(alu_in_2),
       .alu_op(alu_op), .shamt(shamt) );

   // the data memory
   // the data is stored or read
   // mem_rw_ replaced with use_mem_rw_ due to mem_rw_ needing to be killed should sc fail
   memory #( .BASE_ADDR(D_MEM_BASE_ADDR), .BITS(BITS), .WORDS(D_MEM_WORDS) ) d_memory (
        .rdata(d_mem_rdata), .clk(clk), .wdata(r2_data),
        .rw_(use_mem_rw_), .addr(alu_out), .byte_en(byte_en) );

endmodule
