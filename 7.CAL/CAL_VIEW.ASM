; CAL_VIEW.ASM - render monthly calendar (CODE2)
; FAR entry point from CAL_MAIN.ASM.
; Calls CAL_MATH.ASM / CAL_IO.ASM with external NEAR calls.

INCLUDE CAL_MAC.INC

DATA SEGMENT PARA PUBLIC 'DATA'
    EXTRN TWO_SPACES:BYTE, THREE_SPACES:BYTE, WEEK_HEADER:BYTE
    EXTRN MONTH_PTRS:WORD
DATA ENDS

CODE2 SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:CODE2, DS:DATA
    EXTRN GET_INFO:NEAR, PRINT_UINT:NEAR
    EXTRN NEW_LINE:NEAR, PUT_CHAR:NEAR
    PUBLIC SHOW_CALENDAR

; Stack after PUSH BP / MOV BP,SP:
; [BP+0] old BP, [BP+2] return IP, [BP+4] return CS
; [BP+6] year, [BP+8] month
SHOW_CALENDAR PROC FAR
    PUSH BP
    MOV BP, SP
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    CALL NEW_LINE               ; External NEAR (CAL_IO.ASM)
    MOV AX, [BP+6]
    CALL PRINT_UINT              ; External NEAR (CAL_IO.ASM)
    PRINT_TEXT TWO_SPACES        ; Macro expansion

    MOV BX, [BP+8]
    DEC BX
    SHL BX, 1                 ; Word table: 2 bytes per entry
    MOV DX, MONTH_PTRS[BX]
    MOV AH, 09H
    INT 21H
    CALL NEW_LINE

    PRINT_TEXT WEEK_HEADER
    CALL NEW_LINE

    MOV AX, [BP+6]             ; year
    MOV BX, [BP+8]             ; month
    CALL GET_INFO              ; External NEAR (CAL_MATH.ASM)
                                  ; CX = number of days, DX = first weekday
    MOV DI, DX                 ; Current calendar column
    MOV BX, DX                 ; Initial blank cells
INDENT_LOOP:
    CMP BX, 0
    JE DAYS_START
    PRINT_TEXT THREE_SPACES
    DEC BX
    JMP INDENT_LOOP

DAYS_START:
    MOV SI, 1
DAY_LOOP:
    CMP SI, CX
    JA CALENDAR_END
    CMP SI, 10
    JAE TWO_DIGITS
    MOV DL, ' '
    CALL PUT_CHAR
TWO_DIGITS:
    MOV AX, SI
    CALL PRINT_UINT
    MOV DL, ' '
    CALL PUT_CHAR
    INC DI
    CMP DI, 7
    JNE NEXT_DAY
    CALL NEW_LINE
    XOR DI, DI
NEXT_DAY:
    INC SI
    JMP DAY_LOOP

CALENDAR_END:
    CMP DI, 0
    JE NO_LAST_LINE
    CALL NEW_LINE
NO_LAST_LINE:
    CALL NEW_LINE
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    POP AX
    POP BP
    RET 4                       ; FAR RET + discard two word args (CA 04 00)
SHOW_CALENDAR ENDP
CODE2 ENDS
END
