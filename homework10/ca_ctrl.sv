module ca_ctrl
  #(
   parameter CACHE_ENTRIES = 8,                       // how many entries in the cache
   parameter CACHE_ADDR_LEFT=$clog2(CACHE_ENTRIES)-1  // log base 2 of the number of entries
   )
   (
   output logic cache_read,                           // ok to read from the cache
   output logic cache_write_,                         // write to clear or set an entry
   output logic [CACHE_ADDR_LEFT:0] cache_w_addr,     // address to clear
   output logic new_valid,                            // whether clearing or not
   output logic cache_stall,                          // stall waiting for the cache

   input cache_hit,                                   // cache hit (or miss)
   input cache_full,                                  // cache is full
   input branch_or_jump,                              // branching or jumping
   input clk,                                         // system clock
   input rst_                                         // system reset
   );

   localparam STATE_BITS = 2;
   localparam [STATE_BITS-1:0] IDLE  = 2'h0;          // Idle state
   localparam [STATE_BITS-1:0] LOAD  = 2'h1;          // Load from memory state
   localparam [STATE_BITS-1:0] CLEAR = 2'h2;          // Clear a memory location

   logic [STATE_BITS-1:0] state;                      // current state
   logic [STATE_BITS-1:0] next_state;                 // next state

   // TODO: Your work begins here!

   // Use a simple counter to create a state machine and decide the address to clear
   // Counter should increment every time you clear something
   // Value will be the index to clear if the cache is full
   logic [CACHE_ADDR_LEFT:0] clear_counter;
   logic miss;

   assign miss = ~branch_or_jump & ~cache_hit;

   always_ff @ (posedge clk or negedge rst_)
   begin
     if ( !rst_ )
     begin
       state <= IDLE;
       clear_counter <= { { CACHE_ADDR_LEFT+1 } { 1'b0 } };
     end
     else
     begin
       state <= next_state;

       if ( state == CLEAR )
       begin
         // Reset counter on the final entry; otherwise, increment the counter
         clear_counter <= ( clear_counter >= CACHE_ENTRIES-1 ) ?
                                            { { CACHE_ADDR_LEFT+1 } { 1'b0 } } : clear_counter + 1'b1;
       end
     end
   end

   // Assign the next state
   always @ ( * )
   begin
      next_state = state;

      case ( state )
        IDLE:    begin
                  if ( miss )  // Miss
                  begin
                    // Debug: display cache miss
                    // $display("Cache miss detected!");

                    // Decide whether to clear or load depending on if cache is full
                    next_state = cache_full ? CLEAR : LOAD;
                  end
                  else  // Hit
                  begin
                    next_state = IDLE;
                  end
                 end
        LOAD:    begin
                  // Loading is complete
                  next_state = IDLE;
                 end
        CLEAR:   begin
                  // Make room in cache, then load the next entry
                  next_state = LOAD;
                 end
        default: begin
                  next_state = IDLE;
                 end
       endcase
   end

   always @ ( * )
   begin
     cache_read = 1'b0;
     cache_write_ = 1'b1;
     cache_w_addr = clear_counter;
     new_valid = 1'b0;
     cache_stall = 1'b0;

     case (state)
        IDLE:     begin
                    $display("Cache State: IDLE");
                    cache_stall = miss;     // Stall if a miss is detected (and not branching/jumping)
                    cache_read = 1'b1;
                  end
        LOAD:     begin
                    $display("Cache State: LOAD");
                    cache_stall = 1'b1;
                    cache_write_ = 1'b0;    // Enable write
                    new_valid = 1'b1;       // Valid = 1; set the entry
                  end
        CLEAR:    begin
                    $display("Cache State: CLEAR");
                    cache_stall = 1'b1;
                    cache_write_ = 1'b0;    // Enable write
                    new_valid = 1'b0;       // Valid = 0; clear the entry
                  end
        default:  begin
                   $display("Illegal state detected! Assuming IDLE...");
                   cache_read = 1'b1;
                   cache_stall = miss;      // Stall if a miss is detected
                  end
     endcase
   end

endmodule
