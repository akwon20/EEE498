`include "common.vh"

// quick test bench for initial ALU development
module top_alu ();

   logic  [31:0] data1;
   logic  [31:0] data2;
   logic  [31:0] alu_out;
   logic  [ 3:0] alu_op;
   logic  [ 4:0] shamt;
   logic  [31:0] eq_data1;
   logic  [31:0] eq_data2;
   logic         equal;
   logic         not_equal;

   alu alu( .data1(data1), .data2(data2), .alu_op(alu_op), .shamt(shamt),
            .alu_out(alu_out) );

   equality equality(.equal(equal), .not_equal(not_equal),
	             .r1_data(eq_data1), .r2_data(eq_data2));
   initial
     begin
      $dumpfile("alu_waveform.vcd");
      $dumpvars(0, top_alu);

       data1 = $urandom();
       data2 = $urandom();
       eq_data1 = $urandom();
       eq_data2 = eq_data1;

       alu_op = 0;
       shamt = 0;

       // todo: DO NOT USE SUBTRACTION!!! Figure out how to handle negative values via addition!

       data1 = 10;
       data2 = 5;

       // default: alu_out = 0 on invalid op
       alu_op = -1;
       #5;  // wait for things to settle and check answers
       $display("default: %h", alu_out);

       // Pass data1: alu_out = 10
       alu_op = ALU_PASS1;
       #5;  // wait for things to settle and check answers
       $display("PASS1: %h", alu_out);

       // Pass data2: alu_out = 5
       alu_op = ALU_PASS2;
       #5;  // wait some more and do another test, etc.
       $display("PASS2: %h", alu_out);

       // Addition: 10 + 5 = 15
       alu_op = ALU_ADD;
       #5;  // wait some more and do another test, etc.
       $display("ADD: %h", alu_out);

       // And (fail): 10 != 5
       alu_op = ALU_AND;
       #5;  // wait some more and do another test, etc.
       $display("AND: %h", alu_out);

       // And (success): 5 == 5
       data1 = 5;
       data2 = 5;
       alu_op = ALU_AND;
       #5;  // wait some more and do another test, etc.
       $display("AND: %h", alu_out);

       // Or: 10 || 5
       data1 = 10;
       data2 = 5;
       alu_op = ALU_OR;
       #5;  // wait some more and do another test, etc.
       $display("OR: %h", alu_out);

       // Not Or: ~( 10 && 5 )
       data1 = 10;
       data2 = 5;
       alu_op = ALU_NOR;
       #5;  // wait some more and do another test, etc.
       $display("NOR: %h", alu_out);

       // Subtraction: 10 - 5 = 5
       data1 = 10;
       data2 = 5;
       alu_op = ALU_SUB;
       #5;  // wait some more and do another test, etc.
       $display("SUB: %h", alu_out);

       // Shift left (2): 000101 -> 010100
       data2 = 5;
       shamt = 2;
       alu_op = ALU_SLL;
       #5;  // wait some more and do another test, etc.
       $display("SLL 5 by 2: %h", alu_out);

       // Shift right (2): 000101 -> 000001
       data2 = 5;
       shamt = 2;
       alu_op = ALU_SRL;
       #5;  // wait some more and do another test, etc.
       $display("SRL 5 by 2: %h", alu_out);

       // Less than signed: -10 < 5 = true
       // TODO: TEST CASE FAILS!
       data1 = -10;
       data2 = 5;
       alu_op = ALU_LTS;
       #5;  // wait some more and do another test, etc.
       $display("LTS -10 < 5: %h", alu_out);

       // Less than signed: -10 < -5 = true
       data1 = -10;
       data2 = -5;
       alu_op = ALU_LTS;
       #5;  // wait some more and do another test, etc.
       $display("LTS -10 < -5: %h", alu_out);

       // Less than signed: -5 < -10 = false
       data1 = -5;
       data2 = -10;
       alu_op = ALU_LTS;
       #5;  // wait some more and do another test, etc.
       $display("LTS -5 < -10: %h", alu_out);

       // Less than signed: 5 < 10 = true
       data1 = 5;
       data2 = 10;
       alu_op = ALU_LTS;
       #5;  // wait some more and do another test, etc.
       $display("LTS 5 < 10: %h", alu_out);

       // Less than signed: 10 < 5 = false
       data1 = 10;
       data2 = 5;
       alu_op = ALU_LTS;
       #5;  // wait some more and do another test, etc.
       $display("LTS 10 < 5: %h", alu_out);

       // Less than unsigned: 10 < 5 = false
       data1 = 10;
       data2 = 5;
       alu_op = ALU_LTU;
       #5;  // wait some more and do another test, etc.
       $display("LTU 10 < 5: %h", alu_out);

       // Less than unsigned: 5 < 10 = true
       data1 = 5;
       data2 = 10;
       alu_op = ALU_LTU;
       #5;  // wait some more and do another test, etc.
       $display("LTU: %h", alu_out);

       $finish;
     end
endmodule
