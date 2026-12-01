#import "/typst/site.typ": template
#show: template.with(
  title: "Make",
  description: "我不想读和写 makefile",
  date: datetime(year: 2026, month: 9, day: 1),
  // modified: datetime(year: 2025, month: 1, day: 1),
  category: "environment/build",
  lang: "zh",
)

= Make

对于 Make 没什么好说的，我要学习它是因为后续打算参与到一生一芯了，而一生一芯中最重要的项目之一就是 NJU PA 了。我至今都未忘记第一次看到 PA 中那恐怖的 Makefile 的绝望感，这也是让我放弃写完 PA3 的重要原因之一。

但是既然下定决心，就不得不克服这座大山，我打算把 Make、Autotools、Cmake 和 Xmake 都好好的学习一遍，彻底搞懂构建系统。

另外推荐 https://zhuanlan.zhihu.com/p/19674603104 这篇文章，关于构建系统的发展我认为讲得非常好。

== 顺序

make 执行时分为两个阶段。

第一阶段（读取与分析）：

+ 读入所有的 Makefile
+ 读入被 include 的其它 Makefile
+ 初始化文件中的变量
+ 推导隐式规则，并分析所有规则
+ 为所有的目标文件创建依赖关系链

第二阶段（执行）：

+ 根据依赖关系，决定哪些目标要重新生成
+ 执行生成命令

第一阶段中，变量在被使用时展开在使用的位置，但存在延迟——如果变量出现在依赖关系中，仅当这条依赖被决定要使用时才展开。

== 引入

```makefile
include <filenames>...
```

`include` 前面可有空字符，但不能是 `Tab` 开头。`<filenames>` 支持 Shell 文件模式（含路径和通配符）。

被引入文件的搜索路径依次为：当前目录 → `-I` / `--include-dir` 参数指定目录 → `<prefix>/include`（一般 `/usr/local/bin`）→ `/usr/gnu/include` → `/usr/local/include` → `/usr/include`。环境变量 `.INCLUDE_DIRS` 记录当前搜索目录列表。

应避免用 `-I` 指定上述默认目录，否则 make 会*忘掉所有已设定的包含目录（包括默认目录）*。

若引入的文件不存在，make 默认先警告并继续读取其他文件，最后重试仍失败才报致命错误。若希望文件缺失时直接继续执行，加 `-` 前缀或使用 `sinclude`：

```makefile
-include <filenames>...
sinclude <filenames>...
```

环境变量 `MAKEFILES` 的值会被类似 `include` 引入（空格分隔多个文件），但引入的 Makefile 的默认目标不生效，文件错误也被忽略。此变量影响所有 Makefile，不建议使用。

== 规则

=== 语法

```makefile
targets : prerequisites ; recipe
    recipe
```

- `targets`：目标文件，多个空格分隔，支持通配符
- `prerequisites`：依赖文件或目标
- `recipe`：shell 命令，*必须 Tab 开头*（紧接分号时除外）
- 行内换行用 `\`，注释用 `#`（字面 `#` 用 `\#`）

若 prerequisites 中任一文件比 target 新，或 target 不存在，则执行 recipe。若 target 的依赖本身也是 target 且不存在或过期，则继续递归查找该依赖的规则并执行。

多个目标共享同一套依赖和 recipe，等价于为每个目标分别展开规则。

Makefile 第一条 rule 的 target 为默认最终目标；若第一条有多个目标，取第一个。

recipe 前加 `-` 表示忽略该命令的错误。

=== 伪目标

如果一个 target 不需要任何依赖或者被推导成伪目标，那么这个 target 就被称为伪目标，我们只能通过显式命令执行。

为了避免和文件重名的这种情况，我们可以使用一个特殊的标记 `.PHONY` 来显式地指明一个目标是伪目标，*显式声明伪目标是一个好习惯*：

```makefile
.PHONY : clean
```

=== 静态模式

```makefile
<targets> : <target-pattern> : <prereq-patterns ...>
	<recipe>
```

make 逐个处理 `<targets>` 中的每个目标，流程为：

+ 将目标与 `<target-pattern>` 匹配，`%` 捕获到的值称为「茎」
+ 将 `<prereq-patterns>` 中的 `%` 替换为茎，得到实际依赖

例如 `foo.o bar.o : %.o : %.c`，对 `foo.o`：`%` 捕获 `foo` → 依赖 `%.c` 替换为 `foo.c`；对 `bar.o`：`%` 捕获 `bar` → 依赖 `bar.c`。等价于为每个 `X.o` 展开为 `X.o : X.c`。

目录匹配：若 `<target-pattern>` 不含 `/`，目录部分先剥离再匹配，茎不包含目录，依赖替换后再将目录加回。若含 `/`，茎只包含文件名部分，目录在模式中写死。例如 `src/foo.o src/bar.o : src/%.o : src/%.c`，茎为 `foo`、`bar`，依赖为 `src/foo.c`、`src/bar.c`。

文件名中的字面 `%` 用 `\%` 转义。

=== 自动生成

==== 隐含规则

不写目标规则时，make 从隐含规则库中自动推导。规则库中越靠前的越优先，即使显式写了依赖，*若无 recipe 仍可能被更靠前的隐含规则覆盖。如需阻止隐含规则推导，务必写出 recipe。*

`make -r` 取消所有内建隐含规则，`make -R` 取消内建隐含变量。

隐含命令：

#table(
  columns: (auto, auto, auto),
  align: (center + horizon, left + horizon, left + horizon),
  table.header([目标], [依赖推导], [生成命令]),
  [`<n>.o`], [`<n>.c`], [`$(CC) -c $(CPPFLAGS) $(CFLAGS)`],
  [`<n>.o`], [`<n>.cc` / `<n>.cpp` / `<n>.C`], [`$(CXX) -c $(CPPFLAGS) $(CXXFLAGS)`],
  [`<n>.o`], [`<n>.p`], [`$(PC) -c $(PFLAGS)`],
  [`<n>.o`], [`<n>.r`], [`$(FC) -c $(FFLAGS) $(RFLAGS)`],
  [`<n>.o`], [`<n>.F`], [`$(FC) -c $(FFLAGS) $(CPPFLAGS)`],
  [`<n>.o`], [`<n>.f`], [`$(FC) -c $(FFLAGS)`],
  [`<n>.o`], [`<n>.s`], [`$(AS) $(ASFLAGS)`],
  [`<n>.s`], [`<n>.S`], [`$(CPP) $(CPPFLAGS)`],
  [`<n>`], [`<n>.o`], [`$(CC) $(LDFLAGS) <n>.o $(LOADLIBES) $(LDLIBS)`],
  [`<n>.c`], [`<n>.y`], [`$(YACC) $(YFLAGS)`],
  [`<n>.c`], [`<n>.l`], [`$(LEX) $(LFLAGS)`],
  [`<n>.r`], [`<n>.l`], [`$(LEX) $(LFLAGS)`],
  [`<n>.ln`], [`<n>.c` / `<n>.y` / `<n>.l`], [`$(LINT) $(LINTFLAGS) $(CPPFLAGS) -i`],
  [`<n>.sym`], [`<n>.def`], [`$(M2C) $(M2FLAGS) $(DEFFLAGS)`],
  [`<n>.o`], [`<n>.mod`], [`$(M2C) $(M2FLAGS) $(MODFLAGS)`],
)


链接 Object 文件的隐含规则中，若不存在与目标同名的源文件，则须自己写规则，否则报错。

隐含命令变量：

`AR=ar`、`AS=as`、`CC=cc`、`CXX=g++`、`CO=co`、`CPP=$(CC) -E`、`FC=f77`、`GET=get`、`LEX=lex`、`PC=pc`、`YACC=yacc`、`YACCR=yacc -r`、`MAKEINFO=makeinfo`、`TEX=tex`、`TEXI2DVI=texi2dvi`、`WEAVE=weave`、`CWEAVE=cweave`、`TANGLE=tangle`、`CTANGLE=ctangle`、`RM=rm -f`

隐含参数变量：

`ARFLAGS=rv`、`ASFLAGS`、`CFLAGS`、`CXXFLAGS`、`COFLAGS`、`CPPFLAGS`、`FFLAGS`、`GFLAGS`、`LDFLAGS`、`LFLAGS`、`PFLAGS`、`RFLAGS`、`YFLAGS`

==== 隐含规则链

一个目标可能被一系列隐含规则串联作用（如 `.y` → `.c` → `.o`），称为隐含规则链。链中禁止同一目标出现两次，防止无限递归。make 会优化掉不必要的中间文件（如 `cc -o foo foo.c` 一步完成）。

中间目标特性：

+ 不存在时才触发中间规则
+ 成功生成最终目标后，中间文件被 `rm -f` 删除。

控制中间目标：

- `.INTERMEDIATE : <target>`：显式声明为中间目标
- `.SECONDARY : <target>`：阻止删除中间目标
- `.PRECIOUS : <target>`：按模式保留中间文件

==== 隐含规则搜索算法

设目标为 T。若 T 为 `archive(member)` 形式，算法运行两次（第一次找 T，第二次以 member 为 T 搜索）。

+ 分离 T 为目录部分 D 和文件名部分 N（如 `src/foo.o` → D=`src/`，N=`foo.o`）
+ 创建匹配 T 或 N 的模式规则列表。目标模式含 `/` 则匹配 T，否则匹配 N
+ 若存在匹配所有文件的模式（如 `%`），移除列表中其他规则
+ 移除无 recipe 的规则
+ 逐一测试列表中每条规则：
   + 推导茎 S（T 或 N 匹配 `%` 的非空部分）
   + 替换依赖中的 `%` 为 S，若目标模式不含 `/` 则将 D 加在依赖开头
   + 检查所有依赖是否都存在或理应存在（被定义为其他规则的目标或显式依赖即为「理应存在」）
   + 若全部满足，采用该规则，退出
+ 若步骤 5 未找到，对列表中每条规则继续搜索：
   + 跳过终止规则
   + 计算依赖文件（同步骤 5）
   + 检查依赖是否存在或理应存在
   + 对不存在的依赖，递归调用本算法
   + 若全部满足，采用该规则，退出
+ 仍未找到则尝试 `.DEFAULT` 规则，若有则将其 recipe 赋予 T

==== 自动生成依赖关系

编译器 `-M` 选项可自动生成源文件的头文件依赖关系。GNU 编译器中 `-M` 含系统头文件，`-MM` 仅用户头文件。

将每个 `.c` 的依赖关系存入 `.d` 文件，通过模式规则自动生成并 include 到主 Makefile：

```makefile
%.d: %.c
    @set -e; rm -f $@; \
    $(CC) -M $(CPPFLAGS) $< > $@.$$$$; \
    sed 's,\($*\)\.o[ :]*,\1.o $@ : ,g' < $@.$$$$ > $@; \
    rm -f $@.$$$$

sources = foo.c bar.c
include $(sources:.c=.d)
```

`$$$$` 代表随机数，sed 将依赖关系从 `main.o : main.c defs.h` 转为 `main.o main.d : main.c defs.h`，使 `.d` 自身也随源文件更新。`$(sources:.c=.d)` 将 `.c` 替换为 `.d`。注意 include 按序载入，最先载入的 `.d` 中的目标会成为默认目标。

== 通配符

支持 `*`、`?`、`~`（同 bash 的波浪线扩展一致）。

通配符可用在规则的目标、依赖和命令中。但变量定义中直接写通配符不会展开，需用 `wildcard` 函数：

```make
objects := $(wildcard *.o)
```

== 变量

应该把 Makefile 中的变量当成 C 语言中的宏定义。

=== 使用

==== 命名

字符、数字、下划线，不含 `:`、`#`、`=` 或空字符，大小写敏感。

==== 使用

加 `$` 并用 `()` 或 `{}` 包裹，如 `$(var)` 或 `${var}`。变量在使用处精确展开，类似 C 宏。

==== 赋值操作符

#table(
  columns: (auto, auto),
  align: (center + horizon, left + horizon),
  table.header([操作符], [行为]),
  [`=`], [递归展开：右侧变量可引用文件任意位置定义的值，每一次使用展开一次],
  [`:=`], [立即展开：右侧变量在定义时即展开，只能引用前面已定义的变量],
  [`?=`], [仅在变量未定义时赋值，等价于 `ifeq ($(origin <var>), undefined) ...`],
  [`+=`], [追加值，继承前次操作的赋值符行为],
)


*`=` 的隐患*：递归定义（如 `CFLAGS = $(CFLAGS) -O` 或 `A = $(B)` 且 `B = $(A)`）会导致无限展开（make 能检测并报错）；若配合 `wildcard` 或 `shell` 函数，因调用次数不可控，可能导致不可预知的错误。*建议在这种情况使用 `:=`*。

*`+=` 的实际符号*：若变量未定义过，`+=` 自动变为 `=`。若前次为 `:=`，`+=` 以 `:=` 行为追加；若前次为 `=`，make 自动处理递归定义问题。

==== 覆盖

命令行参数设置的变量会覆盖 Makefile 中的同名赋值。要在 Makefile 中强制覆盖命令行变量，使用 `override`：

```makefile
override <variable> = <value>
override <variable> := <value>
override <variable> += <more text>
override define <variable>
...
endef
```

=== 环境变量

系统环境变量自动载入，但 Makefile 中同名定义优先。`make -e` 则环境变量优先。

嵌套调用时，上层变量需用 `export` 传递，`unexport` 禁止：

```makefile
export <variable ...>
unexport <variable ...>
export                     # 传递所有变量
```

`SHELL` 和 `MAKEFLAGS` 无论如何都向下传递。

=== 不同种变量

==== 多行变量

```makefile
define <name>
<text>
endef
```

工作方式同 `=`，可包含换行。若用于定义命令序列，内容须以 Tab 开头，否则 make 不视为命令。

==== 嵌套变量引用

变量的值可作为变量名再取值，可多层嵌套：

```makefile
x = y
y = z
a := $($(x))          # $(x) → y → $(y) → z
a := $($($(x)))       # 多层嵌套

first_second = Hello
a = first
b = second
all = $($a_$b)        # → $(first_second) → Hello
```

==== 目标变量

```makefile
<target> : <var> = <value>
<target> : override <var> = <value>
```

该变量仅对 `<target>` 及其依赖链条中的所有规则生效，可与全局变量同名。

==== 模式变量

```makefile
<pattern> : <var> = <value>
<pattern> : override <var> = <value>
```

对所有匹配该模式的目标生效。`<pattern>` 须含 `%`。

=== 替换

==== 变量值替换

```makefile
$(<var>:<a>=<b>)        # 将 var 中所有以 a 结尾的 a 替换为 b
$(<var>:<pattern>=<replacement>)  # 模式替换，pattern 须含 %
```

`$(<var>:<pattern>=<replacement>)` 等价于 `$(patsubst <pattern>,<replacement>,$(<var>))`。

==== 空格变量

定义一个值为空格的变量：

```makefile
nullstring := 
space := $(nullstring) # end of the line
```

利用空变量标记值开始，`#` 注释符标记值结束。注意 `#` 的这种特性：若 `#` 前有空格，这些空格会成为变量值的一部分。

=== 自动化变量

自动化变量将模式定义的一系列文件自动逐个取出，仅可用于规则的 recipe 中。

#table(
  columns: (auto, auto),
  align: (center + horizon, left + horizon),
  table.header([变量], [含义]),
  [`$@`], [目标文件集。多目标时依次取每一个],
  [`$%`], [仅当目标为函数库文件时，表示成员名；否则为空],
  [`$<`], [第一个依赖文件。依赖以模式定义时，逐个取出],
  [`$?`], [所有比目标新的依赖文件，空格分隔],
  [`$^`], [所有依赖文件，空格分隔，去重],
  [`$+`], [所有依赖文件，空格分隔，不去重],
  [`$*`], [目标模式中 `%` 及其之前的部分（茎）。若无模式但后缀为 make 识别，则取除后缀外的部分；后缀不可识别则为空。此特性不兼容于其他版本 make，应尽量避免],
)


`$@`、`$<`、`$%`、`$*` 展开为单个文件，`$?`、`$^`、`$+` 展开为文件列表。

搭配 `D` / `F` 取目录或文件名：

#table(
  columns: (auto, auto, auto),
  align: (center + horizon, left + horizon, left + horizon),
  table.header([写法], [等价函数], [含义]),
  [`$(@D)`], [`$(dir $@)`], [`$@` 的目录部分，无 `/` 则为 `.`],
  [`$(@F)`], [`$(notdir $@)`], [`$@` 的文件名部分],
  [`$(*D)`、`$(*F)`], [同上], [茎的目录和文件部分],
  [`$(%D)`、`$(%F)`], [同上], [函数库成员名的目录和文件部分],
  [`$(<D)`、`$(<F)`], [同上], [第一个依赖的目录和文件部分],
  [`$(^D)`、`$(^F)`], [同上], [所有依赖的目录和文件部分（去重）],
  [`$(+D)`、`$(+F)`], [同上], [所有依赖的目录和文件部分（不去重）],
  [`$(?D)`、`$(?F)`], [同上], [被更新依赖的目录和文件部分],
)


== 命令

每条 recipe 按顺序逐条执行，默认 Shell 为 `/bin/sh`。行间空格或空行被忽略，但以 Tab 开头的空行视为空命令。

=== 显示控制

- `@` 前缀：不打印该命令本身
- `make -n` / `--just-print` / `--dry-run` / `--recon`：只打印命令，不执行
- `make -s` / `--silent` / `--quiet`：全面禁止命令回显

=== 命令执行

每行 recipe 默认在独立子 Shell 中执行。若需共享执行环境，必须用 `;` 写在同一行：

```makefile
exec:
    cd /home/hchen; pwd
```

=== 错误处理

make 检测每条命令的返回码，非零则终止当前规则乃至所有规则。

忽略错误的方式（按作用范围从小到大）：

+ 单条命令前加 `-`（Tab 之后）
+ 规则以 `.IGNORE` 为目标，则该规则所有命令忽略错误
+ `make -i` / `--ignore-errors`：全局忽略
+ `make -k` / `--keep-going`：出错后终止当前规则但继续其他规则

=== 嵌套执行

```makefile
subsystem:
    $(MAKE) -C subdir
```

等价于 `cd subdir && $(MAKE)`。使用 `$(MAKE)` 宏变量利于参数传递。

总控 Makefile 的变量通过 `export` 传递到下级，但不会覆盖下级 Makefile 定义（除非 `-e`）。`SHELL` 和 `MAKEFLAGS` 总是向下传递。`-C`、`-f`、`-h`、`-o`、`-W` 参数不向下传递。若不想传递参数：

```makefile
subsystem:
    $(MAKE) -C subdir MAKEFLAGS=
```

`-w` / `--print-directory` 打印进出目录信息（`-C` 自动启用，`-s` 则失效）。

=== 命令包

```makefile
define <name>
<recipe>
endef

<target> : <prereq>
    $(<name>)
```

包内可使用自动化变量。执行时包内每条命令依次独立执行。

== 条件判断

```makefile
<conditional-directive>
<text-if-true>
else
<text-if-false>
endif
```

#table(
  columns: (auto, auto, auto),
  align: (center + horizon, left + horizon, left + horizon),
  table.header([指令], [语法], [条件]),
  [`ifeq`], [`ifeq (<arg1>, <arg2>)` / `ifeq '<arg1>' '<arg2>'` / `ifeq "<arg1>" "<arg2>"`], [两参数相等为真],
  [`ifneq`], [同上], [两参数不等为真],
  [`ifdef`], [`ifdef <var>`], [变量已定义且非空为真],
  [`ifndef`], [`ifndef <var>`], [变量未定义或为空为真],
)


参数中可使用函数。`ifdef` 仅测试变量是否定义，不展开其值——若 `bar=` 且 `foo=$(bar)`，则 `ifdef foo` 为真（foo 已定义，即使值为空串）。

`<conditional-directive>` 行不能以 Tab 开头。条件在读取 Makefile 时计算，不可使用自动化变量。一个条件语句不能跨文件拆分。

== 函数

调用：`$(<func> <args>)` 或 `${<func> <args>}`，参数逗号分隔。函数和变量的括号风格应统一。

=== 字符串处理

#table(
  columns: (auto, auto),
  align: (center + horizon, left + horizon),
  table.header([函数], [说明]),
  [`$(subst <from>,<to>,<text>)`], [将 text 中所有 from 替换为 to],
  [`$(patsubst <pat>,<repl>,<text>)`], [将 text 中匹配 pat 的单词替换为 repl；pat 含 `%` 匹配茎，repl 的 `%` 对应茎；字面 `%` 用 `\%`],
  [`$(strip <str>)`], [去除 str 首尾空格],
  [`$(findstring <find>,<in>)`], [在 in 中查找 find，找到返回 find，否则返回空],
  [`$(filter <pat...>,<text>)`], [保留 text 中匹配任一 pat 的单词],
  [`$(filter-out <pat...>,<text>)`], [去除 text 中匹配任一 pat 的单词],
  [`$(sort <list>)`], [升序排序，去重],
  [`$(word <n>,<text>)`], [取第 n 个单词（1-based），n 超限返回空],
  [`$(wordlist <s>,<e>,<text>)`], [取第 s 到 e 个单词；s 超限返回空，e 超限取到末尾],
  [`$(words <text>)`], [单词总数],
  [`$(firstword <text>)`], [第一个单词，等价于 `$(word 1,<text>)`],
)

=== 文件名操作

#table(
  columns: (auto, auto),
  align: (center + horizon, left + horizon),
  table.header([函数], [说明]),
  [`$(dir <names...>)`], [取目录部分（最后一个 `/` 之前），无 `/` 返回 `./`],
  [`$(notdir <names...>)`], [取文件名部分（最后一个 `/` 之后）],
  [`$(suffix <names...>)`], [取后缀（含 `.`），无后缀返回空],
  [`$(basename <names...>)`], [去掉后缀],
  [`$(addsuffix <suf>,<names...>)`], [每个单词后加 suf],
  [`$(addprefix <pre>,<names...>)`], [每个单词前加 pre],
  [`$(join <l1>,<l2>)`], [对应拼接。l1 多出保留原样，l2 多出复制到 l1 中],
)


=== 参数化展开

```makefile
$(foreach <var>,<list>,<text>)
$(call <expr>,<parm1>,<parm2>,...)
```

两者都是「参数替换后展开」的模板机制。`<var>` 为临时局部变量，作用域仅限函数内。

`foreach` 遍历 `<list>`，将每个单词依次赋给 `<var>`，计算 `<text>`，结果空格拼接。`call` 将 `<expr>` 中的 `$(1)`、`$(2)` 等依次替换为对应参数，参数次序可自定义，注意多余空格会被保留。

```makefile
names := a b c d
files := $(foreach n,$(names),$(n).o)   # a.o b.o c.o d.o

reverse = $(2) $(1)
foo = $(call reverse,a,b)               # b a
```

=== 控制流

```makefile
$(if <condition>,<then>[,<else>])
$(error <text ...>)
$(warning <text ...>)
```

`if`：`<condition>` 非空则返回 `<then>`，否则返回 `<else>`（省略则返回空）。`<then>` 和 `<else>` 仅一个被计算。

`error`：输出错误并终止 make。并非定义时立即触发，而是当所在变量被展开时触发。

`warning`：输出警告，make 继续执行。

=== origin

```makefile
$(origin <var>)
```

参数不加 `$`。返回值：

- `undefined`：从未定义
- `default`：默认定义（如 `CC`）
- `environment`：环境变量，且 `-e` 未开启
- `file`：定义在 Makefile 中
- `command line`：命令行定义
- `override`：被 override 重新定义
- `automatic`：自动化变量

常用于区分变量来源以决定是否覆盖：

```makefile
ifdef bletch
    ifeq "$(origin bletch)" "environment"
        bletch = barf, gag, etc.
    endif
endif
```

若用 `override` 直接覆盖，虽能覆盖环境变量，但也会覆盖命令行变量，不如 origin 精细。

=== shell

```makefile
$(shell <cmd>)
```

执行 shell 命令，返回输出（去除尾随换行）。反引号 \` 同效。每次调用新开子进程，大量使用影响性能。隐式规则可能使 shell 执行次数远超预期。

== 函数库文件

=== 语法

```makefile
<archive>(<member1> <member2> ...) : <prerequisites>
    ar cr <archive> <member1> <member2>
```

`<member>` 可使用通配符 `*.o`。`$%` 为成员名，`$@` 为库名。

=== 隐含规则

当目标为 `a(m)` 形式，搜索隐含规则时会将目标转换为 `(m)`。若成员符合 `%.o` 模式，make 自动推导：`bar.c` → `bar.o` → 打包入库。

=== 后缀规则

```makefile
.c.a:
    $(CC) $(CFLAGS) $(CPPFLAGS) -c $< -o $*.o
    $(AR) r $@ $*.o
    $(RM) $*.o
```

等效于：

```makefile
(%.o) : %.c
    $(CC) $(CFLAGS) $(CPPFLAGS) -c $< -o $*.o
    $(AR) r $@ $*.o
    $(RM) $*.o
```

=== 注意事项

并行（`-j`）操作同一函数库文件时，多个 `ar` 命令可能同时运行致文件损坏，应避免。

== 文件搜寻

`VPATH` 指定依赖和目标的搜索路径，冒号分隔，当前目录始终优先：

```makefile
VPATH = src:../headers
```

`vpath`（关键字，全小写）更灵活，可为不同模式分别指定路径：

```makefile
vpath <pattern> <directories> # 指定
vpath <pattern>               # 清除该模式       
vpath                         # 清除所有         
```

`<pattern>` 须含 `%`。同一 pattern 多次出现时按先后顺序搜索。

== make 运行

=== 退出码

- `0`：成功
- `1`：出现错误
- `2`：`-q` 选项下目标无需更新

=== 指定 Makefile

默认搜索顺序：`GNUmakefile` → `makefile` → `Makefile`。推荐用 `Makefile`（`GNUmakefile` 仅 GNU make 识别）。指定文件：

```bash
make -f Make.Linux
make --file Make.Solaris
```

多次 `-f` 则所有文件合并执行。

=== 指定目标

```bash
make <target>
```

除 `-` 开头或含 `=` 的目标（被解析为参数或变量）外，任何目标均可指定为终极目标，包括隐含目标。

环境变量 `MAKECMDGOALS` 存放命令行指定的目标列表，未指定则为空。可用于条件判断：

```makefile
ifneq ($(MAKECMDGOALS),clean)
    include $(sources:.c=.d)
endif
```

=== 常用伪目标约定

`clean` 一般放文件末尾。

- `all`：编译所有目标
- `clean`：删除所有产物
- `install`：安装已编译程序
- `print`：列出变更的源文件
- `tar`：打包备份
- `dist`：压缩发布
- `TAGS`：更新所有目标
- `check` / `test`：测试流程

=== 参数总表

#table(
  columns: (auto, auto),
  align: (center + horizon, left + horizon),
  table.header([参数], [作用]),
  [`-b`、`-m`], [忽略其他版本兼容性],
  [`-B`、`--always-make`], [强制重编译所有目标],
  [`-C <dir>`、`--directory=<dir>`], [指定工作目录；多次使用时后续路径以前一路径为基准],
  [`--debug[=<opts>]`], [调试信息：`a`=全部，`b`=基本，`v`=详细，`i`=隐含规则，`j`=任务，`m`=makefile],
  [`-d`], [等价于 `--debug=a`],
  [`-e`、`--environment-overrides`], [环境变量覆盖 Makefile 变量],
  [`-f=<file>`、`--file=<file>`、`--makefile=<file>`], [指定 Makefile],
  [`-h`、`--help`], [帮助],
  [`-i`、`--ignore-errors`], [全局忽略错误],
  [`-I <dir>`、`--include-dir=<dir>`], [include 搜索目录，可多次使用],
  [`-j [<N>]`、`--jobs[=<N>]`], [并行任务数，无 N 则不限制；多个 `-j` 仅最后一个有效],
  [`-k`、`--keep-going`], [出错后终止当前规则但继续其他规则],
  [`-l <load>`、`--load-average[=<load>]`], [负载上限],
  [`-n`、`--just-print`、`--dry-run`、`--recon`], [只打印不执行],
  [`-o <file>`、`--old-file=<file>`、`--assume-old=<file>`], [不重新生成指定文件，即使依赖更新],
  [`-p`、`--print-data-base`], [输出所有规则和变量；配合 `-f /dev/null` 可查看预设值],
  [`-q`、`--question`], [只检查不执行，0=需更新，2=错误],
  [`-r`、`--no-builtin-rules`], [取消所有内建隐含规则],
  [`-R`、`--no-builtin-variables`], [取消内建隐含变量],
  [`-s`、`--silent`、`--quiet`], [静默，不输出命令],
  [`-S`、`--no-keep-going`、`--stop`], [取消 `-k`],
  [`-t`、`--touch`], [只 touch 目标],
  [`-v`、`--version`], [版本信息],
  [`-w`、`--print-directory`], [打印进出目录信息],
  [`--no-print-directory`], [禁止 `-w`],
  [`-W <file>`、`--what-if=<file>`、`--new-file=<file>`、`--assume-file=<file>`], [假定文件需更新],
  [`--warn-undefined-variables`], [警告未定义变量],
)