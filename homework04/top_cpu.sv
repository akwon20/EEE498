// test bench for the cpu
module top_cpu();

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
   end

   cpu cpu( .halt(halt), .exception(exception), .clk(clk), .rst_(rst_) );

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
      if ( !exception )
        $display("PASS: no illegal instruction @ HALT");
      else
        $display("FAIL: exception asserted @ HALT");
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
  end

  initial
  begin
   $dumpfile("cpu_waves.vcd");      // dump the waves to view on your laptop
   $dumpvars(0,top_cpu);
  end
endmodule
