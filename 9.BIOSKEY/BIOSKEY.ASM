STACKSEG SEGMENT PARA STACK 'STACK'
    DB 256 DUP(?)
STACKSEG ENDS

DATA SEGMENT
    MSG1 DB 'Type characters. Press either Shift to exit.'
         DB 13, 10, 0

    MSG2 DB 13, 10, 'Shift detected. Program ended.'
         DB 13, 10, 0
DATA ENDS

CODE SEGMENT
    ASSUME CS:CODE, DS:DATA, SS:STACKSEG

START:
    ; Save PSP return address
    PUSH DS
    XOR AX, AX
    PUSH AX

    ; Initialize data segment
    MOV AX, DATA
    MOV DS, AX

    LEA SI, MSG1
    CALL PRINT_STR

KEY_LOOP:
    ; Check left and right Shift status
    MOV AH, 02H
    INT 16H

    TEST AL, 03H
    JNZ EXIT_PROG

    ; Check keyboard buffer without waiting
    MOV AH, 01H
    INT 16H
    JZ KEY_LOOP

    ; Read keyboard character
    MOV AH, 00H
    INT 16H

    ; Ignore non-character keys
    CMP AL, 00H
    JE KEY_LOOP

    ; Handle Enter
    CMP AL, 0DH
    JE NEW_LINE

    ; Ignore other control characters
    CMP AL, 20H
    JB KEY_LOOP

    CALL PRINT_CHAR
    JMP KEY_LOOP

NEW_LINE:
    MOV AL, 0DH
    CALL PRINT_CHAR

    MOV AL, 0AH
    CALL PRINT_CHAR

    JMP KEY_LOOP

EXIT_PROG:
    LEA SI, MSG2
    CALL PRINT_STR

    ; Return to PSP:0000, without INT 21H
    RETF

PRINT_CHAR PROC NEAR
    MOV AH, 0EH
    MOV BH, 00H
    MOV BL, 07H
    INT 10H
    RET
PRINT_CHAR ENDP

PRINT_STR PROC NEAR
    CLD

NEXT_CHAR:
    LODSB
    CMP AL, 00H
    JE STR_DONE

    CALL PRINT_CHAR
    JMP NEXT_CHAR

STR_DONE:
    RET
PRINT_STR ENDP

CODE ENDS
END START