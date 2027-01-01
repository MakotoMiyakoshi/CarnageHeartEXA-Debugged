.set noreorder
.text
.global replay
.ent replay
replay:
    addiu $sp,$sp,-1024
    sw $ra,1020($sp)
    sw $s0,1016($sp)
    sw $s1,1012($sp)
    sw $s2,1008($sp)
    sw $s3,1004($sp)
    sw $s6,1000($sp)
    sw $fp,996($sp)
    swc1 $f20,992($sp)
    swc1 $f22,988($sp)
    swc1 $f24,984($sp)
    move $t9,$a0
    move $s1,$a1
    addiu $s2,$a1,48
    addiu $s3,$a1,176
    addiu $s6,$a1,96
    move $fp,$a2
    sw $a3,800($sp)
    jalr $s0,$t9
    mtc1 $zero,$f24
    lwc1 $f24,984($sp)
    lwc1 $f22,988($sp)
    lwc1 $f20,992($sp)
    lw $fp,996($sp)
    lw $s6,1000($sp)
    lw $s3,1004($sp)
    lw $s2,1008($sp)
    lw $s1,1012($sp)
    lw $s0,1016($sp)
    lw $ra,1020($sp)
    jr $ra
    addiu $sp,$sp,1024
.end replay

# a0 = live-block copy, a1 = scaled basis and translation,
# a2 = aggregate bounds, a3 = index of valid part
.global outline
.ent outline
outline:
    addiu $sp,$sp,-192
    sw $ra,188($sp)
    sw $s0,184($sp)
    sw $s3,180($sp)
    sw $s4,176($sp)
    sw $s5,172($sp)
    sw $s7,168($sp)
    move $t9,$a0
    move $s3,$a2
    move $s4,$a3
    addiu $s5,$sp,88
    addiu $s7,$sp,64
    li $t0,0
1:
    addu $t1,$a1,$t0
    lw $t2,0($t1)
    addu $t3,$sp,$t0
    sw $t2,0($t3)
    addiu $t0,$t0,4
    slti $t4,$t0,64
    bnez $t4,1b
    nop
    lui $t0,0xbf00
    lui $t1,0x3f00
    sw $t0,64($sp)
    sw $t0,68($sp)
    sw $t0,72($sp)
    sw $t1,76($sp)
    sw $t1,80($sp)
    jalr $s0,$t9
    sw $t1,84($sp)
    lw $s7,168($sp)
    lw $s5,172($sp)
    lw $s4,176($sp)
    lw $s3,180($sp)
    lw $s0,184($sp)
    lw $ra,188($sp)
    jr $ra
    addiu $sp,$sp,192
.end outline

# Scratch-only entry points. The point helper records the requested
# target as a token so no live battle manager is needed.
.global point_token
point_token:
    sw $a2,0($a1)
    sw $a3,4($a1)
    jr $ra
    lw $v0,16($s2)

.global steering
.ent steering
steering:
    addiu $sp,$sp,-224
    sw $ra,220($sp)
    sw $s0,216($sp)
    sw $s1,212($sp)
    sw $s2,208($sp)
    sw $s3,204($sp)
    sw $s4,200($sp)
    sw $s5,196($sp)
    sw $s6,192($sp)
    sw $s7,188($sp)
    swc1 $f20,184($sp)
    swc1 $f22,180($sp)
    swc1 $f24,176($sp)
    swc1 $f30,172($sp)
    move $s0,$a0
    move $s2,$a1
    move $s6,$a2
    li $s5,1
    lui $s4,1
    addu $s4,$s4,$s0
    lw $s3,12($s2)
    mtc1 $zero,$f0
    jalr $s1,$s6
    move $v0,$zero
    sw $a1,20($s2)
    addiu $t9,$s6,64
    jalr $s1,$t9
    mtc1 $zero,$f0
    lw $t0,0($a1)
    sw $t0,24($s2)
    subu $t0,$a1,$sp
    sw $t0,28($s2)
    subu $t0,$t8,$s0
    sw $t0,32($s2)
    li $t0,0
1:
    addu $t1,$t0,$sp
    lw $t2,0($t1)
    addu $t3,$t0,$s2
    sw $t2,36($t3)
    addiu $t0,$t0,4
    slti $t4,$t0,64
    bnez $t4,1b
    nop
    lwc1 $f30,172($sp)
    lwc1 $f24,176($sp)
    lwc1 $f22,180($sp)
    lwc1 $f20,184($sp)
    lw $s7,188($sp)
    lw $s6,192($sp)
    lw $s5,196($sp)
    lw $s4,200($sp)
    lw $s3,204($sp)
    lw $s2,208($sp)
    lw $s1,212($sp)
    lw $s0,216($sp)
    lw $ra,220($sp)
    jr $ra
    addiu $sp,$sp,224
.end steering
