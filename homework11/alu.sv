// the alu module
module alu
  #(
   parameter NUM_BITS=32, // default data width
   parameter OP_BITS=4,   // bits needed to define operations
   parameter SHIFT_BITS=5 // bits needed to define shift amount
   )

   (
   output logic [NUM_BITS-1:0] alu_out,     // alu result

   input logic [NUM_BITS-1:0]   data1,     // two data inputs
   input logic [NUM_BITS-1:0]   data2,
   input logic [OP_BITS-1:0]    alu_op,    // operation to perform
   input logic [SHIFT_BITS-1:0] shamt      // shift amount needed for shifting
   );

   `include "common.vh" // holds the common constant values

   logic [NUM_BITS-1:0] alu_tmp;

   logic pp;  // these indicate the sign of the two arguments, both positive
   logic np;  // data1 is negative and data2 is positive
   logic nn;  // these indicate the sign of the two arguments, both negative

   logic comp_lt;   // data1 is less than data2
   logic lt_neg;    // data1 is less than data2 when both are negative
   logic lt_pos;    // data1 is less than data2 when both are positive

   // If alu_out = 32 bits, output...
   // 0 if not less than, 1 if less than
   // Use LTS for signed, LTU for unsigned
   // Leftmost bits to determine signed or unsigned

   logic data1_left;
   logic data2_left;

   // ALU Instructions added to common.vh:
   // ALU_BREV = 4'hC
   // ALU_XOR = 4'hD
   // ALU_ROTR = 4'hE
   // ALU_BSWP = 4'hF
   always @ (*)
   begin
     case ( alu_op )
       ALU_PASS1:
         // Pass data 1 to the output
         alu_tmp = data1;
       ALU_ADD:
         // Don't worry about overflow or carryover
         alu_tmp = data1 + data2;
       ALU_AND:
         alu_tmp = data1 & data2;
       ALU_OR:
         alu_tmp = ( data1 | data2 );
       ALU_NOR:
         alu_tmp = ~( data1 | data2 );
       ALU_SUB:
         // TODO: DO NOT USE SUBTRACTION OPERATOR!!!
         // Invert the second operand, add 1
         // val1 + ~val2 + ONE(constant);
         alu_tmp = data1 + ~{ data2 } + { 32'b1 };
       ALU_LTS:
        begin
         // Less than signed
         // Output true if satisfied
         // data1 or data2 are negative

         // Check the leftmost bits for signs
         data1_left = data1[NUM_BITS-1];
         data2_left = data2[NUM_BITS-1];

         pp = ( ( data1_left == 32'b0 ) && ( data2_left == 32'b0 ) );
         np = ( ( data1_left == 32'b1 ) && ( data2_left == 32'b0 ) );
         nn = ( ( data1_left == 32'b1 ) && ( data2_left == 32'b1 ) );

         // debug: display pp, np, and nn values
         //  $display("pp: %h", pp);
         //  $display("np: %h", np);
         //  $display("nn: %h", nn);

         if ( nn == 32'b1 )  // both data1 and data2 are negative
          begin
           lt_neg = ( data1 < data2 );
           comp_lt = 32'b0;
           lt_pos = 32'b0;
          end
         else if ( np == 32'b1 ) // data1 is negative while data2 is positive (guaranteed)
          begin
           comp_lt = 32'b1;
           lt_neg = 32'b0;
           lt_pos = 32'b0;
          end
         else if ( pp == 32'b1 ) // both data1 and data2 are positive
          begin
           lt_pos = ( data1 < data2 );
           lt_neg = 32'b0;
           comp_lt = 32'b0;
          end
         else
          begin
           lt_neg = 32'b0;
           comp_lt = 32'b0;
           lt_pos = 32'b0;
          end

         alu_tmp = ( ( lt_neg == 1'b1 ) || ( comp_lt == 1'b1 ) || ( lt_pos == 1'b1 ) ) ? 32'b1 : 32'b0;
        end
       ALU_LTU:
         // Less than unsigned (only 0 or positive)
         // Output true if satisfied
         alu_tmp = ( data1 < data2 ) ? 1'b1 : 1'b0;
       ALU_SLL:
         // Shift left logical (ignore any signs; shift in 0s)
         // Use "<<" - binary shift left
         alu_tmp = data2 << shamt;
       ALU_SRL:
         // Shift right logical (ignore any signs; shift in 0s)
         // Use ">>" - binary shift right
         alu_tmp = data2 >> shamt;
       ALU_PASS2:
         // Pass data2 to the output
         alu_tmp = data2;
       ALU_SRA:
         // Shift right arithmetic
         alu_tmp = { { NUM_BITS { data2[NUM_BITS-1] } }, data2 } >> shamt;
       ALU_BREV:
        begin
          // alu_out[31:0] = data2[0:31]
          // Hint: use for-loop for reversing!
          for ( integer index = 0; index < NUM_BITS; index++ )
          begin
            alu_tmp[index] = data2[( NUM_BITS - 1 ) - index];
          end
        end
       ALU_XOR:
        begin
          // alu_out = data1 ^ data2;
          alu_tmp = ( data1 ^ data2 );
        end
       ALU_ROTR:
        begin
          // Take 32 bits that you want to rotate and duplicate it (results in 64-bit value)
          // Shift right and keep only the right hand 32 bits
          // alu_out = { data2, data2 } >> shamt
          alu_tmp = { data2, data2 } >> shamt;
        end
       ALU_BSWP:
        begin
          // alu_out = { data2[7:0], data2[15:8], data2[23:16], data2[31:24] } >> shamt
          alu_tmp = { data2[7:0], data2[15:8], data2[23:16], data2[31:24] } >> shamt;
        end
       default:
         alu_tmp = 32'b0; // Output 0 by default
     endcase

     if ( $bits(alu_tmp) == 32 )
       alu_out = alu_tmp;
     else
       alu_out = 32'b0;
   end

endmodule
