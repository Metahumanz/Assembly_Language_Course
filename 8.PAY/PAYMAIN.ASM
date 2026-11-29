data segment
    db '1975','1976','1977','1978','1979'
    db '1980','1981','1982','1983','1984'
    db '1985','1986','1987','1988','1989'
    db '1990','1991','1992','1993','1994'
    db '1995'

    dd 16,22,382,1356,2390,8000
    dd 16000,24486,50065,97479
    dd 140417,197514,345980,590827
    dd 803530,1183000,1843000
    dd 2759000,3753000,4649000,5937000

    dw 3,7,9,13,28,38,130,220
    dw 476,778,1001,1442,2258,2793
    dw 4037,5635,8226,11542
    dw 14430,15257,17800
data ends

table segment
    db 21 dup('year summ ne ?? ')
table ends

stk segment para stack 'STACK'
    db 256 dup(0)
stk ends

code segment para public 'CODE'
    assume cs:code,ds:data,es:table,ss:stk

    extrn BuildTable:near
    extrn PrintTable:near

start:
    ; Initialize stack
    mov ax,stk
    mov ss,ax
    mov sp,256

    ; Initialize data segment
    mov ax,data
    mov ds,ax

    ; Initialize table segment
    mov ax,table
    mov es,ax

    ; Build and display table
    call BuildTable
    call PrintTable

    ; Return to DOS
    mov ax,4c00h
    int 21h

code ends
end start