    .data
    val1: .word 0x1
    val2: .word 0x2
    val3: .word 0x5
    val4: .word 0x3

    negval1: .word -1   # -1
    negval2: .word -2   # -2

    # .addr
    # addr2: 0x0 .word 0x1, 0x2, 0x3, 0x4, 0x5

    .text   # ALWAYS PUT THIS LAST!!!
    addi $t0, $zero, 0
    jal func
    addi $t0, $t0, 1        # t0 = 1 (Execute and jump afterwards)

    add $zero, $zero, $zero
    add $zero, $zero, $zero

    halt

    func:
    addi, $t1, $zero, 7     # t1 = 7
    jr $ra                  # return to the first add $zero, $zero, $zero
    addi $t0, $zero, 99     # Should be stalled; must never execute
