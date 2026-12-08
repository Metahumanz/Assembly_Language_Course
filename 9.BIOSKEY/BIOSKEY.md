# 课堂作业：BIOS 中断调用

- 课堂日期：2026-12-04
- 源程序：`BIOSKEY.ASM`（8086 汇编）
- 实验环境：DOSBox-X、MASM 5.00、LINK 3.60

## 一、题目要求

调用 BIOS 键盘中断 `INT 16H` 获取按键信息，调用 BIOS 显示中断 `INT 10H` 显示对应字符，持续运行直到用户按下左 Shift 或右 Shift 键。了解 DOS `INT 21H` 与 BIOS 中断的关系，本程序不得使用 `INT 21H`。

## 二、实现方法

1. 程序入口保存 PSP 段地址与零偏移地址，初始化数据段，显示操作提示。
2. 循环调用 `INT 16H` 的 `AH=02H` 功能，获取键盘状态。通过 `TEST AL,03H` 检测最低两位，任意一位为 1 即表示有 Shift 键被按下，转入退出分支。
3. 调用 `INT 16H` 的 `AH=01H` 功能非阻塞地检查键盘缓冲区。若无字符（ZF=1），返回循环继续检查 Shift；否则调用 `AH=00H` 读取字符。
4. 调用 `INT 10H` 的 `AH=0EH` 功能显示普通字符。遇到回车时分别输出 CR 和 LF，忽略无 ASCII 字符及其他低于 20H 的控制字符。
5. 检测到 Shift 后显示结束提示，执行 `RETF` 返回 `PSP:0000H`，由该处的 `INT 20H` 完成 DOS 程序终止，全程不使用 `INT 21H`。

## 三、关键代码及原理

```asm
MOV AH, 02H
INT 16H
TEST AL, 03H
JNZ EXIT_PROG

MOV AH, 01H
INT 16H
JZ KEY_LOOP

MOV AH, 00H
INT 16H
```

`INT 16H/AH=02H` 返回的 AL 中，位 0 对应右 Shift，位 1 对应左 Shift。`03H` 即二进制 `00000011B`，通过按位测试判断两种 Shift 状态。Shift 本身通常不会产生普通键盘字符，因此采用非阻塞轮询而不是直接等待字符输入，以便在没有字符输入时也能检测 Shift。

```asm
MOV AH, 0EH
MOV BH, 00H
MOV BL, 07H
INT 10H
```

该代码调用 BIOS 电传打字显示功能，将 AL 中的字符输出到屏幕。

BIOS 中断提供固件层的基本输入输出服务，DOS `INT 21H` 则提供操作系统层的输入输出、文件管理等服务。DOS 部分服务可以利用 BIOS 完成底层操作。本实验直接调用 BIOS 完成键盘输入和屏幕输出，并使用 `INT 20H` 退出程序。

## 四、编译与运行

在 DOSBox-X 的 C 盘根目录执行：

```bat
MASM BIOSKEY.ASM,BIOSKEY.OBJ,BIOSKEY.LST;
LINK BIOSKEY.OBJ,BIOSKEY.EXE,BIOSKEY.MAP;
BIOSKEY
```

MASM 汇编结果为 `0 Warning Errors`、`0 Severe Errors`，LINK 链接完成并成功运行可执行文件。

## 五、实验结果

实际运行结果：

```text
C:\>BIOSKEY
Type characters. Press either Shift to exit.
hello world
123456789
adcdef

Shift detected. Program ended.

C:\>
```

| 测试内容 | 实验结果 |
| --- | --- |
| 英文字母和空格 | 正常显示 |
| 数字字符 | 正常显示 |
| 回车换行 | 正常 |
| Shift 退出 | 显示结束提示并返回 DOS 命令行 |

截图已验证字符显示、换行与一次 Shift 退出。左右 Shift 分别退出的行为由源码中的状态位掩码支持，但截图未区分实际按下的是哪一个 Shift 键。

## 六、实验心得

本实验通过 BIOS 中断实现键盘输入和屏幕输出，了解了中断功能号、寄存器传参以及标志位在条件跳转中的作用。由于 Shift 属于状态键，不能仅依赖普通字符读取，需要将键盘状态查询与非阻塞字符读取结合。通过保存 PSP 返回地址并执行远返回，还实现了不调用 `INT 21H` 的程序终止方式，加深了对 BIOS 服务与 DOS 服务区别的理解。
