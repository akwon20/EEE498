    .data
    val1: .word 0x1
    val2: .word 0x2
    val3: .word 0x5
    val4: .word 0x3

    negval1: .word -1   # -1
    negval2: .word -2   # -2

    .text   # ALWAYS PUT THIS LAST!!!
    lui  $sp, 0x4000

    addi $t0, $zero, 7
    sw   $t0, 0($sp)
    lw   $t1, 0($sp)
    beq  $t1, $t0, skip     # needs the loaded $t1 in decode
    add  $zero, $zero, $zero
    addi $t4, $zero, 99     # must be skipped

    skip:
    addi $t5, $zero, 1
    halt

    halt
