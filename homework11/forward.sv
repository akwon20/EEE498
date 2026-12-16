// handles forwarding logic to handle hazards
module forward
    #(
    parameter BITS=32,                          // default number of bits per word
    parameter REG_WORDS=32,                     // default number of words in the regfile
    parameter ADDR_LEFT=$clog2(REG_WORDS)-1,    // log base 2 of the number of words
                                                // which is # of bits needed to address
                                                // the memory for read and write
    parameter OP_BITS=4,                        // bits needed to define operations
    parameter SHIFT_BITS=5                      // bits needed to define shift amount
    )
    (
    output logic                        r1_fwd_s4,
    output logic                        r2_fwd_s4,
    output logic                        r1_fwd_s5,
    output logic                        r2_fwd_s5,
    output logic                        stall_pipe,

    output logic                        j_fwd_s4,   // Needed for jr
    output logic                        j_fwd_s5,

    output logic                        b_r1_fwd_s4,    // Needed for branches
    output logic                        b_r2_fwd_s4,
    output logic                        b_r1_fwd_s5,
    output logic                        b_r2_fwd_s5,

    output logic                        r1_fwd_s6,  // Needed to feed pipe_id_ex
    output logic                        r2_fwd_s6,


    input [ADDR_LEFT:0]                 r1_addr_s3,
    input [ADDR_LEFT:0]                 r2_addr_s3,
    input                               rw_s4,      // TODO: ACTIVE LOW (_)!!! For 1-stage hazards
    input [ADDR_LEFT:0]                 waddr_s4,
    input [BITS-1:0]                    alu_out_s4,
    input                               rw_s5,      // TODO: ACTIVE LOW (_)!!! For 2-stage hazards
    input [ADDR_LEFT:0]                 waddr_s5,

    input                               sel_mem_s3,
    input [ADDR_LEFT:0]                 waddr_s3,

    input [ADDR_LEFT:0]                 r1_addr,    // needed for jr hazards
    input [ADDR_LEFT:0]                 r2_addr,
    input                               jreg,
    input                               rw_s3,      // TODO: ACTIVE LOW (_)!!!
    input                               sel_mem_s4,

    input                               breq,       // needed for branch hazards
    input                               brne
    );

    localparam ZERO = { BITS { 1'b0 } };

    logic wb_s3;
    logic wb_s4;
    logic wb_s5_s6;

    logic mem_hazard_stall;
    logic clock_stall_1;
    logic clock_stall_2;

    logic branching;

    // Check if the write address is not $zero
    assign wb_s3 = ( !rw_s3 && ( waddr_s3 != ZERO ) );
    assign wb_s4 = ( !rw_s4 && ( waddr_s4 != ZERO ) );
    assign wb_s5_s6 = ( !rw_s5 && ( waddr_s5 != ZERO ) );

    assign branching = ( brne || breq );

    // 1-stage hazard handling
    // Compare waddr_s4 to read addresses r1_addr_s3 & r2_addr_s3
    // If same AND doing writeback, use alu_out_s4!
    // Do both for r1_data and r2_data
    // DO NOT FORWARD IF WRITING TO $zero!
    assign r1_fwd_s4 = ( wb_s4 && ( waddr_s4 == r1_addr_s3 ) );
    assign r2_fwd_s4 = ( wb_s4 && ( waddr_s4 == r2_addr_s3 ) );

    // 2-stage hazard handling
    // Compare waddr_s5 to read addresses r1_addr_s3 & r2_addr_s3
    // If same AND doing writeback, use reg_wdata!
    // Do both for r1_data and r2_data
    // Note the difference between 1-stage vs. 2-stage hazards!
    // If 1-stage hazard also matches, IT TAKES PRECEDENCE!!!
    assign r1_fwd_s5 = ( wb_s5_s6 && ( waddr_s5 == r1_addr_s3 ) );
    assign r2_fwd_s5 = ( wb_s5_s6 && ( waddr_s5 == r2_addr_s3 ) );

    // 3-stage hazard handling
    // Compare waddr_s5 to r1_addr and r2_addr
    // If same AND doing writeback, use reg_wdata!
    // Do for both r1_data and r2_data!
    // Put values in pipe_id_ex to hold the value being read

    // Feed pipe_id_ex with these
    assign r1_fwd_s6 = ( wb_s5_s6 && ( waddr_s5 == r1_addr ) );
    assign r2_fwd_s6 = ( wb_s5_s6 && ( waddr_s5 == r2_addr ) );

    // When forwarding to r2_data, be careful!
    // DO NOT FORWARD TO ALU IF DOING A STORE!!!
    // If doing a store, the ALU needs rs and the immediate data!
    // Trying to compute the base address + offset
    // But do forward to r2_data_s4!

    // Memory hazard handling (lw, lbu, lhu, ll)
    // Requires combo of stalling and forwarding
    // Stall long enough so that the value can come back around
    // Stall 1 clock if...
    // Stage 3 is a memory read AND stage 2 will use the destination
    // What's common? sel_mem!
    // NOTE: sel_mem == 1 -> rw_ == 0 (note the redundancy)
    // DON'T STALL IF LOAD FROM MEMORY DESTINATION IS $zero!
    assign mem_hazard_stall = ( sel_mem_s3 && ( waddr_s3 != ZERO )
                                     && ( ( waddr_s3 == r1_addr )
                                     || ( waddr_s3 == r2_addr ) ) );

    // Stall for one-clock jump/branch hazards
    assign clock_stall_1 = ( ( jreg || branching )
                                 && wb_s3
                                 && ( ( waddr_s3 == r1_addr )
                                 || ( branching && ( waddr_s3 == r2_addr ) ) ) );

    // Stall for two-clock jump/branch hazards (e.g. jr or branch immediately after lw)
    assign clock_stall_2 = ( ( jreg || branching )
                                 && sel_mem_s4
                                 && ( ( waddr_s4 == r1_addr )
                                 || ( branching && ( waddr_s4 == r2_addr ) ) ) );

    // Jump Hazards forwarding
    assign j_fwd_s4 = ( jreg && wb_s4 && ( waddr_s4 == r1_addr ) );
    assign j_fwd_s5 = ( jreg && wb_s5_s6 && ( waddr_s5 == r1_addr ) );

    // Branch Hazards forwarding
    assign b_r1_fwd_s4 = ( ( brne || breq ) && wb_s4 && ( waddr_s4 == r1_addr ) );
    assign b_r2_fwd_s4 = ( ( brne || breq ) && wb_s4 && ( waddr_s4 == r2_addr ) );
    assign b_r1_fwd_s5 = ( ( brne || breq ) && wb_s5_s6 && ( waddr_s5 == r1_addr ) );
    assign b_r2_fwd_s5 = ( ( brne || breq ) && wb_s5_s6 && ( waddr_s5 == r2_addr ) );

    assign stall_pipe = ( mem_hazard_stall || clock_stall_1 || clock_stall_2 );

endmodule