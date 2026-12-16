// module to check for branch equality
module equality
  #(
   parameter BITS = 32              // bits in words
   )
   (
   output logic equal,
   output logic not_equal,

   input [BITS-1:0] r1_data,
   input [BITS-1:0] r2_data
   );

   assign equal = 1'( r1_data == r2_data );
   assign not_equal = 1'( r1_data != r2_data );

endmodule

