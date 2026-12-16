    .data
    val1: .word 0x1
    val2: .word 0x2
    val3: .word 0xF

    # .addr
    # addr1: 0x1 .word 0x8000_0000,

    .text	# ALWAYS PUT THIS LAST!!!
    addi $t0, $zero, 0x1
    addi $t1, $zero, 0x224
    bswp $t2, $t0
    bswp $t3, $t1

    halt
