// program counter
module pc
  #(
   parameter BITS=32,                  // default number of BITS per word
   parameter EXCEPT_ADDR=32'h0000_0104 // default exception address
   )
   (

   output logic [BITS-1:0] pc_addr,      // current instruction address

   input                clk,             // system clock
   input  [BITS-7:0]    addr,            // jump address
   input                rst_,            // system reset
   input                jmp,             // take a jump
   input                load_instr,      // load the next address
   input  [BITS-1:0]    sign_ext_imm,    // branch address
   input                equal,           // values equal for branch
   input                breq,            // doing branch on equal
   input                not_equal,       // values not equal for branch
   input                brne,            // doing branch on not equal
   input                jreg,            // jumping to register value
   input  [BITS-1:0]    r1_data,         // value read from register file for jreg

   input                stall_pipe,      // stalling for load hazards
   input                exception
   );

   localparam ZERO = { BITS { 1'b0 } };
   localparam ONE  = { { ( BITS - 1 ) { 1'b0 } }, 1'b1 };

   // TODO: Your work begins here!!!
   logic [BITS-1:0] p1_addr;
   logic [BITS-1:0] next_addr;
   logic [BITS-1:0] comp_addr;

   logic [BITS-1:0] jmp_addr;
   logic [BITS-1:0] jreg_addr;
   logic [BITS-1:0] breq_addr;
   logic [BITS-1:0] brne_addr;

   // stall_pipe: DO NOT LET pc_addr CHANGE UNTIL THE VALUE BECOMES AVAILABLE!!!
   always @ ( * )
   begin
      p1_addr = pc_addr + ONE; // Next address is always computed.

      comp_addr = ( !( breq && equal ) &&
                  !( brne && not_equal ) &&
                  !jreg &&
                  !jmp ) ? p1_addr : ZERO; // Check if the instr will be branched or jumped; otherwise compute next address

      //  $display("p1_addr: %h", p1_addr);
      //  $display("comp_addr: %h", comp_addr);

      breq_addr = ( breq && equal ) ? pc_addr + sign_ext_imm : ZERO;
      //  $display("breq_addr: %h", breq_addr);
      brne_addr = ( brne && not_equal ) ? pc_addr + sign_ext_imm : ZERO;
      //  $display("brne_addr: %h", brne_addr);
      jreg_addr = ( jreg ) ? r1_data : ZERO;
      //  $display("jreg_addr: %h", jreg_addr);
      jmp_addr = ( jmp ) ? { pc_addr[BITS-1:BITS-4], 2'b00, addr } : ZERO;
      //  $display("jmp_addr: %h", jmp_addr);

      next_addr = breq_addr
                | brne_addr
                | jreg_addr
                | jmp_addr
                | comp_addr ;
   end

   // Attempt to correct latch
   // Update: checking if exception is asserted
   always @ ( posedge clk or negedge rst_ )
   begin
     if ( !rst_ )
      begin
       pc_addr <= ZERO;
      end
     else if ( exception )
      begin
       pc_addr <= EXCEPT_ADDR;
      end
     else
       if ( !stall_pipe )   // keep pc_addr the same if stall_pipe is called
       begin
        pc_addr <= next_addr;
       end
   end

endmodule
