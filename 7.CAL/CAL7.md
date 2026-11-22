# 作业题目7：多模块实现输出日历

- 日期：2026-11-22
- 实验环境：8086、DOSBox-X、MASM 5.0、Microsoft LINK 3.60、DOS DEBUG
- 源程序：`CAL_MAIN.ASM`、`CAL_VIEW.ASM`、`CAL_MATH.ASM`、`CAL_IO.ASM`，共用宏文件`CAL_MAC.INC`

## 一、题目要求

在作业6“输出日历”的基础上，采用多模块方式实现，按功能至少拆分为3个源程序，练习过程调用及宏汇编。比较同一代码段内、不同代码段间、不同源文件间的`CALL`机器码，以及调用与返回前后`CS`、`IP`、`SP`及栈内容的变化。

## 二、程序设计与实现

### 2.1 模块划分

| 文件 | 主要内容 | 所属代码段 |
| --- | --- | --- |
| `CAL_MAIN.ASM` | 程序入口、栈和数据初始化、输入年月、范围校验、`READ_UINT` | `CODE1` |
| `CAL_VIEW.ASM` | `SHOW_CALENDAR`远过程、日历标题和日期排版 | `CODE2` |
| `CAL_MATH.ASM` | `GET_INFO`计算星期和月天数、`IS_LEAP`判断闰年 | `CODE2` |
| `CAL_IO.ASM` | `PRINT_UINT`、`PUT_CHAR`、`NEW_LINE`输出过程 | `CODE2` |
| `CAL_MAC.INC` | `PRINT_TEXT`字符串输出宏，在汇编时展开 | 不单独形成代码段 |

用`PUBLIC`公开跨模块过程或数据符号，用`EXTRN`声明外部引用；四个`.ASM`分别汇编成`.OBJ`，最终由`LINK`合并为`CAL7.EXE`。其中三个源文件采用同名、相容属性的`CODE2 SEGMENT PARA PUBLIC 'CODE'`，经链接组成一个代码段。**文件边界和代码段边界并不相同**：跨文件调用仍可使用近调用；`CODE1`调用`CODE2`中的过程才采用远调用。

### 2.2 日历算法与宏

保留作业6的公历计算：能被400整除，或能被4整除但不能被100整除的年份为闰年。根据年份、当年此前累计天数和闰年修正，求该月1日为星期几，随后按星期日到星期六输出。年份限定为1900～2099，月份限定为1～12，对不合法输入重新提示。

`PRINT_TEXT`宏依次展开为`PUSH AX`、`PUSH DX`、`LEA DX,字符串`、`MOV AH,09H`、`INT 21H`、`POP DX`、`POP AX`。在`CAL_MAIN.LST`和`CAL_VIEW.LST`中可以看到这些展开后的机器指令，因此**宏调用不是CPU执行的`CALL`指令**，也不产生普通的`CALL/RET`返回地址。宏中的`PUSH/POP`仍会临时使用栈。

### 2.3 链接段布局

`CAL7.MAP`中的链接映射如下（这里是映像相对地址，不直接等于DEBUG中的运行时CS）：

| 段 | 起点 | 长度 | 说明 |
| --- | --- | --- | --- |
| `DATA` | `00000H` | `0140H` | 字符串、年月、天数表 |
| `STACKSEG` | `00140H` | `0100H` | 256字节栈 |
| `CODE1` | `00240H` | `00DAH` | 主程序和输入 |
| `CODE2` | `00320H` | `0186H` | 输出、计算、I/O过程 |

本次DEBUG加载后观察到`CODE1`的`CS=0E2A`、`CODE2`的`CS=0E38`，两段相差`000EH`个段落，符合链接映像中代码段起点相差`00E0H`字节的结果。

## 三、编译运行结果

MASM 5.0对四个模块分别汇编，`.LST`结尾均显示`0 Warning Errors`、`0 Severe Errors`；LINK 3.60生成`CAL7.EXE`及`CAL7.MAP`。程序实际输入年份`2026`、月份`11`，显示2026年11月日历，首日为星期日，共30天，输出正确。

![图1：2026年11月日历运行结果](images/01_calendar_output.png)

## 四、CALL/RET机器码与单步实验

### 4.1 三种CALL的最终机器码

| 调用场景 | 调用位置 | DEBUG实际机器码 | 目标地址 | 类型 |
| --- | --- | --- | --- | --- |
| 同源文件、同代码段：`CALL READ_UINT` | `0E2A:001B` | `E8 5D 00` | `0E2A:007B` | NEAR，相对16位位移 |
| 不同源文件、同代码段：`CALL GET_INFO` | `0E38:0044` | `E8 59 00` | `0E38:00A0` | NEAR，相对16位位移 |
| 不同源文件、不同代码段：`CALL SHOW_CALENDAR` | `0E2A:0071` | `9A 00 00 38 0E` | `0E38:0000` | FAR，段地址与偏移 |

`E8`后跟16位有符号相对位移，基准是下一条指令的IP；例如`007BH-(001BH+3)=005DH`，故为`E8 5D 00`。`9A`后为目标`offset16`和`segment16`，采用小端序排列。`.LST`中`R`、`E`代表重定位相关标记，跨文件调用的占位字节需由链接器修正；以上表格以DEBUG中最终EXE的实际字节为准。

### 4.2 同文件、同代码段NEAR CALL/RET

在`CAL_MAIN.ASM`的`START`中调用`READ_UINT`，DEBUG观察到：

| 时点 | CS | IP | SP | 栈的关键内容 |
| --- | --- | --- | --- | --- |
| CALL前 | `0E2A` | `001B` | `0100` | 栈顶尚未写入本次返回地址 |
| CALL后 | `0E2A` | `007B` | `00FE` | `SS:00FE = 1E 00`，即返回IP=`001E` |
| RET前 | `0E2A` | `00D9` | `00FE` | 栈顶为返回IP=`001E` |
| RET后 | `0E2A` | `001E` | `0100` | 返回IP已弹出，SP恢复 |

`READ_UINT`的`RET`机器码为`C3`。近调用只把返回IP压栈2字节，返回时弹出2字节，整个过程CS不变。

![图2：同文件NEAR CALL前](images/05_near_local_before.png)

![图3：同文件NEAR CALL后，SP由0100降至00FE](images/06_near_local_after.png)

![图4：同文件NEAR RET前后，返回001E](images/07_near_local_ret.png)

### 4.3 不同文件、同代码段NEAR CALL/RET

`CAL_VIEW.ASM`中的`SHOW_CALENDAR`调用`CAL_MATH.ASM`中的`GET_INFO`。两个模块分开汇编，但过程同属合并后的`CODE2`。

| 时点 | CS | IP | SP | 栈的关键内容 |
| --- | --- | --- | --- | --- |
| CALL前 | `0E38` | `0044` | `00EA` | 尚未压入本次返回IP |
| CALL后 | `0E38` | `00A0` | `00E8` | `SS:00E8 = 47 00`，即返回IP=`0047` |
| RET前 | `0E38` | `010E` | `00E8` | 栈顶仍为返回IP=`0047` |
| RET后 | `0E38` | `0047` | `00EA` | IP和SP恢复，CS不变 |

实际CALL字节为`E8 59 00`，RET字节为`C3`。证明**跨源文件并不必然使用远调用，真正决定近/远调用的是目标代码段及过程声明**。

![图5：跨文件NEAR CALL前](images/08_near_external_before.png)

![图6：跨文件NEAR CALL后，栈顶保存0047](images/09_near_external_after.png)

![图7：跨文件NEAR RET前后](images/10_near_external_ret.png)

### 4.4 不同文件、不同代码段FAR CALL/RETF

`CAL_MAIN.ASM`的`CODE1`远调用`CAL_VIEW.ASM`的`SHOW_CALENDAR`，调用前通过两次`PUSH`依次传入月份和年份（各2字节）。DEBUG观察结果：

| 时点 | CS | IP | SP | 栈的关键内容 |
| --- | --- | --- | --- | --- |
| FAR CALL前 | `0E2A` | `0071` | `00FC` | 年份、月份参数已压栈 |
| FAR CALL后 | `0E38` | `0000` | `00F8` | 保存返回IP=`0076`、返回CS=`0E2A` |
| RETF前 | `0E38` | `009A` | `00F8` | 栈顶仍保存返回IP、CS及参数 |
| RETF后 | `0E2A` | `0076` | `0100` | 恢复返回CS:IP并清理两个参数 |

FAR CALL执行后的栈布局如下（每个值为16位，低字节在前）：

| 地址 | 字节 | 含义 |
| --- | --- | --- |
| `SS:00F8` | `76 00` | 返回IP=`0076` |
| `SS:00FA` | `2A 0E` | 返回CS=`0E2A` |
| `SS:00FC` | `EA 07` | 年份2026（`07EAH`） |
| `SS:00FE` | `0B 00` | 月份11（`000BH`） |

FAR CALL机器码为`9A 00 00 38 0E`，相较NEAR CALL额外保存CS，因此执行CALL时SP减4。`SHOW_CALENDAR`结尾为`CA 04 00`，DEBUG显示`RETF 0004`：先弹出IP和CS（4字节），再跳过2个参数（4字节），因此SP从`00F8`增加到`0100`。栈内旧字节可能仍保留，恢复现场依赖SP移动而非清零。

![图8：跨段FAR CALL前后，CS从0E2A变为0E38](images/02_far_call.png)

![图9：RETF 0004前，CS=0E38、IP=009A、SP=00F8](images/03_far_ret_before.png)

![图10：RETF 0004后，恢复0E2A:0076、SP=0100](images/04_far_ret_after.png)

## 五、对比与分析

| 比较维度 | NEAR CALL/RET | FAR CALL/RETF |
| --- | --- | --- |
| 本次CALL机器码 | `E8`+16位相对位移，共3字节 | `9A`+16位偏移+16位段值，共5字节 |
| CALL时CS | 不变 | 改为目标段 |
| CALL时IP | 跳至段内目标偏移 | 跳至目标段的偏移 |
| CALL时SP | 减2字节 | 减4字节 |
| 压入的返回地址 | IP | IP及CS |
| RET时SP | 加2字节 | 普通RETF加4字节；本题`RETF 4`加8字节 |
| 应用场景 | 同段过程；可跨源文件 | 跨代码段过程；本题也跨源文件 |

宏调用与过程调用也不同：宏在汇编期复制指令，不需要`CALL/RET`管理返回地址；过程在运行期跳转并把返回地址压栈，更适合复用较长的功能代码。多模块编译可以独立维护、分别汇编，再在链接时解析`PUBLIC/EXTRN`引用。

## 六、实验结论

本题将原有单文件日历程序拆成4个汇编源模块，保持输入、日历计算及输出功能，并通过公共段合并、外部过程声明、远过程和输出宏展示了模块化编程。实际MASM/LINK结果及DEBUG单步记录证明：同文件NEAR和跨文件NEAR都只保存返回IP，CS保持不变；跨段FAR同时保存并恢复CS与IP，且本题带参数的`RETF 4`完成额外栈空间清理。三种CALL的机器码和栈变化与8086指令语义一致，满足本题要求。

**附件说明：**`ASM`和`INC`为完整源程序，`BUILD7.BAT`为编译链接脚本，4份`.LST`和`CAL7.MAP`为机器码与段布局依据；`images/`为DOSBox-X实际调试截图。报告不重复附完整源码。
