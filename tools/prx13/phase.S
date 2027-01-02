.set noreorder
.text
.align 2
.global enter_phase
enter_phase:
    move $a0,$s0
    j snapshot_begin
    li $s4,1
.global leave_phase
leave_phase:
    j snapshot_end
    li $s1,1
