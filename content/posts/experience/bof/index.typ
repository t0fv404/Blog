#import "/typst/site.typ": template
#show: template.with(
  title: "BOF 原理",
  description: "学习参考用，未在任何实战下使用。",
  date: datetime(year: 2026, month: 9, day: 29),
  // modified: datetime(year: 2026, month: 9, day: 28),
  category: "从0到1的计算机之旅/C2",
)

= BOF 原理

== 名词解释和约定说明

COFF 作为编译的中间产物，是 ELF 和 EXE 的基础。虽然包含有机器码，但是它并没有去完整的链接和地址修正，需要链接器进一步修正。

BOF（Beacon Object File）是遵循 Beacon 接口约定的 COFF 代码模块。Beacon 作为链接器和加载器。

BOF 的约定声明请查看 CS 官方的#link("https://github.com/Cobalt-Strike/bof_template")[模板仓库]，它规定了 BOF 的入口和可用接口。

社区实现的 BOF 链接：https://cobalt-strike.github.io/community_kit/

== BOF 文件格式

COFF 本质就是一个没有可选头的 PE 格式，当然稍微有点区别。

COFF 没有数据目录和导入导出表，因为还没有链接。但是它有用来给链接器看的重定位表，符号表和字符串表。详情可以看：https://learn.microsoft.com/zh-cn/windows/win32/debug/pe-format

=== 重定位表

COFF 在每个节后面都有一个重定位表，可以通过节表获得偏移量和重定位条数，负责记录本节第 X 个字节引用了符号 Y 的修补点。它的结构是：
```c
struct {
  DWORD VirtualAddress;   // 将重定位应用到的项的地址。 这是节开头的偏移量加上节的 RVA/Offset 字段的值。
  DWORD SymbolTableIndex; // 符号表中从零开始的索引。 此符号提供要用于重定位的地址。 如果指定的符号具有节存储类，则符号的地址是具有相同名称的第一个节的地址。
  WORD Type;              // 一个指示应执行的重定位类型的值。
}
```

=== 符号表

既然有重定位，那么就需要知道符号的具体地址和信息，COFF 存在一个专门的符号表。

符号表项结构为：
```c
struct {
    union {
        u8 short_name[8];         // 短名
        struct {
            u32 zeroes;           // 名字超过 8 个字节后，该字段设为 0
            u32 offset;           // 字符串表偏移
        } long_name;
    } name;
    u32 value;                    // 符号值，在 SectionNumber > 0 时，代表字节偏移；SectionNumber = 0 时，Value > 0 则代表 COMMON 符号所需的空间大小，等于 0 则代表未定义符号；SectionNumber = -1 则为符号所代表的值
    i16 section_number;           // 符号在哪个节号下，或者特殊值 0/-1/-2
    u16 type;                     // 类型
    ImageSymClass storage_class;  // 存储类，标识该符号是可跨目标文件解析的符号、文件内部符号，还是辅助/调试记录
    u8 number_of_aux_symbols;     // 辅助符号表项数
};
```

需要特别注意一种符号，叫做 COMMON 符号，这是 section_number = 0，但是 value 不为 0 的符号，这时 value 是这个符号的大小。这个类型的符号是未定义值的变量，需要链接器跨文件去寻找，但是由于 BOF 是单文件，所以不会出现这种符号。

=== 字符串表

符号表可能没法存放完整的符号名，就需要字符串表负责完整的存放。

符号表末尾就是字符串表，通过获取 COFF 标头中的符号表地址并加上符号数乘以符号大小来找到此表的位置。

COFF 字符串表的开头是包含字符串表其余部分的总大小（以字节为单位）的 4 个字节。 此大小包括大小字段本身，因此如果没有字符串，则此位置中的值将为 4。

大小后面是 COFF 符号表中的符号所指向的以 null 结尾的字符串。

== 加载器的工作原理

以下内容参考 #link("https://github.com/trustedsec/COFFLoader")[COFFLoader]。

我们可以总结 COFFLoader.c 中的 `RunCOFF()` 做法为以下步骤：
+ 解析文件结构，获取二进制基本信息
+ 分配内存并复制需要的节内容
+ 把需要填充地址的重定向内容填充符号表中的规定的地址
+ 为外部函数填充GOT地址
+ 从入口函数执行

我们详细地一步一步讲：
+

== Beacon 函数接口实现

beacon_compatibility.c 兼容层
