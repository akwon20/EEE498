// the top level cpu
module cpu6
  #(
    parameter CACHE_ENTRIES=8,  // how many entries in the cache
    parameter CACHE_TAGSZ=32,   // tag bits - entire address
    parameter CACHE_ADDR_LEFT=$clog2(CACHE_ENTRIES)-1,  // log2 of #of entries
    parameter EXCEPT_ADDR = 32'h0000_0104       // exception address for if exception has been asserted
   )
   (
   output logic      halt,      // halt signal to end simulation

   input             clk,  // system clock
   input             rst_  // system reset
   );

   `include "cpu_params.vh"

   logic                       exception;    // the exception signal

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

   logic                       do_mfc0;
   logic                       do_mtc0;

   // Stage 2 pipeline registers (instruction decode)
   reg                         halt_s2;

   // Stage 3 pipeline registers (instruction decode -> execution)
   reg                         atomic_s3;
   reg                         sel_mem_s3;
   reg                         check_link_s3;
   reg                         mem_rw_s3;           // TODO: ACTIVE LOW (_)!!!
   reg                         rw_s3;               // TODO: ACTIVE LOW (_)!!!
   reg [REG_ADDR_LEFT:0]       waddr_s3;
   reg                         load_link_s3;        // TODO: ACTIVE LOW (_)!!!
   reg [BITS-1:0]              r2_data_s3;
   reg [BITS-1:0]              r1_data_s3;
   reg                         alu_imm_s3;
   reg [BITS-1:0]              sign_ext_imm_s3;
   reg [SHIFT_BITS-1:0]        shamt_s3;
   reg [OP_BITS-1:0]           alu_op_s3;
   reg [OP_BITS-1:0]           byte_en_s3;
   reg                         halt_s3;
   reg [REG_ADDR_LEFT:0]       r1_addr_s3;
   reg [REG_ADDR_LEFT:0]       r2_addr_s3;
   logic                       do_mtc0_s3;

   // Stage 4 pipeline registers (execution -> data memory)
   reg [BITS-1:0]              alu_out_s4;
   reg                         atomic_s4;
   reg                         sel_mem_s4;
   reg                         check_link_s4;
   reg                         mem_rw_s4;          // TODO: ACTIVE LOW (_)!!!
   reg                         rw_s4;              // TODO: ACTIVE LOW (_)!!!
   reg [REG_ADDR_LEFT:0]       waddr_s4;
   reg                         load_link_s4;       // TODO: ACTIVE LOW (_)!!!
   reg [BITS-1:0]              r2_data_s4;
   reg [OP_BITS-1:0]           byte_en_s4;
   reg                         halt_s4;
   reg                         r1_fwd_s4;
   reg                         r2_fwd_s4;
   logic                       do_mtc0_s4;


   // Stage 5 pipeline registers (data memory -> writeback)
   reg [BITS-1:0]              alu_out_s5;
   reg                         atomic_s5;
   reg [BITS-1:0]              d_mem_rdata_s5;
   reg                         link_rw_s5;         // TODO: ACTIVE LOW (_)!!!
   reg                         sel_mem_s5;
   reg                         rw_s5;              // TODO: ACTIVE LOW (_)!!!
   reg [REG_ADDR_LEFT:0]       waddr_s5;
   reg [OP_BITS-1:0]           byte_en_s5;
   reg                         halt_s5;            // TODO: halt in CPU module is connected to this!!!
   reg                         r1_fwd_s5;
   reg                         r2_fwd_s5;

   reg                         r1_fwd_s6;
   reg                         r2_fwd_s6;

   logic [BITS-1:0]            r2_data_fwd;
   logic                       stall_pipe;
   logic                       do_mtc0_s5;

   // Signals for control hazards
   reg                         j_fwd_s4;
   reg                         j_fwd_s5;

   reg                         b_r1_fwd_s4;
   reg                         b_r2_fwd_s4;
   reg                         b_r1_fwd_s5;
   reg                         b_r2_fwd_s5;

   logic [BITS-1:0]            j_data_fwd;

   logic [BITS-1:0]            b_r1_data_fwd;
   logic [BITS-1:0]            b_r2_data_fwd;

   // Signals for cache
   logic [BITS-1:0]            cache_data;
   logic                       cache_hit;
   logic                       cache_full;

//    logic [CACHE_TAGSZ-1:0]     check_tag;
   logic                       cache_read;
   logic                       branch_or_jump;

   logic                       cache_write_;
   logic [CACHE_ADDR_LEFT:0]   cache_w_addr;
   logic                       new_valid;

   logic                       cache_stall;
   logic                       stall_cache_or_pipe;
   logic [BITS-1:0]            i_mem_to_reg;

   assign branch_or_jump = ( brne & not_equal)
                             | ( breq & equal )
                             | jmp
                             | jreg;

   assign j_data_fwd = j_fwd_s4 ? alu_out_s4 :
                                    j_fwd_s5 ? reg_wdata : r1_data;

   assign stall_cache_or_pipe = cache_stall | stall_pipe;

   // the program counter
   // which instruction to read from the instruction memory
   // updated .r1_data to choose between reg_wdata and r1_data in case of Stage-5 jump hazards
   // added cache_stall (should only be asserted on miss if not doing branch or jump!)
   // TODO: add exception signal and parameter EXCEPT_ADDR
   pc #(.BITS(BITS), .EXCEPT_ADDR(EXCEPT_ADDR) ) pc (
          .pc_addr(pc_addr), .clk(clk), .addr(addr), .rst_(rst_),
          .jmp(jmp), .load_instr(1'b1), .sign_ext_imm(sign_ext_imm),
          .equal(equal), .not_equal(not_equal), .breq(breq), .brne(brne),
          .jreg(jreg), .r1_data(j_data_fwd), .stall_pipe(stall_cache_or_pipe),
          .exception(exception) );

   // the instruction memory
   // holds the program
   // NOTE: not currently enabling writes to the instruction memory
   memory #( .BASE_ADDR(I_MEM_BASE_ADDR), .BITS(BITS), .WORDS(I_MEM_WORDS) ) i_memory(
       .rdata(i_mem_rdata), .clk(clk), .wdata(32'b0), .rw_(1'b1),
       .addr(pc_addr), .byte_en(4'b0) );

   // TODO: ca_ctrl goes here!
   ca_ctrl #( .CACHE_ENTRIES(CACHE_ENTRIES) ) ca_ctrl(
        .cache_read(cache_read), .cache_write_(cache_write_), .cache_w_addr(cache_w_addr),
        .new_valid(new_valid), .cache_stall(cache_stall),

        .cache_hit(cache_hit), .cache_full(cache_full), .branch_or_jump(branch_or_jump),
        .clk(clk), .rst_(rst_)
   );

   // Always in use: every instruction has to go through the cache to the instr_reg
   // Data: the instruction itself (i_mem_rdata)
   // Output cache_data goes to the instruction register
   // TODO: CAM goes here!
   cam #( .WORDS(CACHE_ENTRIES), .BITS(BITS), .TAG_SZ(CACHE_TAGSZ) ) cam(
        .cache_data(cache_data), .cache_hit(cache_hit), .cache_full(cache_full),

        .check_tag(pc_addr), .read(cache_read), .write_(cache_write_), .w_addr(cache_w_addr),
        .wdata(i_mem_rdata), .new_tag(pc_addr), .new_valid(new_valid),
        .clk(clk), .rst_(rst_)
   );

   assign i_mem_to_reg = cache_hit ? cache_data : i_mem_rdata;

   // the instruction register - includes instruction decode
   // gets instruction to execute and decodes it, telling the rest of the design what to do
   // Updated to add cache_stall; cache_stall should load NOPs to squash
   // TODO: do_mtc0 MUST GO THROUGH THE PIPELINE BEFORE REACHING THE REGFILE!!!
   instr_reg #( .BITS(BITS), .REG_WORDS(REG_WORDS), .OP_BITS(OP_BITS),
                .SHIFT_BITS(SHIFT_BITS), .JMP_LEFT(JMP_LEFT) ) instr_reg (
       .r1_addr(r1_addr), .r2_addr(r2_addr), .waddr(waddr),
       .jal(jal), .jreg(jreg), .exception(exception),
       .shamt(shamt), .alu_op(alu_op), .imm(imm), .addr(addr),
       .rw_(rw_), .sel_mem(sel_mem), .alu_imm(alu_imm),
       .signed_ext(signed_ext), .byte_en(byte_en), .halt_s2(halt_s2),
       .do_mtc0(do_mtc0), .do_mfc0(do_mfc0),
       .clk(clk), .load_instr(1'b1), .mem_rw_(mem_rw_),
       .load_link_(load_link_), .check_link(check_link),
       .atomic(atomic), .jmp(jmp), .breq(breq), .equal(equal),
       .brne(brne), .not_equal(not_equal),
       .mem_data(i_mem_to_reg), .rst_(rst_), .stall_pipe(stall_pipe), .cache_stall(cache_stall) );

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
        else if ( !load_link_s4 )             // set on ll
        begin
            link_valid <= 1'b1;
            link_addr <= alu_out_s4;
        end
        else if ( check_link_s4 )              // clear link_valid on sc
        begin
            link_valid <= 1'b0;
            link_addr <= 32'b0;
        end
        else if ( !mem_rw_s4 && addr_match )    // writing to link address; clear link_valid
        begin
            link_valid <= 1'b0;
            link_addr <= 32'b0;
        end
   end

   assign addr_match = ( link_addr == alu_out_s4 );                   // Check if link address matches

   assign link_rw_ = check_link_s4 & ~( link_valid & addr_match );    // mem_rw_ is 0, sc, link_valid, addresses match
   assign use_mem_rw_ = mem_rw_s4 | link_rw_;

   assign reg_wdata = sel_mem_s5 ? d_mem_rdata_s5 :
                        atomic_s5 ? { {(BITS-1){1'b0}}, (~link_rw_s5) } : alu_out_s5;

   // the register file
   // holds the 32 registers that you can read or write
   // TODO: do_mfc0 goes immediately to the regfile, but do_mtc0 needs to go through pipeline before coming here
   regfile #( .WORDS(REG_WORDS), .BITS(BITS) ) regfile(
       .r1_data(r1_data), .r2_data(r2_data), .clk(clk), .rst_(rst_),
       .rw_(rw_s5), .wdata(reg_wdata), .waddr(waddr_s5),
       .r1_addr(r1_addr), .r2_addr(r2_addr), .byte_en(byte_en_s5),
       .jal(jal), .pc_addr(pc_addr),
       .exception(exception), .do_mfc0(do_mfc0), .do_mtc0(do_mtc0_s5) );

   assign sign_ext_imm = signed_ext ?
                             { {(BITS - IMM_LEFT){imm[IMM_LEFT - 1]}}, imm } :
                             { {(BITS - IMM_LEFT){1'b0}}, imm }; // do sign extension

   // Similar to jreg hazard handling, feed the branching data to the equality module
   assign b_r1_data_fwd = b_r1_fwd_s4 ? alu_out_s4 :
                                       b_r1_fwd_s5 ? reg_wdata : r1_data;
   assign b_r2_data_fwd = b_r2_fwd_s4 ? alu_out_s4 :
                                       b_r2_fwd_s5 ? reg_wdata : r2_data;

   // updated r1_data and r2_data to b_r1_data_fwd and b_r2_data_fwd for branching
   equality #( .BITS(BITS) ) equality(
       .equal(equal), .not_equal(not_equal),
       .r1_data(b_r1_data_fwd), .r2_data(b_r2_data_fwd)
   );

   // Stage 3 pipeline: instruction decode -> execution
   pipe_id_ex #( .BITS(BITS), .REG_WORDS(REG_WORDS),
        .ADDR_LEFT(REG_ADDR_LEFT), .OP_BITS(OP_BITS), .SHIFT_BITS(SHIFT_BITS) ) pipe_id_ex(
        .atomic_s3(atomic_s3), .sel_mem_s3(sel_mem_s3), .check_link_s3(check_link_s3),
        .mem_rw_s3(mem_rw_s3), .rw_s3(rw_s3), .waddr_s3(waddr_s3), .load_link_s3(load_link_s3),
        .r2_data_s3(r2_data_s3), .r1_data_s3(r1_data_s3), .alu_imm_s3(alu_imm_s3),
        .sign_ext_imm_s3(sign_ext_imm_s3), .shamt_s3(shamt_s3), .alu_op_s3(alu_op_s3),
        .byte_en_s3(byte_en_s3), .halt_s3(halt_s3),
        .r1_addr_s3(r1_addr_s3), .r2_addr_s3(r2_addr_s3), .do_mtc0_s3(do_mtc0_s3),

        .clk(clk), .rst_(rst_), .atomic(atomic), .sel_mem(sel_mem), .check_link(check_link),
        .mem_rw_(mem_rw_), .rw_(rw_), .waddr(waddr), .load_link_(load_link_),
        .r2_data(r2_data), .r1_data(r1_data), .alu_imm(alu_imm),
        .sign_ext_imm(sign_ext_imm), .shamt(shamt), .alu_op(alu_op),
        .byte_en(byte_en), .halt_s2(halt_s2),
        .r1_addr(r1_addr), .r2_addr(r2_addr),
        .r1_fwd_s6(r1_fwd_s6), .r2_fwd_s6(r2_fwd_s6), .reg_wdata(reg_wdata),
        .stall_pipe(stall_pipe), .do_mtc0(do_mtc0)
   );

   forward #( .BITS(BITS), .REG_WORDS(REG_WORDS),
            .ADDR_LEFT(REG_ADDR_LEFT), .OP_BITS(OP_BITS), .SHIFT_BITS(SHIFT_BITS) ) forward(

            .r1_fwd_s4(r1_fwd_s4), .r2_fwd_s4(r2_fwd_s4),
            .r1_fwd_s5(r1_fwd_s5), .r2_fwd_s5(r2_fwd_s5),
            .stall_pipe(stall_pipe),
            .j_fwd_s4(j_fwd_s4), .j_fwd_s5(j_fwd_s5),
            .b_r1_fwd_s4(b_r1_fwd_s4), .b_r2_fwd_s4(b_r2_fwd_s4),
            .b_r1_fwd_s5(b_r1_fwd_s5), .b_r2_fwd_s5(b_r2_fwd_s5),
            .r1_fwd_s6(r1_fwd_s6), .r2_fwd_s6(r2_fwd_s6),

            .r1_addr_s3(r1_addr_s3), .r2_addr_s3(r2_addr_s3),
            .rw_s4(rw_s4), .waddr_s4(waddr_s4), .alu_out_s4(alu_out_s4),
            .rw_s5(rw_s5), .waddr_s5(waddr_s5),
            .sel_mem_s3(sel_mem_s3), .waddr_s3(waddr_s3),
            .r1_addr(r1_addr), .r2_addr(r2_addr),
            .jreg(jreg), .rw_s3(rw_s3), .sel_mem_s4(sel_mem_s4),
            .breq(breq), .brne(brne)
            );

   assign r2_data_fwd = r2_fwd_s4 ? alu_out_s4 :
                                    r2_fwd_s5 ? reg_wdata : r2_data_s3;

   assign alu_in_1 = r1_fwd_s4 ? alu_out_s4 :
                                    r1_fwd_s5 ? reg_wdata : r1_data_s3;
   assign alu_in_2 = alu_imm_s3 ? sign_ext_imm_s3 : r2_data_fwd;

   // the alu
   // does the math
   alu #( .NUM_BITS(BITS), .OP_BITS(OP_BITS), .SHIFT_BITS(SHIFT_BITS) ) alu (
       .alu_out(alu_out),
       .data1(alu_in_1), .data2(alu_in_2),
       .alu_op(alu_op_s3), .shamt(shamt_s3) );

   // Stage 4 pipeline: execution -> data memory
   // Updated .r2_data_s3 to take r2_data_fwd to handle r2_data forwarding for store instr
   pipe_ex_mem #( .BITS(BITS), .REG_WORDS(REG_WORDS),
        .ADDR_LEFT(REG_ADDR_LEFT), .OP_BITS(OP_BITS) ) pipe_ex_mem (
        .alu_out_s4(alu_out_s4), .atomic_s4(atomic_s4), .sel_mem_s4(sel_mem_s4), .check_link_s4(check_link_s4),
        .mem_rw_s4(mem_rw_s4), .rw_s4(rw_s4), .waddr_s4(waddr_s4), .load_link_s4(load_link_s4),
        .r2_data_s4(r2_data_s4), .byte_en_s4(byte_en_s4), .halt_s4(halt_s4), .do_mtc0_s4(do_mtc0_s4),

        .clk(clk), .rst_(rst_), .alu_out(alu_out), .atomic_s3(atomic_s3),
        .sel_mem_s3(sel_mem_s3), .check_link_s3(check_link_s3), .mem_rw_s3(mem_rw_s3),
        .rw_s3(rw_s3), .waddr_s3(waddr_s3), .load_link_s3(load_link_s3), .r2_data_s3(r2_data_fwd),
        .byte_en_s3(byte_en_s3), .halt_s3(halt_s3), .do_mtc0_s3(do_mtc0_s3)
    );

   // the data memory
   // the data is stored or read
   // mem_rw_ replaced with use_mem_rw_ due to mem_rw_ needing to be killed should sc fail
   memory #( .BASE_ADDR(D_MEM_BASE_ADDR), .BITS(BITS), .WORDS(D_MEM_WORDS) ) d_memory (
        .rdata(d_mem_rdata), .clk(clk), .wdata(r2_data_s4),
        .rw_(use_mem_rw_), .addr(alu_out_s4), .byte_en(byte_en_s4) );

   // Stage 5 pipeline: data memory -> writeback
   pipe_mem_wb #( .BITS(BITS), .REG_WORDS(REG_WORDS),
            .ADDR_LEFT(REG_ADDR_LEFT), .OP_BITS(OP_BITS) ) pipe_mem_wb (
            .alu_out_s5(alu_out_s5), .atomic_s5(atomic_s5), .d_mem_rdata_s5(d_mem_rdata_s5),
            .link_rw_s5(link_rw_s5), .sel_mem_s5(sel_mem_s5), .rw_s5(rw_s5), .waddr_s5(waddr_s5),
            .byte_en_s5(byte_en_s5), .halt_s5(halt_s5), .do_mtc0_s5(do_mtc0_s5),

            .clk(clk), .rst_(rst_), .alu_out_s4(alu_out_s4), .atomic_s4(atomic_s4), .d_mem_rdata(d_mem_rdata),
            .link_rw_(link_rw_), .sel_mem_s4(sel_mem_s4), .rw_s4(rw_s4), .waddr_s4(waddr_s4),
            .byte_en_s4(byte_en_s4), .halt_s4(halt_s4), .do_mtc0_s4(do_mtc0_s4)
        );

   assign halt = halt_s5;

endmodule
