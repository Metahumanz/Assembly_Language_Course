# 作业题目9：重写溢出中断服务程序

- 课堂日期：2026-12-04
- 实验完成日期：2026-12-08
- 源程序：`OVER9W.C`（16 位 DOS C 内联汇编，正式实现）、`OVER9A.ASM`（8086 纯汇编，辅助验证）
- 实验环境：Windows PowerShell、Open Watcom C/C++ 1.9、DOSBox-X、MASM 5.00、LINK 3.60、DEBUG

## 一、题目要求

在 C 语言中使用内联汇编处理有符号整数溢出，通过 `INTO` 指令触发 4 号中断，重写其对应的中断服务程序，不使用 `JO` 或 `JNO` 逻辑判断溢出。了解标志寄存器、中断向量表、中断服务程序的调用与返回，以及硬件、操作系统和编程语言层面的异常处理方式。

## 二、实现方法

1. 使用 `_dos_getvect(4)` 保存原有的 4 号中断向量，并通过 `_dos_setvect(4, overflow_isr)` 安装自定义中断服务程序。
2. 通过 Open Watcom 的 `#pragma aux` 定义内联汇编，将两个 16 位整数分别放入 AX 和 BX，执行 `ADD AX,BX` 与紧随其后的 `INTO`。
3. ADD 根据运算结果设置 OF 和 CF；若 OF=1，INTO 触发 INT 4，否则继续执行后续指令。
4. 自定义 ISR 将全局变量 `overflowed` 置为 1，通过编译器生成的 `IRET` 返回。C 主程序根据标记显示正常结果或溢出错误，避免在 ISR 中直接调用 `printf`。
5. 测试正常加法、正数溢出、负数溢出以及仅产生无符号进位的情况，结束前恢复原中断向量。
6. 另编写纯汇编版本，使用 DOS `INT 21H` 的 35H、25H 功能获取和设置中断向量，验证相同的溢出处理机制。

## 三、关键代码及原理

### 1. C 内联汇编

```c
int add_with_into(int a, int b);

#pragma aux add_with_into = \
    "add ax, bx" \
    "into" \
    parm [ax] [bx] \
    value [ax] \
    modify exact [ax];
```

16 位有符号整数的表示范围为 -32768～32767。ADD 同时设置有符号溢出标志 OF 和无符号进位标志 CF。INTO 仅依据 OF 判断是否触发 4 号中断，因此无需 JO、JNO，也没有直接使用 C 的有符号溢出表达式。

### 2. 中断服务程序与向量管理

```c
void (__interrupt __far *old_int4)(void);
volatile int overflowed = 0;

void __interrupt __far overflow_isr(void)
{
    overflowed = 1;
}
```

`__interrupt` 使编译器生成中断处理所需的寄存器保护、恢复及 IRET；`__far` 表示远地址，`volatile` 用于保证主程序重新读取由 ISR 修改的标记。

```c
old_int4 = _dos_getvect(4);
_dos_setvect(4, overflow_isr);
/* Test arithmetic operations */
_dos_setvect(4, old_int4);
```

8086 实模式中断向量表位于物理内存起始位置，每个向量占 4 字节，前两个字节为 IP，后两个字节为 CS。4 号中断向量位于 `0000:0010H`，因为 4×4=16（10H）。触发 INTO 时，CPU 保存 FLAGS、CS、IP，转入向量指向的 ISR；IRET 恢复 IP、CS、FLAGS，返回 INTO 的下一条指令。程序退出前需要恢复旧向量，避免向量仍指向已释放的程序代码。

### 3. 纯汇编辅助实现

```asm
MOV AX, 3504H
INT 21H
MOV WORD PTR OLD_VEC, BX
MOV WORD PTR OLD_VEC+2, ES

PUSH DS
PUSH CS
POP DS
MOV DX, OFFSET OVERFLOW_ISR
MOV AX, 2504H
INT 21H
POP DS
```

DOS 35H 功能返回原向量 ES:BX，25H 功能将 DS:DX 设置为新向量。自定义 ISR 保存 AX、DS，初始化数据段并设置标记，恢复寄存器后执行 IRET。恢复原向量时使用 `LDS DX, OLD_VEC` 重新取得旧地址，再调用 25H 功能。

## 四、编译与运行

### 1. 纯汇编版本

在 DOSBox-X 的 C 盘根目录执行：

```bat
MASM OVER9A.ASM,OVER9A.OBJ,OVER9A.LST;
LINK OVER9A.OBJ,OVER9A.EXE,OVER9A.MAP;
OVER9A
```

MASM 输出 0 Warning Errors、0 Severe Errors，LINK 链接成功。

### 2. C 内联汇编版本

由于 64 位模式不支持 INTO，本实验使用 Open Watcom 1.9 生成 16 位 DOS 程序。在 Windows PowerShell 中执行：

```powershell
cd C:\VScodework\Assembly_Language
$env:WATCOM = "C:\WATCOM"
$env:Path = "C:\WATCOM\BINNT;C:\WATCOM\BINW;$env:Path"
$env:INCLUDE = "C:\WATCOM\H"
$env:LIB = "C:\WATCOM\LIB286\DOS;C:\WATCOM\LIB286"
wcl -bcl=dos -ms -0 -od -d1 -fm=OVER9W.MAP OVER9W.C
wdis -l -s OVER9W.OBJ
```

初次安装缺少 `CLIBS.LIB` 和 `EMU87.LIB`，造成标准库函数及启动代码无法链接。重新完整安装 Open Watcom 并设置库路径后，C 编译结果为 0 warnings、0 errors，成功生成 `OVER9W.exe`（16782 字节）及 `OVER9W.map`。编译驱动曾输出 `Unable to open ".MAP"`，但本次链接实际生成了 MAP 和 EXE 文件，且 EXE 后续运行正常。

在 DOSBox-X 根目录运行：

```bat
OVER9W
```

## 五、实验结果

### 1. 纯汇编版本实际运行输出

```text
Custom INT 4 handler installed.

100 + 200: No overflow.

30000 + 10000: ERROR: Signed overflow!
INT 4 handler executed.

Original INT 4 handler restored.
```

### 2. C 内联汇编版本实际运行输出

```text
Custom INT 4 handler installed.

100 + 200
Result: 300
No overflow.

30000 + 10000
ERROR: Signed overflow!
INT 4 handler executed.
Raw result: 9C40H

-30000 + -10000
ERROR: Signed overflow!
INT 4 handler executed.
Raw result: 63C0H

-1 + 1
Result: 0
No overflow.

Original INT 4 handler restored.
```

| 运算 | 数学结果 | AX 的理论值 | OF（理论） | CF（理论） | 实际中断处理结果 |
| --- | ---: | --- | ---: | ---: | --- |
| 100 + 200 | 300 | 012CH | 0 | 0 | 未触发，显示 300 |
| 30000 + 10000 | 40000 | 9C40H | 1 | 0 | 触发，报告溢出 |
| -30000 + (-10000) | -40000 | 63C0H | 1 | 1 | 触发，报告溢出 |
| -1 + 1 | 0 | 0000H | 0 | 1 | 未触发，显示 0 |

四组实际输出均符合预期。表中的 OF、CF 是根据 16 位加法推导出的标志位，并非 DEBUG 实测值。最后一组说明 CF=1 并不意味着有符号整数溢出。

### 3. DEBUG 检查中断向量

在 C 版本运行前后分别执行：

```text
DEBUG
D 0000:0010 L 4
Q
```

两次实际输出均为：

```text
0000:0010  0E 00 70 00
```

按小端方式解析得到 IP=000EH、CS=0070H，即中断服务程序入口 `0070:000E`。前后向量完全相同，说明 C 版本运行结束后恢复了原中断向量。纯汇编版本也正常报告向量恢复，但此次前后对比针对的是 C 版本。

### 4. 反汇编与链接清单分析

C 版本 `OVER9W.lst` 中的核心代码如下（偏移量以已检查的 OBJ 反汇编清单为准）：

```asm
005C  8B 5E FA    mov bx,word ptr -0x6[bp]  ; parameter b
005F  8B 46 F8    mov ax,word ptr -0x8[bp]  ; parameter a
0062  03 C3       add ax,bx                ; set OF and CF
0064  CE          into                     ; trigger INT 4 if OF=1
0065  89 46 FE    mov word ptr -0x2[bp],ax  ; save result
```

ISR 中 `0018H` 处的 `MOV` 指令设置 `_overflowed=1`，`002CH` 处的机器码 `CF` 为 IRET。反汇编显示内联汇编成功嵌入 `test_add`，核心溢出检测未使用 JO 或 JNO。

纯汇编 `OVER9A.LST` 中，两条 INTO 分别位于代码段偏移 `0037H`、`004DH`；ISR 入口为 `0068H`，IRET 位于 `0076H`。`OVER9A.MAP` 显示 STACKSEG、DATA、CODE 段长度分别为 256、174、147 字节，链接映像入口为 `001B:0000`（并非 DOS 装载后的固定实际地址）。

## 六、相关知识与实验心得

硬件层面，DIV/IDIV 在除数为零或商超出表示范围时可触发 0 号除法错误异常；ADD 等算术指令通常只设置 OF，需要 INTO 才能在本实验中触发溢出中断。操作系统通过异常处理机制决定后续行为。语言层面，C 的整数除零和有符号整数溢出属于未定义行为，无符号整数运算按模回绕；Java 整数除零抛出异常，普通整数加法溢出回绕；Python 整数除零抛出 ZeroDivisionError，普通整数支持任意精度（受可用资源限制）。

本实验通过纯汇编和 C 内联汇编实现了相同的中断处理机制，进一步理解了 CF 与 OF 的区别、实模式中断向量的结构，以及 INT/INTO 与 IRET 的调用和返回过程。通过保存、替换、恢复中断向量及 DEBUG 前后对比，可以验证中断服务程序的完整生命周期。同时，编译与链接故障的排查也体现了目标文件生成与运行库链接是不同阶段，16 位 DOS 程序需要对应的编译器及运行库支持。
