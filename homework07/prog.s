    .data
    val1: .word 0x1
    val2: .word 0x2
    val3: .word 0x5
    val4: .word 0x3

    negval1: .word -1   # -1
    negval2: .word -2   # -2

    .text   # ALWAYS PUT THIS LAST!!!
    addi $t0, $zero, 1			# T0 = 1
    add $zero, $zero, $zero
    add $zero, $zero, $zero
    add $zero, $zero, $zero
    add $zero, $zero, $zero

    addi $t1, $zero, val2			# T1 = 2
    add $zero, $zero, $zero
    add $zero, $zero, $zero
    add $zero, $zero, $zero
    add $zero, $zero, $zero

    add $t2, $t0, $t1			# T2 = T0 + T1 = 1 + 2 = 3
    add $zero, $zero, $zero
    add $zero, $zero, $zero
    add $zero, $zero, $zero
    add $zero, $zero, $zero

    halt
