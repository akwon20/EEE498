`include "common.vh"               // common constants
`include "instr_reg_params.vh"     // instruction register constants

// instruction register and instruction decode
module instr_reg
  #(
   parameter BITS=32,                   // default number of bits per word
   parameter REG_WORDS=32,              // default number of words in the regfile
   parameter ADDR_LEFT=$clog2(REG_WORDS)-1, // log base 2 of the number of words
                                        // which is # of bits needed to address
                                        // the memory for read and write
   parameter OP_BITS=4,                 // bits needed to define operations
   parameter SHIFT_BITS=5,              // bits needed to define shift amount
   parameter JMP_LEFT=25,               // left bit of the jump target
   parameter IMM_LEFT=BITS/2            // number of bits in immediate field
   )
   (

   output logic [ADDR_LEFT:0]    r1_addr,      // reg file read address 1
   output logic [ADDR_LEFT:0]    r2_addr,      // reg file read address 2
   output logic [ADDR_LEFT:0]    waddr,        // reg file write address
   output logic [SHIFT_BITS-1:0] shamt,        // shift amount for alu
   output logic [OP_BITS-1:0]    alu_op,       // alu operation
   output logic [IMM_LEFT-1:0]   imm,          // use immediate value
   output logic [JMP_LEFT:0]     addr,         // jump address
   output logic                  rw_,          // register file read/write
   output logic                  mem_rw_,      // data memory read/write
   output logic                  sel_mem,      // use data from memory
   output logic                  alu_imm,      // use immediate data for alu
   output logic                  signed_ext,   // do sign extension
   output logic [ 3:0]           byte_en,      // byte enables
   output logic                  halt,         // stop the program
   output logic                  load_link_,   // load link register
   output logic                  check_link,   // check if link register same as addr
   output logic                  atomic,       // atomic operation
   output logic                  jmp,          // jump
   output logic                  breq,         // branch on equal
   output logic                  brne,         // branch on not equal
   output logic                  jal,          // jump and link
   output logic                  jreg,         // jump to register value
   output logic                  exception,    // take exception

   input                   clk,          // system clock
   input                   load_instr,   // if 1 load register
   input  [BITS-1:0]       mem_data,     // instruction from instruction memory
   input                   rst_,         // system reset
   input                   equal,        // alu inputs were equal for branches
   input                   not_equal     // alu inputs were not equal for branches
   );

   localparam CODE_BITS = 6;          // instruction op code bits
   localparam FUNC_BITS = 6;          // instruction function bits
   localparam OP_LEFT = 31;
   localparam RS_LEFT = 25;
   localparam RT_LEFT = 20;
   localparam RD_LEFT = 15;
   localparam SH_LEFT = 10;
   localparam FU_LEFT = 5;
   localparam NUM_REG_BITS = 5;
   localparam OP_RTYPE = 6'h0;
   localparam OP_JTYPE1 = 6'h2;
   localparam OP_JTYPE2 = 6'h3;
   localparam NOP = 32'h0000_0020;             // ADD $0 = $0 + $0

   logic [BITS-1:0]         instr;             // see above!
   logic [CODE_BITS-1:0]    opcode;
   logic [FUNC_BITS-1:0]    funct;
   logic [ADDR_LEFT:0]      rs;
   logic [ADDR_LEFT:0]      rt;
   logic [ADDR_LEFT:0]      rd;
   logic                    rt_is_src;
   logic                    stall;

   logic r_type;
   logic j_type;
   logic i_type;

   always @ ( * )         // here for debugging
     $display("instruction reg is %h",instr);

   // extract more instruction fields
   assign r1_addr = rs;
   assign r2_addr = rt;

   always @ ( posedge clk or negedge rst_ )
   begin
      if ( !rst_ )
         instr <= NOP;
      else if ( load_instr )
         instr <= mem_data;
   end

   // implement each instruction
   always @ ( * )
   begin
      rw_        = 1'b1;       // set default values so each instruction just
      mem_rw_    = 1'b1;       // has to override the values which differ
      alu_op     = ALU_PASS1;
      alu_imm    = 1'b0;
      sel_mem    = 1'b0;
      signed_ext = 1'b0;
      halt       = 1'b0;
      byte_en    = 4'hF;
      load_link_ = 1'b1;
      check_link = 1'b0;
      atomic     = 1'b0;
      jmp        = 1'b0;
      stall      = 1'b0;
      breq       = 1'b0;
      brne       = 1'b0;
      jal        = 1'b0;
      jreg       = 1'b0;
      exception  = 1'b0;

      waddr = 1'b0;

      rt_is_src = 1'b0;

      r_type = 1'b0;
      j_type = 1'b0;
      i_type = 1'b0;

      // TODO: IMPLEMENT THE BELOW CASE STATEMENTS!!!
      // r1_addr and r2_addr MUST BE ASSIGNED OUTSIDE THE CASE STATEMENT!

      opcode = instr[BITS-1:RS_LEFT+1];   // opcode: bits 31-26
      rs = instr[RS_LEFT:RT_LEFT+1];      // rs: bits 25-21
      rt = instr[RT_LEFT:RD_LEFT+1];      // rt: bits 20-16
      rd = instr[RD_LEFT:SH_LEFT+1];      // rd: bits 15-11
      shamt = instr[SH_LEFT:FU_LEFT+1];   // shift amount: bits 10-6
      imm = instr[IMM_LEFT-1:0];          // immediate: bits 15-0

      // Assign bits 5-0 if the opcode is an R-type instruction; else assign 6'h0 for I-type instructions (no funct)
      funct = ( opcode == OP_RTYPE ) ? instr[FU_LEFT:0] : 6'h0;

      // debug: display the bit-sliced instruction
      // $display("opcode: %h", opcode);
      // $display("rs: %h", rs);
      // $display("rt: %h", rt);
      // $display("rd: %h", rd);
      // $display("shamt: %h", shamt);
      // if ( opcode != OP_RTYPE )
      //    $display("imm: %h", imm);
      // $display("funct: %h", funct);

      case ( { opcode, funct } )
         ADD: begin
                  // Add: 0/20hex
                  // rd = rs + rt;
                  $display("ADD called");
                  alu_op = ALU_ADD;
                  rw_ = 1'b0;
                  waddr = rd;
                  rt_is_src = 1'b1;
              end

         ADDI: begin
                  // Add Immediate: 8hex
                  // rt = rs + SignExtImm
                  $display("ADDI called");
                  alu_op = ALU_ADD;
                  alu_imm = 1'b1;
                  signed_ext = 1'b1;
                  rw_ = 1'b0;
                  waddr = rt;
               end

         HALT: begin
                 $display("HALT called");
                 halt = 1'b1;
               end

         default: begin
                     $display("Default case called");
                     exception = 1'b1;
                  end
      endcase
   end

endmodule
