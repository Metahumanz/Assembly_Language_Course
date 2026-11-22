; CAL_MAIN.ASM - entry, input and validation (CODE1)
; Week 10, Assignment 7: multi-module version of Assignment 6.
; Same-file NEAR: START -> READ_UINT
; Different-segment FAR: START -> SHOW_CALENDAR (in CAL_VIEW.ASM)

INCLUDE CAL_MAC.INC
EXTRN SHOW_CALENDAR:FAR

DATA SEGMENT PARA PUBLIC 'DATA'
    PUBLIC PROMPT_Y, PROMPT_M, ERROR_Y, ERROR_M
    PUBLIC TWO_SPACES, THREE_SPACES, WEEK_HEADER
    PUBLIC YEAR_VALUE, MONTH_VALUE
    PUBLIC MONTH_LENGTHS, PRIOR_MONTHS, MONTH_PTRS

    PROMPT_Y      DB 'Please input year (1900-2099): $'
    PROMPT_M      DB 'Please input month (1-12): $'
    ERROR_Y       DB 'Invalid year, please try again.',13,10,'$'
    ERROR_M       DB 'Invalid month, please try again.',13,10,'$'
    TWO_SPACES    DB '  $'
    THREE_SPACES  DB '   $'
    WEEK_HEADER   DB 'Su Mo Tu We Th Fr Sa$'

    YEAR_VALUE    DW ?
    MONTH_VALUE   DW ?

    MONTH_LENGTHS DB 31,28,31,30,31,30,31,31,30,31,30,31
    PRIOR_MONTHS  DW 0,31,59,90,120,151,181,212,243,273,304,334
    MONTH_PTRS    DW OFFSET M_JAN, OFFSET M_FEB, OFFSET M_MAR
                  DW OFFSET M_APR, OFFSET M_MAY, OFFSET M_JUN
                  DW OFFSET M_JUL, OFFSET M_AUG, OFFSET M_SEP
                  DW OFFSET M_OCT, OFFSET M_NOV, OFFSET M_DEC
    M_JAN DB 'January$'
    M_FEB DB 'February$'
    M_MAR DB 'March$'
    M_APR DB 'April$'
    M_MAY DB 'May$'
    M_JUN DB 'June$'
    M_JUL DB 'July$'
    M_AUG DB 'August$'
    M_SEP DB 'September$'
    M_OCT DB 'October$'
    M_NOV DB 'November$'
    M_DEC DB 'December$'
DATA ENDS

STACKSEG SEGMENT PARA STACK 'STACK'
    DB 256 DUP (0)
    STACK_TOP LABEL WORD
STACKSEG ENDS

CODE1 SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:CODE1, DS:DATA, SS:STACKSEG

START:
    ; Initialize the stack before using any PUSH/CALL.
    CLI
    MOV AX, STACKSEG
    MOV SS, AX
    MOV SP, OFFSET STACK_TOP
    STI
    MOV AX, DATA
    MOV DS, AX

YEAR_AGAIN:
    PRINT_TEXT PROMPT_Y          ; Macro expansion, not CALL
    CALL READ_UINT              ; NEAR, same source file and CODE1
    CMP AX, 1900
    JB BAD_YEAR
    CMP AX, 2099
    JA BAD_YEAR
    MOV YEAR_VALUE, AX
    JMP MONTH_AGAIN

BAD_YEAR:
    PRINT_TEXT ERROR_Y
    JMP YEAR_AGAIN

MONTH_AGAIN:
    PRINT_TEXT PROMPT_M
    CALL READ_UINT
    CMP AX, 1
    JB BAD_MONTH
    CMP AX, 12
    JA BAD_MONTH
    MOV MONTH_VALUE, AX
    JMP INPUT_DONE

BAD_MONTH:
    PRINT_TEXT ERROR_M
    JMP MONTH_AGAIN

INPUT_DONE:
    ; Stack arguments are pushed right-to-left: month, then year.
    PUSH WORD PTR MONTH_VALUE
    PUSH WORD PTR YEAR_VALUE
    CALL FAR PTR SHOW_CALENDAR  ; FAR: CODE1 -> CODE2, external file

    MOV AX, 4C00H               ; DOS program exit
    INT 21H

; Input: keyboard decimal number followed by Enter.
; Output: AX=unsigned value, or FFFFH for invalid/empty/overflow.
READ_UINT PROC NEAR
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP
    XOR BX, BX
    XOR SI, SI                  ; Digit count
    XOR DI, DI                  ; Invalid-input flag
READ_CHAR:
    MOV AH, 01H
    INT 21H                     ; Read one character with echo
    CMP AL, 13
    JE READ_DONE
    CMP AL, '0'
    JB MARK_BAD
    CMP AL, '9'
    JA MARK_BAD
    CMP DI, 0
    JNE READ_CHAR
    SUB AL, '0'
    MOV CL, AL
    XOR CH, CH
    MOV AX, BX
    MOV BP, 10
    MUL BP                      ; DX:AX = previous * 10
    OR DX, DX
    JNZ MARK_BAD
    ADD AX, CX
    JC MARK_BAD
    MOV BX, AX
    INC SI
    JMP READ_CHAR
MARK_BAD:
    MOV DI, 1
    JMP READ_CHAR
READ_DONE:
    MOV AH, 02H
    MOV DL, 10                  ; LF after echoed CR
    INT 21H
    CMP SI, 0
    JE INVALID_NUMBER
    CMP DI, 0
    JNE INVALID_NUMBER
    MOV AX, BX
    JMP READ_EXIT
INVALID_NUMBER:
    MOV AX, 0FFFFH
READ_EXIT:
    POP BP
    POP DI
    POP SI
    POP DX
    POP CX
    POP BX
    RET                         ; NEAR return (C3)
READ_UINT ENDP
CODE1 ENDS

END START
