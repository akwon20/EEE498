    .data
    val3: .word 0xF

    .addr
    addr1: 0x1 .word 0x4000_0000, 0x1B

    .text	# ALWAYS PUT THIS LAST!!!
    lui $t0, 0x4000         # T0 = 0x4000_0000
    lw $t1, $t0, 0x1        # T1 = M[1] = 0x4000_0000
    lw $t1, $t1, 0x2        # T1 = M[1] = 0x1B
    addiu $t2, $t1, val3    # T2 = T1 + val3 (1B + F = 2A)
    addiu $t3, $t1, 0x1     # T3 = T1 + 1 (1B + 1 = 1C)
    addu $v1, $t2, $t1      # V1 = T2 + T1 (2A + 1B = 45)
    addiu $v0, $t1, 0x5     # V0 = T1 + 5 (1B + 5 = 20)
    sw $t0, $v0, 0x4        # M[4] = 20
    sw $t0, $v1, 0x5        # M[5] = 45
    sw $t0, $v0, 0x6        # M[6] = 20

    halt
