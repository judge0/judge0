global _start
section .text
_start:
    mov eax, 1
    mov edi, 1
    mov esi, prefix
    mov edx, 7
    syscall
    xor eax, eax
    xor edi, edi
    mov esi, name
    mov edx, 256
    syscall
    mov edx, eax
    test eax, eax
    jg .write
    mov esi, fallback
    mov edx, 6
.write:
    mov eax, 1
    mov edi, 1
    syscall
    mov eax, 60
    xor edi, edi
    syscall
section .rodata
prefix: db 'hello, '
fallback: db 'world', 10
section .bss
name: resb 256
