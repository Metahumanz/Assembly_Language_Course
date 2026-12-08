STACKSEG SEGMENT PARA STACK 'STACK'
    DB 256 DUP(?)
STACKSEG ENDS

DATA SEGMENT
    OLD_VEC DD ?
    OVERFLOWED DB 0

    MSG1 DB 'Custom INT 4 handler installed.'
         DB 13, 10, '$'

    MSG2 DB 13, 10, '100 + 200: $'
    MSG3 DB 'No overflow.', 13, 10, '$'

    MSG4 DB 13, 10, '30000 + 10000: $'
    MSG5 DB 'ERROR: Signed overflow!'
         DB 13, 10
         DB 'INT 4 handler executed.'
         DB 13, 10, '$'

    MSG6 DB 13, 10
         DB 'Original INT 4 handler restored.'
         DB 13, 10, '$'
DATA ENDS

CODE SEGMENT
    ASSUME CS:CODE, DS:DATA, SS:STACKSEG

START:
    MOV AX, DATA
    MOV DS, AX

    ; Get original INT 4 vector
    MOV AX, 3504H
    INT 21H

    MOV WORD PTR OLD_VEC, BX
    MOV WORD PTR OLD_VEC+2, ES

    ; Install new INT 4 handler
    PUSH DS
    PUSH CS
    POP DS

    MOV DX, OFFSET OVERFLOW_ISR
    MOV AX, 2504H
    INT 21H

    POP DS

    LEA DX, MSG1
    CALL PRINT_STR

    ; Test normal addition
    LEA DX, MSG2
    CALL PRINT_STR

    MOV BYTE PTR OVERFLOWED, 0

    MOV AX, 100
    ADD AX, 200
    INTO

    CALL REPORT

    ; Test signed overflow
    LEA DX, MSG4
    CALL PRINT_STR

    MOV BYTE PTR OVERFLOWED, 0

    MOV AX, 30000
    ADD AX, 10000
    INTO

    CALL REPORT

    ; Restore original interrupt vector
    PUSH DS

    LDS DX, OLD_VEC
    MOV AX, 2504H
    INT 21H

    POP DS

    LEA DX, MSG6
    CALL PRINT_STR

    MOV AX, 4C00H
    INT 21H

; Custom INT 4 interrupt handler
OVERFLOW_ISR PROC FAR

    PUSH AX
    PUSH DS

    MOV AX, DATA
    MOV DS, AX

    MOV BYTE PTR OVERFLOWED, 1

    POP DS
    POP AX

    IRET

OVERFLOW_ISR ENDP

; Report interrupt result
REPORT PROC NEAR

    CMP BYTE PTR OVERFLOWED, 0
    JE NORMAL_RESULT

    LEA DX, MSG5
    CALL PRINT_STR
    RET

NORMAL_RESULT:
    LEA DX, MSG3
    CALL PRINT_STR
    RET

REPORT ENDP

; Print DOS string
PRINT_STR PROC NEAR

    MOV AH, 09H
    INT 21H
    RET

PRINT_STR ENDP

CODE ENDS
END START