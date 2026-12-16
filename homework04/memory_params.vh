// Create a file called memory_params.vh.
// In this file, create localparams for MEM_BASE_ADDR, MEM_NUM_WORDS, and MEM_NUM_BITS.
// Set them equal to the corresponding defines in memory_defines.vh.

// The memory should output 0 on the read bus if the corresponding address is outside
// its address range.

`include "memory_defines.vh"

localparam MEM_BASE_ADDR = `MEM_BASE_ADDR_DEF;
localparam MEM_NUM_WORDS = `MEM_NUM_WORDS_DEF;
localparam MEM_NUM_BITS = `MEM_NUM_BITS_DEF;
