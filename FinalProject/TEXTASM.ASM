; TEXTASM.ASM - 8086 DOS text analysis and conversion system
; Toolchain: MASM 5.x / LINK, DOSBox-X
; All string processing is implemented in 8086 assembly.

.8086
.MODEL SMALL
.STACK 100H

.DATA
titleMsg    DB 13,10,'========================================',13,10
            DB '        TEXT ANALYSIS SYSTEM',13,10
            DB '========================================',13,10,'$'
menuMsg     DB 13,10,'1. Input text',13,10
            DB '2. Show current text',13,10
            DB '3. Analyze text',13,10
            DB '4. Convert to uppercase',13,10
            DB '5. Convert to lowercase',13,10
            DB '6. Caesar encrypt (+3)',13,10
            DB '7. Caesar decrypt (-3)',13,10
            DB '0. Exit',13,10
            DB '----------------------------------------',13,10
            DB 'Select (0-7): $'
inputMsg    DB 'Input text (up to 80 characters): $'
savedMsg    DB 'Text saved.$'
emptyMsg    DB 'No text entered. Select 1 first.$'
invalidMsg  DB 'Invalid selection. Please enter 0-7.$'
resultMsg   DB 'Current text: $'
statMsg     DB 'Text analysis:',13,10,'$'
totalMsg    DB 'Total characters : $'
upperMsg    DB 'Uppercase letters: $'
lowerMsg    DB 'Lowercase letters: $'
digitMsg    DB 'Digits           : $'
spaceMsg    DB 'Spaces           : $'
otherMsg    DB 'Other characters : $'
byeMsg      DB 'Goodbye!$'
crlf        DB 13,10,'$'

; DOS INT 21H/AH=0AH buffer: maximum size, actual length, data.
; Maximum size includes the final CR, so 81 permits 80 input chars.
textBuf     DB 81,0,81 DUP(0)
; Keep room for a second character so an overlong choice is rejected.
menuBuf     DB 3,0,3 DUP(0)

upperCount  DW 0
lowerCount  DW 0
digitCount  DW 0
spaceCount  DW 0
otherCount  DW 0

.CODE
MAIN PROC
    MOV AX,@DATA
    MOV DS,AX

    LEA DX,titleMsg
    CALL PrintString

MenuLoop:
    LEA DX,menuMsg
    CALL PrintString
    MOV BYTE PTR menuBuf+1,0
    LEA DX,menuBuf
    MOV AH,0AH
    INT 21H
    CALL NewLine

    ; A valid menu input contains exactly one character.
    CMP BYTE PTR menuBuf+1,1
    JNE InvalidChoice
    MOV AL,menuBuf+2
    CMP AL,'0'
    JE QuitProgram
    CMP AL,'1'
    JE ChooseInput
    CMP AL,'2'
    JE ChooseShow
    CMP AL,'3'
    JE ChooseAnalyze
    CMP AL,'4'
    JE ChooseUpper
    CMP AL,'5'
    JE ChooseLower
    CMP AL,'6'
    JE ChooseEncrypt
    CMP AL,'7'
    JE ChooseDecrypt

InvalidChoice:
    LEA DX,invalidMsg
    CALL PrintString
    CALL NewLine
    JMP MenuLoop

ChooseInput:
    CALL ReadText
    JMP MenuLoop

ChooseShow:
    CALL ShowText
    JMP MenuLoop

ChooseAnalyze:
    CALL AnalyzeText
    JMP MenuLoop

ChooseUpper:
    CALL ToUpper
    JMP MenuLoop

ChooseLower:
    CALL ToLower
    JMP MenuLoop

ChooseEncrypt:
    CALL EncryptText
    JMP MenuLoop

ChooseDecrypt:
    CALL DecryptText
    JMP MenuLoop

QuitProgram:
    LEA DX,byeMsg
    CALL PrintString
    CALL NewLine
    MOV AX,4C00H
    INT 21H
MAIN ENDP

; Print a fixed DOS string ending in '$'.  Preserve AX.
PrintString PROC NEAR
    PUSH AX
    MOV AH,09H
    INT 21H
    POP AX
    RET
PrintString ENDP

NewLine PROC NEAR
    PUSH DX
    LEA DX,crlf
    CALL PrintString
    POP DX
    RET
NewLine ENDP

; Read a new line; DOS stores the actual character count separately.
ReadText PROC NEAR
    LEA DX,inputMsg
    CALL PrintString
    MOV BYTE PTR textBuf+1,0
    LEA DX,textBuf
    MOV AH,0AH
    INT 21H
    CALL NewLine
    LEA DX,savedMsg
    CALL PrintString
    CALL NewLine
    RET
ReadText ENDP

; CF=1 means no nonempty text is present, with a message printed.
RequireText PROC NEAR
    CMP BYTE PTR textBuf+1,0
    JNE HasText
    LEA DX,emptyMsg
    CALL PrintString
    CALL NewLine
    STC
    RET
HasText:
    CLC
    RET
RequireText ENDP

; Print text by its length, not by a '$' terminator.
; DOS INT 21H/AH=40H writes CX bytes to handle BX=1 (stdout).
ShowText PROC NEAR
    CALL RequireText
    JC ShowDone
    LEA DX,resultMsg
    CALL PrintString
    XOR CX,CX
    MOV CL,textBuf+1
    LEA DX,textBuf+2
    MOV BX,1
    MOV AH,40H
    INT 21H
    CALL NewLine
ShowDone:
    RET
ShowText ENDP

; Process each byte exactly once; categories are mutually exclusive.
AnalyzeText PROC NEAR
    CALL RequireText
    JNC AnalyzeStart
    RET
AnalyzeStart:
    MOV upperCount,0
    MOV lowerCount,0
    MOV digitCount,0
    MOV spaceCount,0
    MOV otherCount,0

    XOR CX,CX
    MOV CL,textBuf+1
    LEA SI,textBuf+2
AnalyzeLoop:
    MOV AL,[SI]
    CMP AL,'A'
    JB CheckLower
    CMP AL,'Z'
    JBE CountUpper
CheckLower:
    CMP AL,'a'
    JB CheckDigit
    CMP AL,'z'
    JBE CountLower
CheckDigit:
    CMP AL,'0'
    JB CheckSpace
    CMP AL,'9'
    JBE CountDigit
CheckSpace:
    CMP AL,' '
    JE CountSpace
    INC otherCount
    JMP AnalyzeNext
CountUpper:
    INC upperCount
    JMP AnalyzeNext
CountLower:
    INC lowerCount
    JMP AnalyzeNext
CountDigit:
    INC digitCount
    JMP AnalyzeNext
CountSpace:
    INC spaceCount
AnalyzeNext:
    INC SI
    LOOP AnalyzeLoop

    LEA DX,statMsg
    CALL PrintString

    LEA DX,totalMsg
    CALL PrintString
    XOR AX,AX
    MOV AL,textBuf+1
    CALL PrintNumber
    CALL NewLine

    LEA DX,upperMsg
    CALL PrintString
    MOV AX,upperCount
    CALL PrintNumber
    CALL NewLine

    LEA DX,lowerMsg
    CALL PrintString
    MOV AX,lowerCount
    CALL PrintNumber
    CALL NewLine

    LEA DX,digitMsg
    CALL PrintString
    MOV AX,digitCount
    CALL PrintNumber
    CALL NewLine

    LEA DX,spaceMsg
    CALL PrintString
    MOV AX,spaceCount
    CALL PrintNumber
    CALL NewLine

    LEA DX,otherMsg
    CALL PrintString
    MOV AX,otherCount
    CALL PrintNumber
    CALL NewLine
    RET
AnalyzeText ENDP

; AX is an unsigned integer. Repeated division by 10 gives digits
; in reverse order. The stack reverses them again for output.
PrintNumber PROC NEAR
    PUSH AX
    PUSH BX
    PUSH CX
    PUSH DX

    MOV BX,10
    XOR CX,CX
DivideLoop:
    XOR DX,DX
    DIV BX
    PUSH DX
    INC CX
    CMP AX,0
    JNE DivideLoop
DigitLoop:
    POP DX
    ADD DL,'0'
    MOV AH,02H
    INT 21H
    LOOP DigitLoop

    POP DX
    POP CX
    POP BX
    POP AX
    RET
PrintNumber ENDP

; Convert lowercase ASCII letters to uppercase in place.
ToUpper PROC NEAR
    CALL RequireText
    JC UpperDone
    XOR CX,CX
    MOV CL,textBuf+1
    LEA SI,textBuf+2
UpperLoop:
    MOV AL,[SI]
    CMP AL,'a'
    JB UpperNext
    CMP AL,'z'
    JA UpperNext
    SUB AL,20H
    MOV [SI],AL
UpperNext:
    INC SI
    LOOP UpperLoop
    CALL ShowText
UpperDone:
    RET
ToUpper ENDP

; Convert uppercase ASCII letters to lowercase in place.
ToLower PROC NEAR
    CALL RequireText
    JC LowerDone
    XOR CX,CX
    MOV CL,textBuf+1
    LEA SI,textBuf+2
LowerLoop:
    MOV AL,[SI]
    CMP AL,'A'
    JB LowerNext
    CMP AL,'Z'
    JA LowerNext
    ADD AL,20H
    MOV [SI],AL
LowerNext:
    INC SI
    LOOP LowerLoop
    CALL ShowText
LowerDone:
    RET
ToLower ENDP

; Caesar cipher: shift alphabetic characters forward by 3.
; Uppercase and lowercase wrap within their own 26-letter ranges.
EncryptText PROC NEAR
    CALL RequireText
    JC EncryptDone
    XOR CX,CX
    MOV CL,textBuf+1
    LEA SI,textBuf+2
EncryptLoop:
    MOV AL,[SI]
    CMP AL,'A'
    JB EncryptNext
    CMP AL,'Z'
    JBE EncryptUpper
    CMP AL,'a'
    JB EncryptNext
    CMP AL,'z'
    JA EncryptNext

    ADD AL,3
    CMP AL,'z'
    JBE EncryptStore
    SUB AL,26
    JMP EncryptStore
EncryptUpper:
    ADD AL,3
    CMP AL,'Z'
    JBE EncryptStore
    SUB AL,26
EncryptStore:
    MOV [SI],AL
EncryptNext:
    INC SI
    LOOP EncryptLoop
    CALL ShowText
EncryptDone:
    RET
EncryptText ENDP

; Caesar cipher inverse: shift alphabetic characters backward by 3.
DecryptText PROC NEAR
    CALL RequireText
    JC DecryptDone
    XOR CX,CX
    MOV CL,textBuf+1
    LEA SI,textBuf+2
DecryptLoop:
    MOV AL,[SI]
    CMP AL,'A'
    JB DecryptNext
    CMP AL,'Z'
    JBE DecryptUpper
    CMP AL,'a'
    JB DecryptNext
    CMP AL,'z'
    JA DecryptNext

    SUB AL,3
    CMP AL,'a'
    JAE DecryptStore
    ADD AL,26
    JMP DecryptStore
DecryptUpper:
    SUB AL,3
    CMP AL,'A'
    JAE DecryptStore
    ADD AL,26
DecryptStore:
    MOV [SI],AL
DecryptNext:
    INC SI
    LOOP DecryptLoop
    CALL ShowText
DecryptDone:
    RET
DecryptText ENDP

END MAIN
