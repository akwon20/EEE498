// top module for program counter
module top_pc();
   `include "common.vh"

   logic [BITS-1:0] pc_addr;      // current address
   logic            clk;          // system clock
   logic            rst_;         // system reset
   logic [25:0]     addr;         // jump address to program counter
   logic            jmp;          // doing a jump
   logic            load_instr;   // load a new instruction
   logic [BITS-1:0] sign_ext_imm; // immediate data that has been sign extended
   logic            equal;        // values were equal for branches
   logic            breq;         // doing a branch on equal
   logic            not_equal;    // values were not equal for branches
   logic            brne;         // doing o branch o not equal
   logic            jreg;         // jumping to register value
   logic [BITS-1:0] r1_data;      // register file read data 1

   initial
   begin
     clk <= 1'b0;
     rst_ <= 1'b0;

     while ( 1 )
     begin
        #10 clk <= 1'b1;
        #10 clk <= 1'b0;
        rst_ <= 1'b1;
     end
   end

   // the program counter
   // which instruction to read from the instruction memory
   pc pc( .pc_addr(pc_addr), .clk(clk), .addr(addr), .rst_(rst_),
          .jmp(jmp), .load_instr(load_instr), .sign_ext_imm(sign_ext_imm),
          .equal(equal), .not_equal(not_equal), .breq(breq), .brne(brne),
          .jreg(jreg), .r1_data(r1_data) );

   initial
   begin
      load_instr = 1'b1;                // load a new instruction

      addr = { ( BITS - 6 ) { 1'b1 } }; // jump address to program counter
      jmp = 1'b0;                       // doing a jump

      sign_ext_imm = { BITS { 1'b1 } }; // immediate data that has been sign extended
      equal = 1'b0;                     // values were equal for branches
      breq = 1'b0;                      // doing a branch on equal
      not_equal = 1'b0;                 // values were not equal for branches
      brne = 1'b0;                      // doing o branch o not equal

      jreg = 1'b0;                      // jumping to register value
      r1_data = { BITS { 1'b1 } };      // register file read data 1


      // TODO: Use gtkwave to check the waveforms!!!
      $dumpfile("pc_waveform.vcd");
      $dumpvars(0, top_pc);

      wait( rst_ == 1'b1 );

      // Test 1: the "nothing" case
      // expected output: 1
      $display("Test 1: nothing case");

      $display("expected output: 1");
      wait( clk == 1'b1 );
      wait( clk == 1'b0 );
      $display("pc_addr: %h", pc_addr);
      assert ( pc_addr == 32'h1 );

      // expected output: 2
      $display("expected output: 2");
      wait( clk == 1'b1 );
      wait( clk == 1'b0 );
      $display("pc_addr: %h", pc_addr);
      assert ( pc_addr == 32'h2 );

      // Test 2: breq case, taken
      // expected output: 7 since it's N+1+offset
      $display("Test 2: breq case, taken, offset 5");

      $display("expected output: 7");
      sign_ext_imm = 32'h5;   // offset 5
      breq = 1'b1;
      equal = 1'b1;
      wait( clk == 1'b1 );
      wait( clk == 1'b0 );
      $display("pc_addr: %h", pc_addr);
      assert ( pc_addr == 32'h7 );

      // Test 3: breq case, taken w/ negative sign
      // expected output: 1 since N+1-offset
      $display("Test 3: breq case, taken, offset -6");

      $display("expected output: 3");
      sign_ext_imm = 32'hFFFFFFFA;   // offset -6
      breq = 1'b1;
      equal = 1'b1;
      wait( clk == 1'b1 );
      wait( clk == 1'b0 );
      $display("pc_addr: %h", pc_addr);
      assert ( pc_addr == 32'h1 );

      // Test 4: breq case, not taken
      $display("Test 4: breq case, not taken, offset 3");

      $display("expected output: 1");
      sign_ext_imm = 32'h3;   // offset 3
      breq = 1'b1;
      equal = 1'b0;
      wait( clk == 1'b1 );
      wait( clk == 1'b0 );
      $display("pc_addr: %h", pc_addr);
      assert ( pc_addr == 32'h2 );

      // Reset breq
      breq = 1'b0;
      equal = 1'b0;

      // Test 5: not equal case, not taken
      $display("Test 5: brne case, not taken, offset 3");

      $display("expected output: 1");
      sign_ext_imm = 32'h3;   // offset 3
      brne = 1'b1;
      not_equal = 1'b0;
      wait( clk == 1'b1 );
      wait( clk == 1'b0 );
      $display("pc_addr: %h", pc_addr);
      assert ( pc_addr == 32'h3 );

      // Test 6: not equal case, taken
      $display("Test 6: brne case, taken, offset 3");

      $display("expected output: 4");
      sign_ext_imm = 32'h3;   // offset 3
      brne = 1'b1;
      not_equal = 1'b1;
      wait( clk == 1'b1 );
      wait( clk == 1'b0 );
      $display("pc_addr: %h", pc_addr);
      assert ( pc_addr == 32'h6 );

      // Reset brne
      brne = 1'b0;
      not_equal = 1'b0;

      // Test 7: jmp (expected value: 1)
      $display("Test 7: jmp case");

      $display("expected output: 1");
      addr = 26'h000001;
      jmp = 1'b1;
      wait( clk == 1'b1 );
      wait( clk == 1'b0 );
      $display("pc_addr: %h", pc_addr);
      assert ( pc_addr == 32'h1 );

      // Reset jmp
      jmp = 1'b0;

      // Test 8: jre
      $display("Test 8: jre case");

      $display("expected output: 5");
      r1_data = 26'h5;
      jreg = 1'b1;
      wait( clk == 1'b1 );
      wait( clk == 1'b0 );
      $display("pc_addr: %h", pc_addr);
      assert ( pc_addr == 32'h5 );

      // Reset everything
      equal = 1'b0;
      breq = 1'b0;
      not_equal = 1'b0;
      brne = 1'b0;
      jreg = 1'b0;
      jmp = 1'b0;
      r1_data = 26'h0;

      // Test 9: nothing again
      $display("Test 9: nothing case");

      $display("expected output: 6");
      wait( clk == 1'b1 );
      wait( clk == 1'b0 );
      $display("pc_addr: %h", pc_addr);
      assert ( pc_addr == 32'h6 );

      // Rest of the tests...
      wait( clk == 1'b1 );
      wait( clk == 1'b0 );
      $finish;
   end

endmodule
