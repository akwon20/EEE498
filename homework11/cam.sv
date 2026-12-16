// Cache using CAM
module cam
  #(
   parameter WORDS=8,                   // default number of words
   parameter BITS=8,                    // default number of bits per word
   parameter ADDR_LEFT=$clog2(WORDS)-1, // log base 2 of the number of words
                                        // which is # of bits needed to address
                                        // the memory for read and write
   parameter TAG_SZ=8                   // size of the tag
   )
   (

   output logic [BITS-1:0]    cache_data,  // the data
   output logic               cache_hit,   // was in the CAM
   output logic               cache_full,  // CAM is full!

   input  [TAG_SZ-1:0]        check_tag,   // the tag to match
   input                      read,        // read signal

   input                      write_,      // write_ signal
   input  [ADDR_LEFT:0]       w_addr,      // address to write
   input  [BITS-1:0]          wdata,       // data to write
   input  [TAG_SZ-1:0]        new_tag,     // the new tag
   input                      new_valid,   // new valid bit

   input                      clk,         // system clock
   input                      rst_         // system reset
   );

   `include "cam_params.vh"

   logic [BITS-1:0]   data_mem[0:WORDS-1]; // data memory
   logic [TAG_SZ-1:0] tag_mem[0:WORDS-1];  // tag memory
   logic [WORDS-1:0]  val_mem;             // valid memory

   integer index;                       // for the loop
   logic [ADDR_LEFT:0] match_index;     // where we found it
   logic found;                         // did we find it

   integer windex;                      // for the loop
   logic [ADDR_LEFT:0] write_index;     // where we found it
   logic write_found;                   // did we find it

   // Write to the 3 arrays: value, tag, and valid arrays. (It's easiest for them to be separate.)
   always @ ( posedge clk or negedge rst_ )
   begin
     // Debug: display write_ signal
     // $display("write_: %b", write_);

     if ( !rst_ )
     begin
      //  $display("rst_ called");
       val_mem <= { WORDS { 1'b0 } };
       tag_mem <= '{ WORDS { 1'b0 } };
       data_mem <= '{ WORDS { 1'b0 } };
     end
     else if ( !write_ )
     begin
       // Debug: check write address and values to be written
       // $display("w_addr (decimal): %d", w_addr);
       // $display("w_addr (binary): %b", w_addr);
       // $display("new_valid: %b", new_valid);
       // $display("new_tag: %h", new_tag);
       // $display("wdata: %h", wdata);

       if ( write_found && new_valid )
       begin
         val_mem[write_index] <= new_valid;

         for ( windex = 0; windex < TAG_SZ; windex++ )
         begin
           tag_mem[write_index][windex] <= new_tag[windex];
         end

         for ( windex = 0; windex < BITS; windex++ )
         begin
           data_mem[write_index][windex] <= wdata[windex];
         end
       end
       else if ( !new_valid )
       begin
         // clear the entry if not new valid.
         val_mem[w_addr] <= 1'b0;
         tag_mem[w_addr] <= { TAG_SZ { 1'b0 } };
         data_mem[w_addr] <= { BITS { 1'b0 } };
       end

       // Debug: check written arrays
       $display("val_mem: %b", val_mem);
       $display("tag_mem: %p", tag_mem);
       $display("data_mem: %p", data_mem);
     end
   end

   // Find the first available spot to place a new entry.
   // We're only searching here, so this is combinational
   always @ ( * )
   begin
     // Initialize write_found and write_index
     write_found = 1'b0;
     write_index = INDEX[0];

     // Search for the first available entry; stop the search upon found
     for ( windex = 0; windex < WORDS; windex++ )
     begin
       // Debug: display current windex; loop should break on write_found
       // $display("windex: %d", windex);

       if ( val_mem[windex] == 1'b0 )
       begin
         write_index = INDEX[windex];
         write_found = 1'b1;
       end

       if ( write_found )
       begin
         // $display("Empty entry found! Stopping search...");
         break;
       end
     end
   end

   // If write_found == 0, then we can assume that the cache is full; no empty entry can be found
   assign cache_full = ~write_found;

   // Find the entry which matches the currently presented tag so the data can be returned.
   always @ ( * )
   begin
     found = 1'b0; // Not found by default
     match_index = INDEX[0];

     if ( read )
     begin
       // Search for the last match
       for ( index = 0; index < WORDS; index++ )
       begin
         // Debug: display current index
         // $display("index: %d", index);

         if ( val_mem[index] && ( tag_mem[index] == check_tag ) )
         begin
           match_index = INDEX[index];
           found = 1'b1;
         end
       end
     end
   end

   assign cache_data = found ? data_mem[match_index] : { BITS { 1'b0 } };
   assign cache_hit = found;

endmodule
