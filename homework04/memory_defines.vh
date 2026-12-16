// Create a file called memory_defines.vh.
// In this file, create defines for MEM_BASE_ADDR_DEF, MEM_NUM_WORDS_DEF, and MEM_NUM_BITS_DEF.
// Guard these with MEM_DEFINES. The memory defaults should be 1024 words and 32 bits per word.
// The base address is a hex address and the default should be 0x0000_1000.

`ifndef MEM_DEFINES
`define MEM_DEFINES

`define MEM_BASE_ADDR_DEF 32'h0000_1000
`define MEM_NUM_WORDS_DEF 1024
`define MEM_NUM_BITS_DEF 32

`endif
