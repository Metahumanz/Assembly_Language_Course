code segment para public 'CODE'
    assume cs:code

    public BuildTable
    public Div32

BuildTable proc near
    push ax
    push bx
    push cx
    push dx
    push si
    push di

    xor si,si
    xor di,di
    xor bx,bx
    mov cx,21

BuildLoop:
    push cx

    ; Copy year (4 bytes)
    mov ax,[si]
    mov es:[di],ax
    mov ax,[si+2]
    mov es:[di+2],ax

    ; Copy income (32 bits)
    mov ax,[si+84]
    mov dx,[si+86]
    mov es:[di+5],ax
    mov es:[di+7],dx

    ; Copy employee count (16 bits)
    mov cx,[bx+168]
    mov es:[di+10],cx

    ; Calculate income per employee
    push bx
    mov bx,cx
    call Div32
    pop bx

    ; Store average income
    mov es:[di+13],ax

    ; Move to next record
    add si,4
    add bx,2
    add di,16

    pop cx
    loop BuildLoop

    pop di
    pop si
    pop dx
    pop cx
    pop bx
    pop ax
    ret

BuildTable endp


; Unsigned 32-bit division
; Input : DX:AX = dividend
;         BX    = divisor (nonzero)
; Output: DX:AX = quotient
;         CX    = remainder

Div32 proc near
    push ax

    ; Divide high word
    mov ax,dx
    xor dx,dx
    div bx

    ; Save high word of quotient
    mov cx,ax

    ; Divide remainder and low word
    pop ax
    div bx

    ; DX = high quotient
    ; CX = final remainder
    xchg cx,dx

    ret
Div32 endp

code ends
end