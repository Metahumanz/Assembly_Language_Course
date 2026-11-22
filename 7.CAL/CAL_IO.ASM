; CAL_IO.ASM - character, decimal number and newline output.
; CODE2 is combined with the CODE2 in CAL_VIEW.ASM / CAL_MATH.ASM.

CODE2 SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:CODE2
    PUBLIC PRINT_UINT, PUT_CHAR, NEW_LINE

; Input: AX=unsigned integer. Print decimal text; preserve registers.
PRINT_UINT PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    XOR CX, CX
    MOV BX, 10
DIGIT_SPLIT:
    XOR DX, DX
    DIV BX                       ; AX=quotient, DX=remainder
    PUSH DX                      ; Digits stacked in reverse order
    INC CX
    CMP AX, 0
    JNE DIGIT_SPLIT
DIGIT_PRINT:
    POP DX
    ADD DL, '0'
    CALL PUT_CHAR
    LOOP DIGIT_PRINT
    POP DX
    POP CX
    POP BX
    POP AX
    RET
PRINT_UINT ENDP

; Input: DL=ASCII character.
PUT_CHAR PROC NEAR
    PUSH AX
    MOV AH, 02H
    INT 21H
    POP AX
    RET
PUT_CHAR ENDP

; Output CR + LF.
NEW_LINE PROC NEAR
    PUSH DX
    MOV DL, 13
    CALL PUT_CHAR
    MOV DL, 10
    CALL PUT_CHAR
    POP DX
    RET
NEW_LINE ENDP
CODE2 ENDS
END
