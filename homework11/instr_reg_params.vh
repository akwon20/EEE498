localparam ADD   = 12'h020;
localparam ADDI  = 12'h200;
localparam ADDIU = 12'h240;
localparam ADDU  = 12'h021;
localparam AND   = 12'h024;
localparam ANDI  = 12'h300;
localparam BEQ   = 12'h100;
localparam BNE   = 12'h140;
localparam LW    = 12'h8C0;
localparam NOR   = 12'h027;
localparam OR    = 12'h025;
localparam ORI   = 12'h340;
localparam SLL   = 12'h000;
localparam SRL   = 12'h002;
localparam SW    = 12'hAC0;
localparam SUB   = 12'h022;
localparam SUBU  = 12'h023;
localparam SRA   = 12'h003;
localparam J     = 12'h080;
localparam JAL   = 12'h0C0;
localparam JR    = 12'h008;
localparam LBU   = 12'h900;
localparam LHU   = 12'h940;
localparam LL    = 12'hC00;
localparam LUI   = 12'h3C0;
localparam SB    = 12'hA00;
localparam SC    = 12'hE00;
localparam SH    = 12'hA40;
localparam SLT   = 12'h02A;
localparam SLTI  = 12'h280;
localparam SLTIU = 12'h2C0;
localparam SLTU  = 12'h02B;
localparam HALT  = 12'hFC0;

// Added for Homework11
localparam BREV  = 12'h030;   // R-format
localparam XOR   = 12'h026;   // R-format
localparam XORI  = 12'h380;   // I-format; opcode: 0xE (1110 0000 0000)
localparam ROTR  = 12'h002;   // R-format; rs = 1
localparam BSWP  = 12'h033;   // R-format

localparam MFC0  = 12'h400;   // for MFC0 (R-format; rs = 0) and MTC0 (R-format; rs = 4)