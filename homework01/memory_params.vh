// Create a file called memory_params.vh.
// In this file, create localparams for MEM_BASE_ADDR, MEM_NUM_WORDS, and MEM_NUM_BITS.
// Set them equal to the corresponding defines in memory_defines.vh.

// The memory should output 0 on the read bus if the corresponding address is outside
// its address range.

`include "memory_defines.vh"

localparams MEM_BASE_ADDR = `MEM_BASE_ADDR_DEF;
localparams MEM_NUM_WORDS = `MEM_NUM_WORDS_DEF;
localparams MEM_NUM_BITS = `MEM_NUM_BITS_DEF;
