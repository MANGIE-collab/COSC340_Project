# Project 3: Network Header Flag Decoder (x86-64 assembly, AT&T syntax)
# Build: gcc -no-pie -g main.s -o project_asm
#
# Register use (all callee-saved, so they survive printf/scanf/putchar):
#   %rbx = the validated status byte (0..255)
#   %r12 = loop counter / bit index
#   %r13 = flag value (0 or 1) for the current printf
#
# Stack: on entry (after the caller's call) %rsp is 8 mod 16.
# Three pushes (24 bytes) bring it to 0 mod 16, and subq $16 keeps it
# 0 mod 16, so %rsp is 16-byte aligned at every call below.
# The 8-byte input variable lives at (%rsp).

        .section .rodata
prompt:     .string "Enter status byte (0-255): "
fmt_in:     .string "%ld"
msg_bad:    .string "Invalid input: value must be an integer from 0 to 255.\n"
fmt_val:    .string "Status byte = %lu (binary "
fmt_close:  .string ")\n"
fmt_flag:   .string "%s=%lu\n"
fmt_rsvd:   .string "RESERVED=%lu\n"
fmt_alert:  .string "ALERT=%s\n"
s_yes:      .string "YES"
s_no:       .string "NO"
n_link:     .string "LINK_UP"
n_enc:      .string "ENCRYPTED"
n_retx:     .string "RETRANSMIT"
n_err:      .string "ERROR"
n_prio:     .string "PRIORITY"

        .data
        .align 8
names:      .quad n_link, n_enc, n_retx, n_err, n_prio   # name table, 8 bytes each

        .text
        .globl main
        .type main, @function
main:
        pushq   %rbx
        pushq   %r12
        pushq   %r13
        subq    $16, %rsp               # local storage; stack now 16-aligned

        # ---- prompt ----
        leaq    prompt(%rip), %rdi
        xorl    %eax, %eax              # no vector args for variadic call
        call    printf

        # ---- scanf("%ld", &input) ----
        leaq    fmt_in(%rip), %rdi
        movq    %rsp, %rsi              # &input = (%rsp)
        xorl    %eax, %eax
        call    scanf
        cmpl    $1, %eax                # did scanf read exactly one item?
        jne     invalid

        # ---- validation with UNSIGNED compare ----
        # A negative value such as -1 looks like a huge unsigned number,
        # so one "above 255" test rejects both < 0 and > 255.
        movq    (%rsp), %rbx
        cmpq    $255, %rbx
        ja      invalid                 # ja = unsigned "above"

        # ---- print the status byte (decimal, then binary) ----
        leaq    fmt_val(%rip), %rdi
        movq    %rbx, %rsi
        xorl    %eax, %eax
        call    printf

        # Extra credit: 8 binary digits, bit 7 first.
        movq    $7, %r12
bin_loop:
        movq    %rbx, %rax
        movl    %r12d, %ecx
        shrq    %cl, %rax               # shift bit i down to position 0
        andq    $1, %rax                # mask to a single bit
        addl    $'0', %eax              # convert 0/1 to '0'/'1'
        movl    %eax, %edi
        call    putchar
        decq    %r12
        jns     bin_loop                # loop while index >= 0

        leaq    fmt_close(%rip), %rdi
        xorl    %eax, %eax
        call    printf

        # ---- print the five flags: bit i = (value >> i) & 1 ----
        xorl    %r12d, %r12d            # i = 0
flag_loop:
        movq    %rbx, %r13
        movl    %r12d, %ecx
        shrq    %cl, %r13               # shift right by i
        andq    $1, %r13                # keep only bit 0

        leaq    names(%rip), %rax
        movq    (%rax,%r12,8), %rsi     # names[i]: base + i*8
        movq    %r13, %rdx              # flag value
        leaq    fmt_flag(%rip), %rdi
        xorl    %eax, %eax
        call    printf

        incq    %r12
        cmpq    $5, %r12
        jb      flag_loop               # unsigned: repeat while i < 5

        # ---- reserved bits 7..5 shifted down ----
        movq    %rbx, %rsi
        shrq    $5, %rsi
        andq    $7, %rsi
        leaq    fmt_rsvd(%rip), %rdi
        xorl    %eax, %eax
        call    printf

        # ---- alert: ERROR==1 OR LINK_UP==0 ----
        testq   $8, %rbx                # ERROR is bit 3 (mask 0b1000)
        jnz     alert_yes
        testq   $1, %rbx                # LINK_UP is bit 0
        jz      alert_yes               # bit clear -> link down -> alert
        leaq    s_no(%rip), %rsi
        jmp     print_alert
alert_yes:
        leaq    s_yes(%rip), %rsi
print_alert:
        leaq    fmt_alert(%rip), %rdi
        xorl    %eax, %eax
        call    printf

        xorl    %eax, %eax              # return 0
        jmp     done

invalid:
        leaq    msg_bad(%rip), %rdi
        xorl    %eax, %eax
        call    printf
        movl    $1, %eax                # return 1

done:
        addq    $16, %rsp
        popq    %r13
        popq    %r12
        popq    %rbx
        ret
        .size main, .-main

        .section .note.GNU-stack,"",@progbits
