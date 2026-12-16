// memory and regfile test bench

module top_memory;

   `include "memory_params.vh"
   `include "regfile_params.vh"

   logic [31:0] rdata;
   logic [31:0] r1_data;
   logic [31:0] r2_data;
   logic clk;
   logic [31:0] wdata;
   logic rw_;
   logic reg_rw_;
   logic [31:0] addr;
   logic [4:0] r1_addr;
   logic [4:0] r2_addr;
   logic [3:0] byte_en;

   logic rst_;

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

   // todo: write code here to verify that the memory is running well
   // Check if...
   // it compiles
   // Corner cases are handled (e.g. can't write to address 0 of the
   // regfile)
   initial
   begin
      wait( rst_ == 1'b1 );
      wait( clk == 1'b1 );
      wait( clk == 1'b0 );
      wait( clk == 1'b1 );
      wait( clk == 1'b0 );
      $finish;
   end

   memory #( .BASE_ADDR(MEM_BASE_ADDR),
             .BITS(MEM_NUM_BITS),
             .WORDS(MEM_NUM_WORDS) ) memory (
          .rdata(rdata),
          .clk(clk),
          .wdata(wdata),
          .rw_(rw_),
          .addr(addr),
          .byte_en(byte_en) );

   regfile #( .BITS(REG_NUM_BITS),
              .WORDS(REG_NUM_WORDS) ) regfile (
          .r1_data(r1_data),
          .r2_data(r2_data),
          .clk(clk),
	  .rst_(rst_),
          .wdata(wdata),
          .rw_(reg_rw_),
          .r1_addr(r1_addr),
          .r2_addr(r2_addr),
          .waddr(addr[4:0]),
          .byte_en(byte_en) );

   always @ ( posedge clk or negedge rst_ )
      if ( rst_ == 1'b0 )
      begin
         rw_ <= 1'b1;
         wdata <= 32'h0;
         addr  <= 32'h0;
         byte_en <= 4'h0;

         reg_rw_ <= 1'b1;
         r1_addr <= 32'h0;
         r2_addr <= 32'h0;
      end

endmodule
