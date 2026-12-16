// The register file defaults should be 32 words and 32 bits per word.
// Use the prefix REG instead of MEM.
// NOTE: the regfile does NOT have a base address! The addresses are 5 bits (set via a parameter) and start at 0.

`include "regfile_defines.vh"

localparam REG_NUM_WORDS = `REG_NUM_WORDS_DEF;
localparam REG_NUM_BITS = `REG_NUM_BITS_DEF;
