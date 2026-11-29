code segment para public 'CODE'
    assume cs:code

    public PrintTable
    extrn Div32:near

PrintTable proc near
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    xor si,si
    mov cx,21

PrintRow:
    push cx

    ; Print year
    mov cx,4

PrintYear:
    mov dl,es:[si]
    mov ah,02h
    int 21h
    inc si
    loop PrintYear

    sub si,4

    ; Pad first column
    mov cx,12
    call PrintSpaces

    ; Print 32-bit income
    mov ax,es:[si+5]
    mov dx,es:[si+7]
    mov di,16
    call PrintU32

    ; Print employee count
    mov ax,es:[si+10]
    xor dx,dx
    mov di,16
    call PrintU32

    ; Print average income
    mov ax,es:[si+13]
    xor dx,dx
    xor di,di
    call PrintU32

    ; New line
    mov dl,0dh
    mov ah,02h
    int 21h

    mov dl,0ah
    mov ah,02h
    int 21h

    ; Move to next record
    add si,16

    pop cx
    loop PrintRow

    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

PrintTable endp


; Print unsigned 32-bit integer
; DX:AX = number
; DI    = minimum field width

PrintU32 proc near
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    mov bx,10
    xor si,si

ConvertLoop:
    ; Divide by 10
    call Div32

    ; Save remainder
    push cx
    inc si

    ; Check whether quotient is zero
    mov cx,ax
    or cx,dx
    jnz ConvertLoop

    ; Print digits in reverse order
    mov cx,si

DigitLoop:
    pop dx
    add dl,'0'
    mov ah,02h
    int 21h
    loop DigitLoop

    ; Pad the remaining field width
    cmp di,si
    jbe NumberDone

    mov cx,di
    sub cx,si
    call PrintSpaces

NumberDone:
    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

PrintU32 endp


; Print CX spaces

PrintSpaces proc near
    jcxz SpacesDone

SpaceLoop:
    mov dl,' '
    mov ah,02h
    int 21h
    loop SpaceLoop

SpacesDone:
    ret

PrintSpaces endp

code ends
end