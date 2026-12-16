    .data
    val1: .word 0x1
    val2: .word 0x2
    val3: .word 0x5

    .text   # ALWAYS PUT THIS LAST!!!
    addi $t0, $zero, val1   # T0 = 0 + 1 = 1
    addi $t1, $zero, val2   # T1 = 0 + 2 = 2
    add $t2, $t0, $t1       # T2 = 1 + 2 = 3
    addi $t3, $t2, val3     # T3 = 3 + 5 = 8
    add $t4, $t3, $t2       # T4 = 8 + 3 = 11
    add $v0, $t1, $t2       # V0 = 2 + 3 = 5
    addi $v1, $v0, val3     # V1 = 5 + 5 = 10 (a)

    halt
