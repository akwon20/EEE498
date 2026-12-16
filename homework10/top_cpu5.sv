// test bench for the cpu
module top_cpu5();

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

   cpu5 cpu( .halt(halt), .exception(exception), .clk(clk), .rst_(rst_) );

   // View registers for debugging in waveform
   wire [31:0] t0 = cpu.regfile.mem[8];
   wire [31:0] t1 = cpu.regfile.mem[9];
   wire [31:0] t2 = cpu.regfile.mem[10];
   wire [31:0] t3 = cpu.regfile.mem[11];
   wire [31:0] t4 = cpu.regfile.mem[12];
   wire [31:0] t5 = cpu.regfile.mem[13];
   wire [31:0] t6 = cpu.regfile.mem[14];
   wire [31:0] t7 = cpu.regfile.mem[15];

   wire [31:0] s0 = cpu.regfile.mem[16];
   wire [31:0] s1 = cpu.regfile.mem[17];
   wire [31:0] s2 = cpu.regfile.mem[18];
   wire [31:0] s3 = cpu.regfile.mem[19];
   wire [31:0] s4 = cpu.regfile.mem[20];
   wire [31:0] s5 = cpu.regfile.mem[21];
   wire [31:0] s6 = cpu.regfile.mem[22];
   wire [31:0] s7 = cpu.regfile.mem[23];

   wire [31:0] t8 = cpu.regfile.mem[24];
   wire [31:0] t9 = cpu.regfile.mem[25];

   wire [31:0] ra = cpu.regfile.mem[31];

   integer errors = 0;

   integer hit_count = 0;
   integer miss_count = 0;
   integer clear_count = 0;

   task automatic check_reg(input [4:0] index, input [31:0] expected);
     if ( cpu.regfile.mem[index] != expected )
     begin
       $display("FAIL: reg[$%0d] = %h, expected %h", index, cpu.regfile.mem[index], expected);
       errors++;
     end
     else
       $display("OK: reg[$%0d] = %h", index, cpu.regfile.mem[index]);
   endtask

   task automatic check_mem(input [4:0] index, input [31:0] expected);
     if ( cpu.d_memory.mem[index] != expected )
     begin
       $display("FAIL: mem[$%0d] = %h, expected %h", index, cpu.d_memory.mem[index], expected);
       errors++;
     end
     else
       $display("OK: mem[$%0d] = %h", index, cpu.d_memory.mem[index]);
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

   // Debug: count misses and replacements
   always @ ( posedge clk )
   begin
    if ( rst_ && cpu.ca_ctrl.state == 2'h0 && cpu.cache_hit )
    begin
      hit_count++;
    end

    if ( rst_ && cpu.ca_ctrl.state == 2'h0 && cpu.ca_ctrl.miss )
    begin
      miss_count++;                       // one per miss event
    end

    if ( rst_ && cpu.ca_ctrl.state == 2'h2 ) // CLEAR
    begin
      clear_count++;                      // one per clear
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

  final   // dump the regfile and memory to verify things worked
  begin
     for ( integer index = 0 ; index < 32 ; index++ )
     begin
        $display("regfile %d is %h",index,cpu.regfile.mem[index]);
     end

     for ( integer index = 0 ; index < 32 ; index++ )
     begin
        $display("data memory index %d is %h",index,cpu.d_memory.mem[index]);
     end

     check_reg(8, 32'h4000_0000);
     check_reg(9, 32'h1B);
     check_reg(10, 32'h2A);
     check_reg(11, 32'h1C);
     check_reg(2, 32'h20);
     check_reg(3, 32'h45);

     check_mem(4, 32'h20);
     check_mem(5, 32'h45);
     check_mem(6, 32'h20);

     $display("Hit count: %d", hit_count);
     $display("Miss count: %d", miss_count);
     $display("Replacement count: %d", clear_count);

  end

  initial
  begin
   $dumpfile("cpu5_waves.vcd");      // dump the waves to view on your laptop
   $dumpvars(0,top_cpu5);
  end
endmodule
