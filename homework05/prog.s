    .data
    val1: .word 0x1
    val2: .word 0x2
    val3: .word 0x5
    val4: .word 0x3

    negval1: .word -2   # -2

    .addr
    addr1: 0x0 .word 0x1, 0x2
    # offset into the memory, but what is the actual address?
    # S0 does not have 0x1000 in it!
    # You need 0 + 1000 to load into t1

    .text   # ALWAYS PUT THIS LAST!!!
    addi $s0, $zero, val1           # S0 = 1
    addi $s1, $zero, val2           # S1 = 2
    addi $s2, $zero, negval1        # S2 = -2
    addi $t0, $zero, 0x4000         # T0 = 0x4000
    sll $t0, $t0, 16                # T0 = 0x4000_0000
    lw $t1, 0($t0)                  # T1 = mem[0] = 1
    lw $t2, 1($t0)                  # T2 = mem[1] = 2
    sra $t3, $t2, 2                 # T3 = 0
    sra $t4, $s2, 2                 # T4 = -1

    beq $t1, $s0, beq_case          # taken (T1 = S0 (1 = 1))
    addi $t5, $zero, val3           # T5 = 5 (skipped)

    beq_case:
    addi $t5, $zero, val4           # T5 = 3
    bne $s0, $s1, finish            # not taken (S0 != S1 (1 != 2))

    finish:

    halt
