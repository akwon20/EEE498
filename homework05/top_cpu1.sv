// test bench for the cpu
module top_cpu1();

   //logic [31:0] rdata;
   logic        halt;
   logic        exception;

   logic         clk;
   logic         rst_;
   logic  [31:0] counter;

   initial // read the array to load the program
   begin   // you need to create these with the assembler - rename if you like
     $readmemh("prog_i.txt",cpu.i_memory.mem); // loading the memory
     $readmemh("prog_d.txt",cpu.d_memory.mem); // loading the memory
     for ( integer ind = 0 ; ind < 5 ; ind++ )
       $display("memory index %d is %h",ind,cpu.i_memory.mem[ind]);

     for ( integer ind = 0 ; ind < 5 ; ind++ )
       $display("data memory index %d is %h",ind,cpu.d_memory.mem[ind]);

     $display("d_memory base = %h", cpu.d_memory.BASE_ADDR);
   end

   cpu1 cpu( .halt(halt), .exception(exception), .clk(clk), .rst_(rst_) );

   integer errors = 0;

   task automatic check_reg(input [4:0] index, input [31:0] expected);
     if ( cpu.regfile.mem[index] != expected )
     begin
       $display("FAIL: reg[$%0d] = %h, expected %h", index, cpu.regfile.mem[index], expected);
       errors++;
     end
     else
       $display("OK: reg[$%0d] = %h", index, cpu.regfile.mem[index]);
   endtask


   initial
   begin
     clk <= 1'b0;
     rst_ <= 1'b0;
     counter <= 32'h0;
     #10 rst_ <= 1'b1;
     while ( 1 )
     begin
        #10 clk <= 1'b1;
        #10 clk <= 1'b0;
     end
   end

   always @ ( * )
   begin
      if ( ( rst_ == 1'b1 ) && ( exception == 1'b1 ) && ( halt == 1'b0 ) )
      	$display("Illegal Instruction @ cycle %d", counter);
   end

   // use counter to prevent runaway simulation!
   always @ ( negedge clk )
   begin
     if ( rst_ == 1'b1 )
       counter <= counter + 1;

     if ( rst_ && halt )
     begin
      if ( exception )
      begin
        $display("FAIL: exception asserted @ HALT");
        errors++;
      end
      else
      begin
        if ( errors == 0 )
          $display("PASS: no illegal instruction @ HALT");
        else
          $display("FAIL: %0d errors", errors);
      end
     end

     if ( counter >= 100 )
       $display("Counter exceeded 100; timing out");

     if ( ( ( counter > 0 ) && ( halt || exception ) ) || ( counter == 100 ) )
       $finish;
   end

  final   // dump the regfile to verify things worked
  begin
     for ( integer index = 0 ; index < 32 ; index++ )
        $display("regfile %d is %h",index,cpu.regfile.mem[index]);

     check_reg(16, 32'h1);            // S0 = 1
     check_reg(17, 32'h2);            // S1 = 2
     check_reg(18, -32'h2);           // S2 = -2
     check_reg(8, 32'h4000_0000);     // T0 = 0x4000_0000
     check_reg(9, 32'h1);             // T1 = mem[0] = 1
     check_reg(10, 32'h2);            // T2 = mem[1] = 2
     check_reg(11, 32'h0);            // T3 = 0
     check_reg(12, -32'h1);           // T4 = -1
     check_reg(13, 32'h3);            // T5 = 3 (beq branch taken)
  end

  initial
  begin
   $dumpfile("cpu1_waves.vcd");      // dump the waves to view on your laptop
   $dumpvars(0,top_cpu1);
  end
endmodule
