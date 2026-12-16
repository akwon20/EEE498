`include "regfile_params.vh"

// the register file - 2 read, 1 write
module regfile
  #(
   parameter WORDS=REG_NUM_WORDS,                  // default number of words
   parameter BITS=REG_NUM_BITS,                   // default number of bits per word
   parameter ADDR_LEFT=$clog2(WORDS)-1, // log base 2 of the number of words
                                        // which is # of bits needed to address
                                        // the memory for read and write
   parameter BYTES=BITS/8               // number of bytes
   )
   (

   output [BITS-1:0] r1_data,          // read value 1
   output [BITS-1:0] r2_data,          // read value 2

   input                clk,           // system clock
   input                rst_,          // system reset
   input                rw_,           // read=1, write=0
   input  [BITS-1:0]    wdata,         // data to write
   input  [ADDR_LEFT:0] waddr,         // write address
   input  [ADDR_LEFT:0] r1_addr,       // read address 1
   input  [ADDR_LEFT:0] r2_addr,       // read address 2
   input  [BYTES-1:0]   byte_en,       // byte enables

   input                jal,           // jump and link signal; take=1, don't=0
   input  [BITS-1:0]    pc_addr        // use to write pc_addr+1 into $ra (address 31)
   );

   localparam [ADDR_LEFT:0] ADDR_ZERO = { ( ADDR_LEFT + 1 ) { 1'b0 } };
   localparam [ADDR_LEFT:0] RA_REG = { ( ADDR_LEFT + 1 ) { 1'b1 } };   // bits 0-4 are 1, marking the address of $ra

   localparam ONE  = { { ( BITS - 1 ) { 1'b0 } }, 1'b1 };

   reg [BITS-1:0] mem[0:WORDS-1]; // default creates 32 32-bit words

   // Modified to enable simultaneous writebacks for pipelines
   // !rw and jal branches are separated to check for and perform both
   always @ ( posedge clk or negedge rst_ )    // Initialize the regfile
   begin
     if ( !rst_ )
     begin
       for ( integer i = 0 ; i < WORDS ; i++ )
         mem[i] <= { BITS { 1'b0 } };
     end
     else
     begin
       if ( !rw_ && ( waddr != ADDR_ZERO ) ) // Check if the address is non-zero before performing the write
       begin
         for ( integer i = 0 ; i < BYTES ; i++ )
           if ( byte_en[i] )
             mem[waddr][i*8 +: 8] <= wdata[i*8 +: 8];
       end

       // Simultaneous JAL; will overwrite $ra if waddr is $ra (mem[31])
       if ( jal )
       begin
         mem[RA_REG] <= pc_addr + ONE;  // $ra (reg 31) gets pc + 2
       end
     end

   end

  // constant reading
  assign r1_data = mem[r1_addr];
  assign r2_data = mem[r2_addr];

endmodule
