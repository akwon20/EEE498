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
   input  [BITS-1:0]    pc_addr,       // use to write pc_addr+1 into $ra (address 31)

   input                exception,
   input                do_mfc0,
   input                do_mtc0
   );

   localparam [ADDR_LEFT:0] CAUSE_ADDR = 13;         // Register $13 (DECIMAL 13!)
   localparam [ADDR_LEFT:0] EPC_ADDR = 14;           // Register $14 (DECIMAL 14!)
   localparam [ADDR_LEFT:0] EXCEPT_CODE = 5'd10;     // Exception code; contains mnemonic RI (reserved instruction)

   localparam [ADDR_LEFT:0] ADDR_ZERO = { ( ADDR_LEFT + 1 ) { 1'b0 } };
   localparam [ADDR_LEFT:0] RA_REG = { ( ADDR_LEFT + 1 ) { 1'b1 } };   // bits 0-4 are 1, marking the address of $ra

   localparam ONE  = { { ( BITS - 1 ) { 1'b0 } }, 1'b1 };
   localparam NEG_ONE = { BITS { 1'b1 } };                  // -1 via two's compliment (0xFFFFFFFF)

   reg [BITS-1:0] mem[0:WORDS-1]; // default creates 32 32-bit words

   // cause register fields
   // [31:7] - Reserved
   // [6:2] - Exception Code
   // [1:0] - Reserved

   // epc holds the address of the instruction that caused the exception

   // New registers $13 and $14 for MFC0, MTC0, and exception handling
   reg [BITS-1:0] cause;
   reg [BITS-1:0] epc;

   // if do_mtc0 is asserted, DO NOT WRITE TO ANY OF THE REGULAR REGISTERS!
   // if do_mtc0 is NOT asserted, do not write to the cause or epc registers!
   // if do_mtc0 is asserted for ANY REGISTER VALUE OTHER THAN $13 or $14, no register is written!
   // if exception asserts, then cause gets assigned the value described above and epc gets the value of pc_addr – 1
   // But DO NOT USE SUBTRACTION! Just add -1.

   // Modified to enable simultaneous writebacks for pipelines
   // !rw and jal branches are separated to check for and perform both
   always @ ( posedge clk or negedge rst_ )    // Initialize the regfile
   begin
     if ( !rst_ )
     begin
       for ( integer i = 0 ; i < WORDS ; i++ )
       begin
         mem[i] <= { BITS { 1'b0 } };
       end

       cause <= { BITS { 1'b0 } };
       epc <= { BITS { 1'b0 } };
     end
     else if ( exception )
     begin
       cause <= { { ( BITS - 6 ) { 1'b0 } }, EXCEPT_CODE, { 2 { 1'b0 } } };
       epc <= pc_addr + NEG_ONE;
     end
     else if ( do_mtc0 )
     begin
       if ( waddr == CAUSE_ADDR )
       begin
         cause <= wdata;
       end
       else if ( waddr == EPC_ADDR )
       begin
         epc <= wdata;
       end
     end
     else
     begin
       // Perform regular write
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
  // if do_mfc0 is asserted, r2_data gets the value from whichever of the two new registers are selected (cause or epc).
  // if do_mfc0 is NOT asserted, r2_data gets the value as it has all along.
  // if do_mfc0 is asserted for ANY REGISTER VALUE OTHER THAN $13 or $14, 32'h0 is read!
  assign r1_data = mem[r1_addr];
  assign r2_data = do_mfc0 ? ( ( r2_addr == CAUSE_ADDR ) ? cause :
                               ( r2_addr == EPC_ADDR ) ? epc : 32'h0 )
                               : mem[r2_addr];

endmodule
