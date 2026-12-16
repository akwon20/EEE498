`include "common.vh"               // common constants

// instruction register and instruction decode
module instr_reg
  #(
   parameter BITS=32,                // default number of bits per word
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
   output logic                  halt_s2,         // stop the program
   output logic                  load_link_,   // load link register
   output logic                  check_link,   // check if link register same as addr
   output logic                  atomic,       // atomic operation
   output logic                  jmp,          // jump
   output logic                  breq,         // branch on equal
   output logic                  brne,         // branch on not equal
   output logic                  jal,          // jump and link
   output logic                  jreg,         // jump to register value
   output logic                  exception,    // take exception

   output logic                  do_mfc0,      // TODO: goes immediately to the regfile
   output logic                  do_mtc0,      // TODO: goes through the pipelines before reaching the regfile

   input                   clk,          // system clock
   input                   load_instr,   // if 1 load register
   input  [BITS-1:0]       mem_data,     // instruction from instruction memory
   input                   rst_,         // system reset
   input                   equal,        // alu inputs were equal for branches
   input                   not_equal,    // alu inputs were not equal for branches

   input                   stall_pipe,    // stalling for load hazards
   input                   cache_stall   // stalling for cache
   );

   `include "instr_reg_params.vh"     // instruction register constants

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

   localparam OP_SC = 6'h38;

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

   logic is_rotr;         // Check if opcode is ROTR and rs = 1

   logic [ADDR_LEFT:0] waddr_tmp;
   logic [ADDR_LEFT:0] r2_addr_tmp;

   always @ ( * )         // here for debugging
     $display("instruction reg is %h",instr);

   // extract more instruction fields
   assign r1_addr = rs;
   // assign r2_addr = rt;

   // stall_pipe: DO NOT LET instr CHANGE UNTIL THE VALUE BECOMES AVAILABLE!!!
   always @ ( posedge clk or negedge rst_ )
   begin
      if ( !rst_ )
      begin
         instr <= NOP;
      end
      else if ( exception )
      begin
         instr <= NOP;     // Squash the following instructions after the exception
      end
      else if ( !halt_s2 && !stall_pipe )    // DO NOT load anything after halt!
      begin
         if ( cache_stall | stall )
         begin
            // Debug: Display cache_stall or stall (squashing)
            if ( cache_stall )
            begin
               $display("Cache stalled: squashing");
            end
            else if ( stall )
            begin
               $display("Branch/Jump instruction: squashing");
            end

            instr <= NOP;  // Load NOP into the instruction register to squash (NO OTHER INSTRUCTION MUST BE LOADED)
         end
         else if ( load_instr )
         begin
            instr <= mem_data;
         end
      end
      else if ( stall_pipe )
      begin
         $display("Memory or branch/jump hazard detected: stalling");
         // Pause the current instruction until the value is retrieved; this is proper stalling
      end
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
      halt_s2    = 1'b0;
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

      do_mtc0 = 1'b0;
      do_mfc0 = 1'b0;

      r_type = 1'b0;
      j_type = 1'b0;
      i_type = 1'b0;

      r2_addr = 1'b0;

      // r1_addr and r2_addr MUST BE ASSIGNED OUTSIDE THE CASE STATEMENT!

      opcode = instr[BITS-1:RS_LEFT+1];   // opcode: bits 31-26
      rs = instr[RS_LEFT:RT_LEFT+1];      // rs: bits 25-21
      rt = instr[RT_LEFT:RD_LEFT+1];      // rt: bits 20-16
      rd = instr[RD_LEFT:SH_LEFT+1];      // rd: bits 15-11
      shamt = instr[SH_LEFT:FU_LEFT+1];   // shift amount: bits 10-6
      imm = instr[IMM_LEFT-1:0];          // immediate: bits 15-0
      addr = instr[JMP_LEFT:0];          // address: bits 25-0 for J-type instructions

      case ( opcode )
         OP_RTYPE: begin            // R-type (funct bits 5-0: 000000)
                    r_type = 1'b1;
                    funct = instr[FU_LEFT:0];
                   end
         OP_JTYPE1: begin           // J-type (funct bits 5-0: 000010)
                     j_type = 1'b1;
                     funct = 6'h0;
                    end
         OP_JTYPE2: begin           // J-type (funct bits 5-0: 000011)
                     j_type = 1'b1;
                     funct = 6'h0;
                    end
         OP_SC:     begin           // Unique opcode for sc
                     i_type = 1'b1;
                     funct = 6'h0;
                    end
         default: begin             // I-type (funct bits 5-0: everything else as immediates)
                     i_type = 1'b1;
                     funct = 6'h0;
                  end
      endcase

      is_rotr = ( ( opcode == OP_RTYPE ) && ( funct == 6'h02 ) && ( rs == 5'h01 ) );

      // debug: display the bit-sliced instruction
      $display("opcode: %h", opcode);
      $display("rs: %h", rs);
      $display("rt: %h", rt);
      $display("rd: %h", rd);
      $display("shamt: %h", shamt);
      if ( opcode != OP_RTYPE )
         $display("imm: %h", imm);
      $display("funct: %h", funct);

      case ( { is_rotr, opcode, funct } )
         ADD: begin
                  // Add: 0/20hex
                  // Type: R
                  // rd = rs + rt;
                  $display("ADD called");
                  alu_op = ALU_ADD;
                  rw_ = 1'b0;
                  waddr = rd;
                  rt_is_src = 1'b1;
              end

         ADDU: begin
                  // Add Unsigned: 0/21hex
                  // Type: R
                  // rd = rs + rt;
                  $display("ADDU called");
                  alu_op = ALU_ADD;
                  rw_ = 1'b0;
                  waddr = rd;
                  rt_is_src = 1'b1;
              end

         ADDI: begin
                  // Add Immediate: 8hex
                  // Type: I
                  // rt = rs + SignExtImm
                  $display("ADDI called");
                  alu_op = ALU_ADD;
                  alu_imm = 1'b1;
                  signed_ext = 1'b1;
                  rw_ = 1'b0;
                  waddr = rt;
               end

         ADDIU: begin
                  // Add Immediate Unsigned: 9hex
                  // Type: I
                  // rt = rs + SignExtImm
                  $display("ADDIU called");
                  alu_op = ALU_ADD;
                  alu_imm = 1'b1;
                  signed_ext = 1'b1;
                  rw_ = 1'b0;
                  waddr = rt;
               end

         AND: begin
                  // And: 0/24hex
                  // Type: R
                  // rd = rs & rt (true or false)
                  $display("AND called");
                  alu_op = ALU_AND;
                  rw_ = 1'b0;
                  waddr = rd;
                  rt_is_src = 1'b1;
               end

         ANDI: begin
                  // And Immediate: chex
                  // Type: I
                  // rt = rs & ZeroExtImm
                  // NO SIGN EXTENSION
                  $display("ANDI called");
                  alu_op = ALU_AND;
                  alu_imm = 1'b1;
                  signed_ext = 1'b0;
                  rw_ = 1'b0;
                  waddr = rt;
               end

         BEQ:  begin
                  // MUST SUPPRESS FOLLOWING INSTRUCTIONS AFTER THIS!
                  // Branch on equal: 4hex
                  // Type: I
                  // if (rs == rt) PC = PC + 4 + BranchAddr (offset_addr is sign extended)
                  $display("BEQ called");
                  breq = 1'b1;
                  signed_ext = 1'b1;
                  rw_ = 1'b1;
                  rt_is_src = 1'b1;
               end

         BNE:  begin
                  // MUST SUPPRESS FOLLOWING INSTRUCTIONS AFTER THIS!
                  // Branch on not equal: 5hex
                  // Type: I
                  // if (rs != rt) PC = PC + 4 + BranchAddr (offset_addr is sign extended)
                  $display("BNE called");
                  brne = 1'b1;
                  signed_ext = 1'b1;
                  rw_ = 1'b1;
                  rt_is_src = 1'b1;
               end

         J:  begin
                  // MUST SUPPRESS FOLLOWING INSTRUCTIONS AFTER THIS!
                  // Jump: 2hex
                  // Type: J
                  // pc = jump address
                  $display("J called");
                  jmp = 1'b1;
               end

         JAL:  begin
                  // Jump and Link: 3hex
                  // Type: J
                  // R[31] = pc + 8 ; pc = jump address
                  // add pc_addr and jal to the regfile
                  // if jal, mem[RA_REG] <= pc_addr + ONE
                  // PC_ADDR AND JAL MUST BE HANDLED IN THE REGFILE MODULE!!!
                  $display("JAL called");
                  jal = 1'b1;
                  jmp = 1'b1;
                  rw_ = 1'b0; // Write to save the return address in $ra (reg 31)
               end

         JR:  begin
                  // Jump Register: pc = rs
                  // Type: R
                  $display("JR called");
                  jreg = 1'b1;
               end

         LBU:  begin
                  // Load Byte Unsigned: 24hex
                  // Type: I
                  // rt = {24'b0, M[rs + SignExtImm](7:0)}
                  // Use byte_en here!
                  $display("LBU called");
                  alu_op = ALU_ADD;
                  alu_imm = 1'b1;
                  signed_ext = 1'b1;
                  rw_ = 1'b0;
                  sel_mem = 1'b1;      // using mem M[], so make sure write-back comes from memory
                  byte_en = 4'b0001;   // Grab only the first 8 bits (the first byte)
                  waddr = rt;
               end

         LHU:  begin
                  // Load Halfword Unsigned: 25hex
                  // Type: I
                  // rt = {16'b0, M[rs + SignExtImm](15:0)}
                  // Use byte_en here!
                  $display("LHU called");
                  alu_op = ALU_ADD;
                  alu_imm = 1'b1;
                  signed_ext = 1'b1;
                  rw_ = 1'b0;
                  sel_mem = 1'b1;      // using mem M[], so make sure write-back comes from memory
                  byte_en = 4'b0011;   // Grab half of the word (the two right half bytes)
                  waddr = rt;
               end

         LL:  begin
                  // Load Linked: 30hex
                  // Type: I
                  // rt = M[rs + SignExtImm]
                  // Was the memory location written between ll and sc?
                  // Not modified -> store succeeds and rt <= 32'b1;
                  // Modified -> store fails and rt <= 32'b0;
                  $display("LL called");
                  alu_op = ALU_ADD;
                  alu_imm = 1'b1;
                  signed_ext = 1'b1;
                  rw_ = 1'b0;
                  sel_mem = 1'b1;         // using mem M[], so make sure write-back comes from memory
                  waddr = rt;
                  load_link_ = 1'b0;      // Active low (_)
               end

         LUI:  begin
                  // Load Upper Immediate: fhex
                  // Type: I
                  // rt = {imm, 16'b0}
                  // Take a 16-bit imm and load it into the upper half of the word
                  // Reuse SLL logic: use swap signal to set shamt to 16
                  $display("LUI called");
                  alu_op = ALU_SLL;
                  alu_imm = 1'b1;
                  signed_ext = 1'b0;   // No sign extension
                  shamt = 5'd16;       // Shift the immediate 16 bits to the left
                  rw_ = 1'b0;
                  waddr = rt;
               end

         LW:   begin
                  // Load word: 23hex
                  // Type: I
                  // rt = M[rs + SignExtImm]
                  // LOADS FROM MEMORY FIRST; NOT REGISTER!!!
                  $display("LW called");
                  alu_op = ALU_ADD;
                  alu_imm = 1'b1;
                  signed_ext = 1'b1;
                  rw_ = 1'b0;
                  sel_mem = 1'b1;   // using mem M[], so make sure write-back comes from memory
                  waddr = rt;
               end

         NOR: begin
                  // Not or: 0/27hex
                  // Type: R
                  // rd = ~( rs | rt )
                  $display("NOR called");
                  alu_op = ALU_NOR;
                  rw_ = 1'b0;
                  waddr = rd;
                  rt_is_src = 1'b1;
               end

         OR: begin
                  // Or: 0/25hex
                  // Type: R
                  // rd = rs | rt
                  $display("OR called");
                  alu_op = ALU_OR;
                  rw_ = 1'b0;
                  waddr = rd;
                  rt_is_src = 1'b1;
               end

         ORI: begin
                  // Or immediate: dhex
                  // Type: I
                  // rt = rs | ZeroExtImm
                  // NO SIGN EXTENSION
                  $display("ORI called");
                  alu_op = ALU_OR;
                  alu_imm = 1'b1;
                  signed_ext = 1'b0;
                  rw_ = 1'b0;
                  waddr = rt;
               end

         SLL: begin
                  // Shift left logical: 0/00hex
                  // Type: R
                  // rd = rt << shamt
                  $display("SLL called");
                  alu_op = ALU_SLL;
                  rw_ = 1'b0;
                  waddr = rd;
                  rt_is_src = 1'b1;
               end

         SLT: begin
                  // Set Less Than: 0/2ahex
                  // Type: R
                  // rd = rs < rt
                  $display("SLT called");
                  alu_op = ALU_LTS;
                  rw_ = 1'b0;
                  waddr = rd;
                  rt_is_src = 1'b1;
               end

         SLTI: begin
                  // Set Less Than Immediate: ahex
                  // Type: I
                  // rt = rs < SignExtImm
                  $display("SLTI called");
                  alu_op = ALU_LTS;
                  rw_ = 1'b0;
                  alu_imm = 1'b1;
                  signed_ext = 1'b1;
                  waddr = rt;
               end

         SLTIU: begin
                  // Set Less Than Immediate Unsigned: bhex
                  // Type: I
                  // rt = rs < SignExtImm
                  $display("SLTIU called");
                  alu_op = ALU_LTU;
                  rw_ = 1'b0;
                  alu_imm = 1'b1;
                  signed_ext = 1'b1;
                  waddr = rt;
               end

         SLTU: begin
                  // Set Less Than Unsigned: 0/2bhex
                  // Type: R
                  // rd = rs < rt
                  $display("SLTU called");
                  alu_op = ALU_LTU;
                  rw_ = 1'b0;
                  waddr = rd;
                  rt_is_src = 1'b1;
               end

         SRL: begin
                  // Shift right logical: 0/02hex
                  // Type: R
                  // rd = rt >> shamt
                  $display("SRL called");
                  alu_op = ALU_SRL;
                  rw_ = 1'b0;
                  waddr = rd;
                  rt_is_src = 1'b1;
               end

         SB: begin
                  // Store Byte: 28hex
                  // Type: I
                  // M[rs + SignExtImm](7:0) = rt(7:0)
                  $display("SB called");
                  alu_op = ALU_ADD;
                  alu_imm = 1'b1;
                  signed_ext = 1'b1;
                  rw_ = 1'b1;       // Storing to memory; DO NOT WRITE TO REGISTER!
                  mem_rw_ = 1'b0;   // Write data memmory (active low)
                  byte_en = 4'b0001;
                  rt_is_src = 1'b1;
               end

         SC: begin
                  // Store Conditional: 38hex
                  // Type: I
                  // M[rs + SignExtImm] = rt; rt = (atomic) ? 1 : 0
                  // Atomic operation (check if rt is atomic)
                  // rt is the value we want to store!
                  // Indicating which register has the value to store
                  // We will overwrite that register with 0 or 1 depending on whether the store fails to succeeds
                  // TODO: DO NOT USE WITHOUT PRIOR MATCHING LL (LOAD LINK)!!!
                  $display("SC called");
                  alu_op = ALU_ADD;
                  alu_imm = 1'b1;
                  signed_ext = 1'b1;
                  rw_ = 1'b0;          // We're also writing to rt depending on if it's atomic or not (1 or 0)
                  mem_rw_ = 1'b0;      // Write data memmory (active low); note that it will depend on use_mem_rw_!
                  waddr = rt;
                  rt_is_src = 1'b1;    // The source of the value to be stored
                  check_link = 1'b1;   // To be used in conjunction with ll
                  atomic = 1'b1;       // Atomic operation
               end

         SH: begin
                  // Store Halfword: 29hex
                  // Type: I
                  // M[rs + SignExtImm](15:0) = rt(15:0)
                  $display("SH called");
                  alu_op = ALU_ADD;
                  alu_imm = 1'b1;
                  signed_ext = 1'b1;
                  rw_ = 1'b1;       // Storing to memory; DO NOT WRITE TO REGISTER!
                  mem_rw_ = 1'b0;   // Write data memmory (active low)
                  byte_en = 4'b0011;
                  rt_is_src = 1'b1;
               end

         SW: begin
                  // Store word: 2bhex
                  // Type: I
                  // M[rs + SignExtImm] = rt
                  $display("SW called");
                  alu_op = ALU_ADD;
                  alu_imm = 1'b1;
                  signed_ext = 1'b1;
                  rw_ = 1'b1;       // Storing to memory; DO NOT WRITE TO REGISTER!
                  mem_rw_ = 1'b0;   // Write data memmory (active low)
                  rt_is_src = 1'b1;
               end

         SUB: begin
                  // Subtract: 0/22hex
                  // Type: R
                  // rd = rs - rt
                  $display("SUB called");
                  alu_op = ALU_SUB;
                  rw_ = 1'b0;
                  waddr = rd;
                  rt_is_src = 1'b1;
               end

         SUBU: begin
                  // Subtract unsigned: 0/23hex
                  // Type: R
                  // rd = rs - rt
                  $display("SUBU called");
                  alu_op = ALU_SUB;
                  rw_ = 1'b0;
                  waddr = rd;
                  rt_is_src = 1'b1;
               end

         SRA: begin
                  // Shift right arithmetic: 0/3hex
                  // Type: R
                  // rd = rt >> shamt
                  $display("SRA called");
                  alu_op = ALU_SRA;
                  rw_ = 1'b0;
                  waddr = rd;
                  rt_is_src = 1'b1;
               end

         BREV: begin
                  // Bit reverse: 0/30hex
                  // Type: R
                  // R[rd][31:0] = R[rt][0:31] (bits in reverse)
                  $display("BREV called");
                  alu_op = ALU_BREV;
                  rw_ = 1'b0;
                  waddr = rd;
                  rt_is_src = 1'b1;
               end

         XOR:  begin
                  // Exclusive Or: 0/26hex
                  // Type: R
                  // R[rd] = R[rs] ^ R[rt]
                  $display("XOR called");
                  alu_op = ALU_XOR;
                  rw_ = 1'b0;
                  waddr = rd;
                  rt_is_src = 1'b1;
               end

         XORI: begin
                  // Exclusive Or Immediate: Ehex
                  // Type: I
                  // R[rt] = R[rs] ^ ZeroExtImm
                  $display("XORI called");
                  alu_op = ALU_XOR;
                  alu_imm = 1'b1;
                  signed_ext = 1'b0;
                  rw_ = 1'b0;
                  waddr = rt;
               end

         { 1'b1, ROTR }: begin   // Check if we're performing ROTR beforehand
                  // Rotate: 0/2hex
                  // Type: R
                  // rs = 1
                  // R[rd] = { R[rt], R[rt] } >> shamt
                  $display("ROTR called");
                  alu_op = ALU_ROTR;
                  rw_ = 1'b0;
                  waddr = rd;
                  rt_is_src = 1'b1;
               end

         BSWP: begin
                  // Byte Swap: 0/33hex
                  // Type: R
                  // R[rd] = { R[rt][7:0], R[rt][15:8], R[rt][23:16], R[rt][31:24] } >> shamt
                  $display("BSWP called");
                  alu_op = ALU_BSWP;
                  rw_ = 1'b0;
                  waddr = rd;
                  rt_is_src = 1'b1;
               end

         MFC0: begin
                  // Move From Coprocessor Register (CR): 10/0hex (shared with MTC0)
                  // Type: R
                  // rs = 0
                  // MFC0: R[rt] = CR[rd]; rs = 0 (move R[rt] to CR[rd])

                  // Move To Coprocessor Register (CR): 10/0hex (shared with MTC0)
                  // Type: R
                  // rs = 4
                  // MTC0: CR[rd] = R[rt]; rs = 4 (move CR[rd] to R[rt])
                  $display("Checking rs for MFC0 or MTC0...");
                  alu_op = ALU_PASS2;
                  waddr = rd;    // set up for the swap

                  if ( rs == 5'd0 )             // rs = 0: mfc0 rt, rd (moves CR[rd] to R[rt])
                  begin
                     $display("MFC0 called");
                     do_mfc0 = 1'b1;
                     rw_ = 1'b0;
                     rt_is_src = 1'b0;         // Writing to rt, so explicity stated for safety
                  end
                  else if ( rs == 5'd4 )       // rs = 4: mtc0 rt, rd (moves R[rt] to CR[rd])
                  begin
                     $display("MTC0 called");
                     do_mtc0 = 1'b1;
                     rw_ = 1'b1;               // No GPR writing for MTC0
                     rt_is_src = 1'b1;
                  end
                  else
                  begin
                     $display("rs does not match either MFC0 or MTC0!");
                     exception = 1'b1;
                  end
               end

         HALT: begin
                 $display("HALT called");
                 halt_s2 = 1'b1;
               end

         default: begin
                     $display("Default case called; raising exception!");
                     exception = 1'b1;
                  end
      endcase

      r2_addr_tmp = rt;    // To assign to r2_addr as usual
      waddr_tmp = waddr;

      // Perform swap if we're doing mfc0; leave addrs as they are otherwise
      waddr = do_mfc0 ? r2_addr_tmp : waddr_tmp;
      r2_addr = do_mfc0 ? waddr_tmp : r2_addr_tmp;

      if ( ( jmp && !jal ) || jreg || ( breq && equal ) || ( brne && not_equal ) )
      begin
         stall = 1'b1;
      end

   end

endmodule
