# 基于 8086 汇编语言的文本分析与字符转换系统

TEXTASM 运行在 DOS 下，支持单行 ASCII 文本的输入显示、五类字符统计、大小写转换和固定三位的凯撒加解密。输入上限为 80 字节。

## 构建和运行

使用课程提供的 Microsoft MASM 5.00 和 LINK 3.60。把仓库根目录挂载为 DOSBox-X 的 C 盘，并将 `MASM.EXE` 和 `LINK.EXE` 放在根目录。若 C 盘尚未挂载，先执行 `MOUNT C "仓库的实际 Windows 路径"`。

```dos
C:
CD \FINALP~1
DIR TEXTASM.ASM
C:\MASM.EXE TEXTASM.ASM,TEXTASM.OBJ,TEXTASM.LST;
C:\LINK.EXE TEXTASM.OBJ,TEXTASM.EXE,TEXTASM.MAP;
TEXTASM.EXE
```

`FINALP~1` 是课程环境中实测的 `FinalProject` 短目录名。如果短名不同，在 C 盘根目录用 `DIR /AD` 查看。确认 `DIR TEXTASM.ASM` 能列出源码后再汇编。

MASM 生成 `TEXTASM.OBJ` 和 `TEXTASM.LST`。汇编成功后再执行 LINK，生成 `TEXTASM.EXE` 和 `TEXTASM.MAP`。命令末尾的分号表示对后续选项采用默认设置。

## 使用示例

运行程序后，选 `1` 输入 `Hello World 123!`，再选 `3`。结果为总数 16、大写 2、小写 8、数字 3、空格 2、其他 1。选 `4` 和 `5` 可查看大小写转换，选 `0` 返回 DOS。菜单编号和文本均以回车提交。

[项目开发文档](项目开发文档.md) · [验收记录](TEST_PLAN.md)
