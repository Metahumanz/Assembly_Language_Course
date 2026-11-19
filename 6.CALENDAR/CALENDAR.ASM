; CALENDAR.ASM - 8086 / MASM 5.0 / DOSBox-X
; Input: 1900-2099, 1-12. Output: Sunday-first monthly calendar.
; CODE1: input and validation; CODE2: printing and calendar math.
; FAR CALL stack parameters: PUSH month, PUSH year.
;
DATA SEGMENT PARA PUBLIC 'DATA'
    PROMPT_Y      DB 'Please input year (1900-2099): $'
    PROMPT_M      DB 'Please input month (1-12): $'
    ERROR_Y       DB 'Invalid year, please try again.',13,10,'$'
    ERROR_M       DB 'Invalid month, please try again.',13,10,'$'
    TWO_SPACES    DB '  $'
    WEEK_HEADER   DB 'Su Mo Tu We Th Fr Sa$'
    THREE_SPACES  DB '   $'

    YEAR_VALUE    DW ?
    MONTH_VALUE   DW ?

    MONTH_LENGTHS DB 31,28,31,30,31,30,31,31,30,31,30,31
    ; Days preceding each month in a common year.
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

; First code segment: program entry, input, validation.
CODE1 SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:CODE1, DS:DATA, SS:STACKSEG

START:
    ; Initialize SS:SP and DS explicitly.
    CLI
    MOV AX, STACKSEG
    MOV SS, AX
    MOV SP, OFFSET STACK_TOP
    STI
    MOV AX, DATA
    MOV DS, AX

YEAR_AGAIN:
    LEA DX, PROMPT_Y
    MOV AH, 09H
    INT 21H
    CALL READ_UINT
    CMP AX, 1900
    JB BAD_YEAR
    CMP AX, 2099
    JA BAD_YEAR
    MOV YEAR_VALUE, AX
    JMP MONTH_AGAIN

BAD_YEAR:
    LEA DX, ERROR_Y
    MOV AH, 09H
    INT 21H
    JMP YEAR_AGAIN

MONTH_AGAIN:
    LEA DX, PROMPT_M
    MOV AH, 09H
    INT 21H
    CALL READ_UINT
    CMP AX, 1
    JB BAD_MONTH
    CMP AX, 12
    JA BAD_MONTH
    MOV MONTH_VALUE, AX
    JMP INPUT_DONE

BAD_MONTH:
    LEA DX, ERROR_M
    MOV AH, 09H
    INT 21H
    JMP MONTH_AGAIN

INPUT_DONE:
    ; Push arguments right-to-left: month, then year.
    PUSH WORD PTR MONTH_VALUE
    PUSH WORD PTR YEAR_VALUE
    CALL FAR PTR SHOW_CALENDAR       ; CODE1 -> CODE2, FAR CALL

    MOV AX, 4C00H                   ; DOS exit, return code 0
    INT 21H

; Read an unsigned decimal integer from keyboard.
; Return AX=value, or FFFFH when invalid/empty/overflow.
READ_UINT PROC NEAR
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI
    PUSH BP
    XOR BX, BX                      ; Accumulator
    XOR SI, SI                      ; Valid digit count
    XOR DI, DI                      ; Invalid-input flag
READ_CHAR:
    MOV AH, 01H                     ; Read/echo one character
    INT 21H
    CMP AL, 13                      ; Enter (CR)?
    JE READ_DONE
    CMP AL, '0'
    JB MARK_BAD
    CMP AL, '9'
    JA MARK_BAD
    CMP DI, 0
    JNE READ_CHAR                   ; Drain the rest of bad input
    SUB AL, '0'
    MOV CL, AL
    XOR CH, CH                      ; CX = digit 0..9
    MOV AX, BX
    MOV BP, 10
    MUL BP                          ; DX:AX = BX * 10
    OR DX, DX
    JNZ MARK_BAD                    ; > 16 bits
    ADD AX, CX
    JC MARK_BAD                     ; Addition overflow
    MOV BX, AX
    INC SI
    JMP READ_CHAR
MARK_BAD:
    MOV DI, 1
    JMP READ_CHAR
READ_DONE:
    MOV AH, 02H                     ; Complete CR/LF after Enter
    MOV DL, 10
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
    RET
READ_UINT ENDP
CODE1 ENDS

; Second code segment: calendar rendering and helper routines.
CODE2 SEGMENT PARA PUBLIC 'CODE'
    ASSUME CS:CODE2, DS:DATA, SS:STACKSEG

; FAR procedure, stack layout after PUSH BP / MOV BP,SP:
; [BP+0] = saved BP
; [BP+2] = return IP
; [BP+4] = return CS
; [BP+6] = year; [BP+8] = month
SHOW_CALENDAR PROC FAR
    PUSH BP
    MOV BP, SP
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    PUSH SI
    PUSH DI

    CALL NEW_LINE
    MOV AX, [BP+6]                 ; Stack parameter: year
    CALL PRINT_UINT
    LEA DX, TWO_SPACES
    MOV AH, 09H
    INT 21H

    MOV BX, [BP+8]                 ; Stack parameter: month
    DEC BX
    SHL BX, 1                      ; DW table: each entry is 2 bytes
    MOV DX, MONTH_PTRS[BX]         ; DS-based address table
    MOV AH, 09H
    INT 21H
    CALL NEW_LINE

    LEA DX, WEEK_HEADER
    MOV AH, 09H
    INT 21H
    CALL NEW_LINE

    MOV AX, [BP+6]                 ; AX = year (register argument)
    MOV BX, [BP+8]                 ; BX = month (register argument)
    CALL GET_INFO                   ; CX = days, DX = first weekday

    MOV DI, DX                     ; Current column, 0=Sunday
    MOV BX, DX                     ; Number of initial empty cells
INDENT_LOOP:
    CMP BX, 0
    JE DAYS_START
    LEA DX, THREE_SPACES
    MOV AH, 09H
    INT 21H
    DEC BX
    JMP INDENT_LOOP

DAYS_START:
    MOV SI, 1                      ; Current day = 1
DAY_LOOP:
    CMP SI, CX
    JA CALENDAR_END
    CMP SI, 10
    JAE TWO_DIGITS
    MOV DL, ' '                     ; Align 1-digit and 2-digit days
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
    RET 4                           ; FAR RET, caller args 4 bytes
SHOW_CALENDAR ENDP

; Input AX=year, BX=month. Output CX=days, DX=weekday(0..6).
; Gregorian: weekday = (year + floor((year-1)/4)
;   - floor((year-1)/100) + floor((year-1)/400)
;   + days_before_month + leap_adjustment) mod 7.
GET_INFO PROC NEAR
    PUSH AX
    PUSH BX
    PUSH SI
    PUSH DI
    PUSH BP
    MOV SI, AX                     ; Save year
    MOV DI, BX                     ; Save month
    DEC BX                         ; Zero-based month index
    XOR CX, CX
    MOV CL, MONTH_LENGTHS[BX]
    MOV AX, SI
    CALL IS_LEAP                   ; AL = 0 or 1
    CMP AL, 0
    JE LENGTH_DONE
    CMP DI, 2
    JNE LENGTH_DONE
    INC CL                         ; February has 29 days
LENGTH_DONE:
    PUSH CX                        ; Save days while calculating weekday

    MOV BP, SI                     ; Accumulator starts with year
    MOV BX, SI
    DEC BX                         ; BX = year-1
    MOV AX, BX
    XOR DX, DX
    MOV CX, 4
    DIV CX
    ADD BP, AX                     ; + (year-1)/4
    MOV AX, BX
    XOR DX, DX
    MOV CX, 100
    DIV CX
    SUB BP, AX                     ; - (year-1)/100
    MOV AX, BX
    XOR DX, DX
    MOV CX, 400
    DIV CX
    ADD BP, AX                     ; + (year-1)/400

    MOV BX, DI
    DEC BX
    SHL BX, 1
    ADD BP, PRIOR_MONTHS[BX]       ; Common-year preceding days
    CMP DI, 2
    JBE NO_LEAP_ADJUST
    MOV AX, SI
    CALL IS_LEAP
    CMP AL, 0
    JE NO_LEAP_ADJUST
    INC BP                         ; Leap year, March..December
NO_LEAP_ADJUST:
    MOV AX, BP
    XOR DX, DX
    MOV BX, 7
    DIV BX                          ; DX = weekday, 0=Sunday
    POP CX                         ; Restore days
    POP BP
    POP DI
    POP SI
    POP BX
    POP AX
    RET
GET_INFO ENDP

; Input AX=year; output AL=1 (leap) or AL=0 (common).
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

; Print AX as unsigned decimal, preserving caller registers.
PRINT_UINT PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX
    XOR CX, CX
    MOV BX, 10
DIGIT_SPLIT:
    XOR DX, DX
    DIV BX                          ; AX=quotient, DX=remainder
    PUSH DX                         ; Store one digit on stack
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

; Print character in DL.
PUT_CHAR PROC NEAR
    PUSH AX
    MOV AH, 02H
    INT 21H
    POP AX
    RET
PUT_CHAR ENDP

; DOS newline (CR + LF).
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

END START
