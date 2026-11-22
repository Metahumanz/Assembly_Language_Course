; CAL_MATH.ASM - weekday/day count and leap-year calculation.
; CODE2 is the same PUBLIC COMBINE segment as CAL_VIEW.ASM.
; Therefore a cross-file CALL GET_INFO is still NEAR.

DATA SEGMENT PARA PUBLIC 'DATA'
    EXTRN MONTH_LENGTHS:BYTE, PRIOR_MONTHS:WORD
DATA ENDS

CODE2 SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:CODE2, DS:DATA
    PUBLIC GET_INFO, IS_LEAP

; Input: AX=year, BX=month.
; Output: CX=days in month; DX=weekday (0=Sunday ... 6=Saturday).
GET_INFO PROC NEAR
    PUSH AX
    PUSH BX
    PUSH SI
    PUSH DI
    PUSH BP
    MOV SI, AX                  ; Save year
    MOV DI, BX                  ; Save month
    DEC BX                      ; Month -> zero-based array index
    XOR CX, CX
    MOV CL, MONTH_LENGTHS[BX]
    MOV AX, SI
    CALL IS_LEAP               ; AL=1 for a leap year
    CMP AL, 0
    JE LENGTH_DONE
    CMP DI, 2
    JNE LENGTH_DONE
    INC CL                      ; February has 29 days
LENGTH_DONE:
    PUSH CX                     ; Save month length temporarily

    ; Gregorian formula for weekday of the first of the month.
    MOV BP, SI
    MOV BX, SI
    DEC BX                      ; year-1
    MOV AX, BX
    XOR DX, DX
    MOV CX, 4
    DIV CX
    ADD BP, AX
    MOV AX, BX
    XOR DX, DX
    MOV CX, 100
    DIV CX
    SUB BP, AX
    MOV AX, BX
    XOR DX, DX
    MOV CX, 400
    DIV CX
    ADD BP, AX

    MOV BX, DI
    DEC BX
    SHL BX, 1                  ; WORD table index
    ADD BP, PRIOR_MONTHS[BX]
    CMP DI, 2
    JBE NO_LEAP_ADJUST
    MOV AX, SI
    CALL IS_LEAP
    CMP AL, 0
    JE NO_LEAP_ADJUST
    INC BP                      ; Leap adjustment after February
NO_LEAP_ADJUST:
    MOV AX, BP
    XOR DX, DX
    MOV BX, 7
    DIV BX                      ; Remainder in DX = weekday
    POP CX                      ; Restore month length
    POP BP
    POP DI
    POP SI
    POP BX
    POP AX
    RET
GET_INFO ENDP

; Input: AX=year. Output: AL=1 (leap), AL=0 (not leap).
IS_LEAP PROC NEAR
    PUSH BX
    PUSH CX
    PUSH DX
    MOV BX, AX
    XOR DX, DX
    MOV CX, 4
    DIV CX
    CMP DX, 0
    JNE NOT_LEAP
    MOV AX, BX
    XOR DX, DX
    MOV CX, 100
    DIV CX
    CMP DX, 0
    JNE LEAP_YEAR
    MOV AX, BX
    XOR DX, DX
    MOV CX, 400
    DIV CX
    CMP DX, 0
    JNE NOT_LEAP
LEAP_YEAR:
    MOV AL, 1
    JMP LEAP_EXIT
NOT_LEAP:
    XOR AL, AL
LEAP_EXIT:
    POP DX
    POP CX
    POP BX
    RET
IS_LEAP ENDP
CODE2 ENDS
END
