`include "memory_params.vh"

// data memory
module memory
  #(
   parameter WORDS=1024,                // default number of words
   parameter BITS=32,                   // default number of bits per word
   parameter ADDR_LEFT=$clog2(WORDS)-1, // log base 2 of the number of words
                                        // which is # of bits needed to address
                                        // the memory for read and write
   parameter BYTES=BITS/8,              // number of bytes
   parameter BASE_ADDR=32'h1000_0000    // base location for this memory
   )
   (

   output [BITS-1:0]  rdata,  // read data

   input              clk,    // system clock
   input  [BITS-1:0]  wdata,  // data to write
   input              rw_,    // read=1, write=0
   input  [31:0]      addr,   // only uses enough bits to access # of words
   input  [BYTES-1:0] byte_en // byte enables
   );

   reg [BITS-1:0]  mem[0:WORDS-1]; // default creates 1024 32-bit words
   wire [BITS-1:0] current_value;  // value at current address
   reg [BITS-1:0]  next_value;     // value to write after byte enables
   logic           valid_addr;     // in legal address range

   // todo: your work goes here
   // The memory should output 0 on the read bus if the corresponding address is outside its address range.
   // NOTE: we are using WORD addresses, not byte addresses!

   // write to the specified address
   always @ ( posedge clk )
   begin
	   if (rw_ == 1'b0)
		   mem[addr[ADDR_LEFT:0]] <= next_value;
   end

endmodule
