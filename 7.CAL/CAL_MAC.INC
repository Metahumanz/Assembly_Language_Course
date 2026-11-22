; CAL_MAC.INC - DOS string output macro (MASM 5.0)
; DS must point to DATA. String must end with '$'.
; Macro is expanded at assembly time, not a CALL.
; AX and DX are preserved. Flags are not guaranteed to be preserved.
PRINT_TEXT MACRO TEXT_LABEL
    PUSH AX
    PUSH DX
    LEA  DX, TEXT_LABEL
    MOV  AH, 09H
    INT  21H
    POP  DX
    POP  AX
ENDM
