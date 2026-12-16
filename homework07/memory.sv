`include "memory_params.vh"

// data memory
module memory
  #(
   parameter WORDS=MEM_NUM_WORDS,                // default number of words
   parameter BITS=MEM_NUM_BITS,                   // default number of bits per word
   parameter ADDR_LEFT=$clog2(WORDS)-1, // log base 2 of the number of words
                                        // which is # of bits needed to address
                                        // the memory for read and write
   parameter BYTES=BITS/8,              // number of bytes
   parameter BASE_ADDR=MEM_BASE_ADDR    // base location for this memory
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

   assign valid_addr = (( addr >= BASE_ADDR ) && ( addr < BASE_ADDR + WORDS * BYTES ));

   always @ ( * )
   begin
     next_value = mem[addr[ADDR_LEFT:0]];

     for ( integer i = 0 ; i < BYTES ; i++ )
       if ( byte_en[i] )
         next_value[i*8 +: 8] = wdata[i*8 +: 8];
   end

   always @ ( posedge clk )    // write to the specified address
   begin
     if ( ( rw_ == 1'b0 ) ) // will only execute if you're doing writes (rw_ == 0)
       mem[addr[ADDR_LEFT:0]] <= next_value;
   end

   assign current_value = valid_addr ? mem[addr[ADDR_LEFT:0]] : { BITS { 1'b0 } };
   assign rdata = current_value;  // read value (executed constantly); output 0 if outside the address range

endmodule