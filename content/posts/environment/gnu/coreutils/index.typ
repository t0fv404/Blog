#import "/typst/site.typ": template
#show: template.with(
  title: "Coreutils",
  description: "GNU coreutils findutils diffutils patch grep gawk 介绍说明",
  date: datetime(year: 2026, month: 8, day: 31),
  // modified: datetime(year: 2025, month: 1, day: 1),
  category: "environment/GNU",
  lang: "zh",
)


#let command-table(..cells) = table(
  columns: (1.2fr, 1.5fr, 4fr),
  align: (center + horizon, center + horizon, left + horizon),
  table.header([来源], [名字], [作用]),
  ..cells,
)

#let option-table(..cells) = table(
  columns: (1.8fr, 5.2fr),
  align: (left + horizon, left + horizon),
  table.header([选项 / 语法], [说明]),
  ..cells,
)

#let logic-table(..cells) = table(
  columns: (1.3fr, 2.9fr, 2.8fr),
  align: (left + horizon, left + horizon, left + horizon),
  table.header([规则], [例子], [含义]),
  ..cells,
)

= GNU 用户态命令索引

== 最复杂的命令详解

GNU utils 的中文文档还是比较清楚的，但是对于复杂命令来说解释得有点不够，我在这里按照自己的语言重新解释一遍比较复杂的命令。

其实也就是 grep、find、sed 和 diff 罢了，至于 awk，那是语言不是工具（笑）。

=== awk

参考 https://zhuanlan.zhihu.com/p/1978240990377686337
官方文档 https://www.gnu.org/software/gawk/manual/gawk.html

=== grep

用途：从输入记录中选择匹配模式的记录。默认以换行分隔记录；`-z` 时以 NUL 字节分隔。未给出 `FILE` 时读取标准输入；文件名 `-` 也代表标准输入。`-G`、`-E`、`-F`、`-P` 应当四选一。

退出状态：`0` 表示至少选中一条记录，`1` 表示没有选中记录，`2` 表示命令、正则或输入错误。脚本中不能把 `1` 一律当成程序故障。

用法：
```bash
grep [OPTION]... PATTERNS [FILE]...
grep [OPTION]... -e PATTERN... -f PATTERN_FILE... [FILE]...
```

==== 匹配引擎与模式来源

#option-table(
  [`-G`, `--basic-regexp`], [使用 BRE 基本正则表达式，也是默认模式。`.`、`*`、`^`、`$`、字符类等有特殊含义；分组和重复次数通常写成 `\(...\)`、`\{m,n\}`。GNU 扩展支持 `\+`、`\?`、`\|`。],
  [`-E`, `--extended-regexp`], [使用 ERE 扩展正则表达式。分组、分支和量词可直接写成 `(...)`、`|`、`+`、`?`、`{m,n}`，通常比 BRE 易读；可替代旧命令 `egrep`。],
  [`-F`, `--fixed-strings`], [将每个模式当作字面字符串，完全不解释正则元字符。适合搜索 URL、错误消息或大量固定关键词，可替代旧命令 `fgrep`。],
  [`-P`, `--perl-regexp`], [使用 PCRE2 正则。可使用 `\d`、非捕获分组、前瞻和后顾等高级语法，但这是 GNU 扩展，某些构建或系统不支持。],
  [`-e PATTERN`, `--regexp=PATTERN`], [追加一条匹配模式；可多次指定，任一模式匹配即可。模式以 `-` 开头时应使用此选项，例如 `grep -e '-error' file`。],
  [`-f FILE`, `--file=FILE`], [从模式文件读取规则。默认每一行是一条模式，所有模式做逻辑“或”；它读取的是匹配规则，不是待搜索内容。空的模式文件没有规则，任何行都不匹配；模式文件中的空行则是一条空模式，会匹配每条输入记录。],
  [`-i`, `--ignore-case`], [匹配时忽略大小写，受当前 locale 影响。],
  [`--no-ignore-case`], [显式恢复大小写敏感匹配，可覆盖前面的 `-i`。],
  [`-v`, `--invert-match`], [反选：输出不匹配任一模式的记录。],
  [`-w`, `--word-regexp`], [仅匹配完整单词。单词边界通常由字母、数字和下划线决定，具体受 locale 影响。],
  [`-x`, `--line-regexp`], [要求整条记录都匹配模式。默认 grep 只要求模式出现在记录的任意位置。],
  [`-z`, `--null-data`], [把输入和输出记录分隔符改为 NUL 字节。适合处理可含换行的文件名或配合 `find -print0`。],
)

==== 输出与上下文

#option-table(
  [`-c`, `--count`], [每个输入文件只输出选中记录的数量；与 `-v` 一起使用时统计不匹配记录数。],
  [`-l`, `--files-with-matches`], [只输出至少存在一次匹配的文件名；一旦找到即可停止读取该文件。],
  [`-L`, `--files-without-match`], [只输出没有匹配的文件名。],
  [`-m NUM`, `--max-count=NUM`], [每个文件最多输出或统计 `NUM` 个选中记录后停止。],
  [`-o`, `--only-matching`], [每次只输出实际匹配到的子串，而不是整个记录；一条记录有多个不重叠匹配时会输出多行。],
  [`-q`, `--quiet`, `--silent`], [不输出内容，找到第一个匹配即成功退出。适合 `if grep -q ...` 这类脚本判断。],
  [`-s`, `--no-messages`], [不显示无法读取文件、权限不足等诊断信息；通常不应在排错时使用。],
  [`--color[=WHEN]`, `--colour[=WHEN]`], [用 ANSI 颜色标出匹配部分。常用值是 `auto`、`always`、`never`；颜色细节可由 `GREP_COLORS` 控制。],
  [`--line-buffered`], [尽量在每次输出后立即刷新标准输出，适合 `tail -f log | grep --line-buffered ERROR`。],
  [`-b`, `--byte-offset`], [在每条结果前显示记录起始字节偏移；与 `-o` 连用时显示匹配子串的偏移。],
  [`-n`, `--line-number`], [在结果前显示记录号。],
  [`-H`, `--with-filename`], [总是显示文件名，即使只搜索一个文件。],
  [`-h`, `--no-filename`], [不显示文件名，即使搜索多个文件。],
  [`--label=LABEL`], [从标准输入读取时，用 `LABEL` 代替默认的标准输入文件名标签。],
  [`-T`, `--initial-tab`], [在输出前缀后加制表符，使行号、偏移量和正文更容易对齐。],
  [`-Z`, `--null`], [文件名后写入 NUL 而不是换行，方便与 NUL 安全的后续命令组合。],
  [`-A NUM`, `--after-context=NUM`], [每条匹配记录后额外输出 `NUM` 条上下文记录。],
  [`-B NUM`, `--before-context=NUM`], [每条匹配记录前额外输出 `NUM` 条上下文记录。],
  [`-C NUM`, `-NUM`, `--context=NUM`], [每条匹配记录前后各输出 `NUM` 条上下文记录。],
  [`--group-separator=SEP`], [不连续匹配块之间输出 `SEP`；默认分隔线通常是 `--`。],
  [`--no-group-separator`], [不在不连续匹配块之间输出分隔线。],
)

==== 文件、目录与二进制数据

#option-table(
  [`-a`, `--text`], [即使文件含 NUL 字节，也按文本处理并显示匹配结果。],
  [`--binary-files=TYPE`], [设置二进制文件策略：`binary` 只报告存在匹配，`text` 等价于 `-a`，`without-match` 将二进制文件视为无匹配。],
  [`-I`], [等价于 `--binary-files=without-match`。],
  [`-d ACTION`, `--directories=ACTION`], [遇到目录时选择 `read`、`recurse` 或 `skip`；递归搜索通常用 `-r` 或 `-R` 表达。],
  [`-D ACTION`, `--devices=ACTION`], [设备、FIFO 等特殊文件的策略：`read` 或 `skip`。读取 FIFO 可能阻塞。],
  [`-r`, `--recursive`], [递归搜索子目录；通常仅跟随命令行明确给出的符号链接。],
  [`-R`, `--dereference-recursive`], [递归且跟随所有符号链接；可能进入循环、越过预期目录树或重复搜索。],
  [`--include=GLOB`], [递归时只检查基名匹配通配符的文件，例如 `--include='*.typ'`。],
  [`--exclude=GLOB`], [递归时跳过基名匹配通配符的文件。],
  [`--exclude-from=FILE`], [从文件逐行读取排除通配符。],
  [`--exclude-dir=GLOB`], [递归时跳过基名匹配通配符的目录。],
  [`-U`, `--binary`], [在 Windows 等区分文本和二进制模式的平台按二进制模式处理；Unix 上通常没有可见效果。],
  [`--help`], [显示简要帮助并退出。],
  [`-V`, `--version`], [显示 grep 版本并退出。],
)

=== find

用途：递归遍历目录树，并针对每一个路径从左至右计算表达式。

```bash
find [-H] [-L] [-P] [-D DEBUG] [-O LEVEL] [STARTING-POINT...] [EXPRESSION]
```

`find` 的路径参数以第一个表达式参数为界，因此路径以 `-` 开头时应写成 `./-name` 或绝对路径，不能依赖普通命令常见的 `--` 分隔方式。

==== 遍历范围

起始路径决定从哪里开始，例如 `find src tests ...` 会同时遍历两个目录。未指定时从当前目录 `.` 开始。以下选项决定是否进入某些目录、链接或文件系统，因此会直接影响哪些路径会被访问。

#option-table(
  [`-P`], [不跟随符号链接，默认行为。测试和输出使用链接本身的属性。必须放在起始路径之前。],
  [`-L`], [跟随所有符号链接；发现链接到目录时会继续遍历目标目录，并隐含 `-noleaf`。可能循环、重复搜索或越过预期目录树，必须谨慎使用。],
  [`-H`], [只跟随命令行中作为起始路径传入的符号链接，不跟随遍历过程中发现的链接。必须放在起始路径之前。],
  [`-follow`], [从该位置之后跟随符号链接，已废弃；优先在命令开头使用 `-L`。],
  [`-maxdepth N`], [最多下降 `N` 层；`-maxdepth 0` 只检查起始路径本身。],
  [`-mindepth N`], [不对深度小于 `N` 的路径执行测试和动作；`-mindepth 1` 常用于排除起始目录本身。],
  [`-mount`, `-xdev`], [不进入其他文件系统或设备上的目录，例如从 `/` 开始时不继续进入单独挂载的磁盘、NFS 或伪文件系统。],
  [`-files0-from FILE`], [从 NUL 分隔文件读取起始路径，避免命令行长度和特殊文件名问题。`-files0-from -` 表示从标准输入读取。],
  [`-ignore_readdir_race`], [路径在读取目录项后、检查属性前恰好消失时，不输出错误；清理高频变化目录时有用。],
  [`-noignore_readdir_race`], [恢复文件在遍历期间消失时的默认报错行为。],
  [`-noleaf`], [关闭基于目录硬链接数的旧遍历优化。通常不需要手动使用；`-L` 会自动启用它。],
)

==== 筛选条件

测试条件会为当前路径计算真或假。数值参数通常遵循：`n` 表示等于、`+n` 表示大于、`-n` 表示小于。以天计的时间测试会按完整 24 小时块取整，因此要精确按日期筛选时优先使用 `-newermt`。

===== 名称、路径与正则

#option-table(
  [`-name GLOB`], [文件基名匹配 shell 通配符，不含目录部分；应写成 `-name '*.log'`，避免 shell 预先展开 `*`。],
  [`-iname GLOB`], [同 `-name`，但忽略大小写。],
  [`-path GLOB`, `-wholename GLOB`], [从起始路径开始的完整路径匹配 shell 通配符，例如 `-path '*/src/*.c'`。],
  [`-ipath GLOB`, `-iwholename GLOB`], [同 `-path`，但忽略大小写；`-iwholename` 的可移植性较差。],
  [`-regextype TYPE`], [设置后续 `-regex`、`-iregex` 使用的正则方言；默认通常为 Emacs 风格。可运行 `find -regextype help` 查看可用类型。],
  [`-regex REGEX`], [完整路径必须匹配正则，不是子串搜索。因此常写成 `-regex '.*\\.c'` 或 `-regex '.*\\.(c|h)'`。],
  [`-iregex REGEX`], [同 `-regex`，但忽略大小写。],
)

===== 时间、大小与文件属性

#option-table(
  [`-daystart`], [让后续 `-amin`、`-atime`、`-cmin`、`-ctime`、`-mmin`、`-mtime` 从当天 00:00 计算，必须放在相关时间测试之前。],
  [`-amin N`, `-atime N`], [最后访问时间距今满足分钟或完整 24 小时块条件。],
  [`-cmin N`, `-ctime N`], [inode 状态最后改变时间满足条件。`ctime` 不是创建时间，权限、属主等元数据变化也会更新它。],
  [`-mmin N`, `-mtime N`], [文件内容最后修改时间满足分钟或完整 24 小时块条件。],
  [`-anewer FILE`, `-cnewer FILE`, `-newer FILE`], [当前文件的访问时间、状态改变时间、修改时间，分别晚于参考文件的修改时间。],
  [`-newerXY REF`], [当前文件的 `X` 时间晚于参考对象的 `Y` 时间。`a`、`B`、`c`、`m` 分别表示访问、创建、状态改变、修改时间；`Y=t` 时 `REF` 是日期文本。],
  [`-newermt DATE`], [常用的 `-newerXY` 形式：修改时间晚于日期，例如 `-newermt '2026-01-01'`。],
  [`-used N`], [最后访问时间比状态改变时间晚的天数满足条件。],
  [`-size N[UNIT]`], [按逻辑大小筛选并向上取整。单位为默认 `b` 的 512 字节块、`c` 字节、`w` 两字节字、`k` KiB、`M` MiB、`G` GiB。],
  [`-empty`], [匹配空普通文件或空目录。],
  [`-executable`], [当前用户可执行的文件，或可搜索的目录；考虑 ACL，但不应作为安全授权的唯一判断。],
  [`-readable`, `-writable`], [当前用户可读、可写；考虑 ACL，网络文件系统上可能不完全可靠。],
  [`-perm MODE`], [权限位必须与 `MODE` 完全相同，例如 `-perm 0644`。],
  [`-perm -MODE`], [`MODE` 中每一位都必须存在，例如 `-perm -u+w`。],
  [`-perm /MODE`], [`MODE` 中任意一位存在即可，例如 `-perm /222` 检查任意可写位。已废弃的 `-perm +MODE` 不应使用。],
  [`-uid N`, `-gid N`], [数字 UID 或 GID 满足数值条件。],
  [`-user NAME`, `-group NAME`], [文件属主或所属组为给定名称，也接受数字 ID。],
  [`-nouser`, `-nogroup`], [文件 UID 或 GID 在本机账户数据库中没有对应名称。],
  [`-links N`], [硬链接数量满足数值条件。],
  [`-inum N`], [inode 编号满足数值条件。],
  [`-samefile FILE`], [与 `FILE` 指向同一 inode，常用于找硬链接。],
  [`-fstype TYPE`], [文件所在文件系统类型匹配，例如 `ext4`、`nfs`；可用类型取决于系统。],
  [`-lname GLOB`, `-ilname GLOB`], [符号链接保存的目标文本匹配通配符，后者忽略大小写。启用 `-L` 时，除断链外通常不会匹配。],
  [`-context GLOB`], [SELinux 安全上下文匹配通配符，仅支持 SELinux 的系统可用。],
)

==== 条件并列规则

`find` 从左到右计算表达式，但会根据逻辑短路跳过不必要的右侧条件。优先级从高到低是逻辑非、逻辑与、逻辑或、逗号。

#logic-table(
  [相邻条件], [`find . -type f -name '*.c'`], [隐式逻辑与：只有同时是普通文件且名字匹配 `*.c` 时才为真。],
  [`-a`, `-and`], [`find . -type f -a -size +1M`], [显式逻辑与，左侧为假时右侧不计算；与相邻条件等价。],
  [`-o`, `-or`], [`find . \( -name '*.c' -o -name '*.h' \)`], [逻辑或：左侧为真时右侧不计算；匹配 `.c` 或 `.h`。],
  [`! EXPR`, `-not EXPR`], [`find . -type f \! -name '*.log'`], [逻辑非：匹配不是 `.log` 的普通文件。交互 shell 中 `!` 常要写成 `\!`。],
  [`\( EXPR \)`], [`find . -type f \( -name '*.c' -o -name '*.h' \)`], [改变默认优先级。反斜杠是为了让 shell 将括号作为参数传给 `find`。],
  [`EXPR1 , EXPR2`], [`find . -type f \( -printf '%p\\n' , -ls \)`], [逗号两侧都会执行，整体真值取右侧；这里对每个普通文件同时打印路径和详细信息。],
  [`-prune -o ...`], [`find . -type d -name .git -prune -o -type f -print`], [若当前路径是 `.git` 目录，左侧为真且 `-o` 短路，右侧不会执行；否则继续筛选和输出文件。],
  [`-true`, `-false`], [`find . -false -o -type f`], [恒真与恒假测试，主要用于调试表达式或构造特殊逻辑。],
)

==== 文件类型

#option-table(
  [`-type f`], [普通文件。最常用，例如 `find . -type f -name '*.txt'`。],
  [`-type d`], [目录。常和 `-prune`、`-empty`、`-maxdepth` 组合。],
  [`-type l`], [符号链接。默认 `-P` 下检查链接本身；`find -L . -type l` 常用于寻找断链。],
  [`-type b`, `-type c`], [块设备、字符设备。通常只会在 `/dev` 等系统目录中遇到。],
  [`-type p`, `-type s`], [FIFO 命名管道、Unix socket。],
  [`-type D`], [Solaris door 特殊文件，普通 Linux 系统通常不会遇到。],
  [`-type f,d`], [GNU 扩展，可用逗号一次匹配多个类型。],
  [`-xtype TYPE`], [普通文件时等同 `-type`；符号链接时检查链接目标的类型。例如 `find . -type l -xtype f` 找指向普通文件的链接。],
)

==== 输出与动作

`-print` 是没有其他动作时的默认行为。只要表达式中存在 `-print0`、`-printf`、`-exec`、`-delete` 等动作，默认 `-print` 就会被抑制。

#option-table(
  [`-print`], [输出当前路径并换行。],
  [`-print0`], [输出当前路径并以 NUL 结束。脚本中应优先配合 `xargs -0`，可安全处理空格、换行和引号。],
  [`-printf FORMAT`], [按格式输出，不自动追加换行。用于生成机器可读清单或自定义报表。],
  [`-fprint FILE`], [将当前路径和换行写入文件；目标文件会在开始时创建或截断。],
  [`-fprint0 FILE`], [将当前路径和 NUL 写入文件，适合交给后续 NUL 安全工具处理。],
  [`-fprintf FILE FORMAT`], [将格式化内容写入文件。],
  [`-ls`, `-fls FILE`], [输出或写入类似 `ls -dils` 的详细信息。],
  [`-exec CMD {} \;`], [每匹配一个路径执行一次命令。`{}` 替换为当前路径，`\;` 必须避免被 shell 解释。],
  [`-exec CMD {} +`], [批量将多个路径追加到命令末尾，通常比 `\;` 形式高效。`{}` 只能出现一次，且必须紧邻结尾的 `+`。],
  [`-execdir CMD {} \;`, `-execdir CMD {} +`], [在匹配文件所在目录执行命令，可减少路径解析竞争条件。`PATH` 不应含 `.`、空项或相对目录。],
  [`-ok CMD {} \;`, `-okdir CMD {} \;`], [分别是 `-exec`、`-execdir` 的交互确认版本；每次执行前要求用户确认。],
  [`-d`, `-depth`], [先输出目录内容，再处理目录本身。`-delete` 自动启用它，因此 `-prune` 和 `-delete` 不能有效组合。],
  [`-delete`], [删除当前文件或空目录。执行前应先将 `-delete` 换成 `-print` 检查目标；该动作隐含 `-depth`。],
  [`-quit`], [立即停止遍历。已经准备好的 `-exec ... {} +` 批处理会在退出前尽量执行。],
)

===== `-printf` 常用格式

#option-table(
  [`%p`, `%f`, `%h`], [完整路径、基名、父目录。],
  [`%P`, `%H`], [相对起始路径的路径、发现当前文件的起始路径。],
  [`%s`, `%b`, `%k`], [逻辑字节数、已分配的 512 字节块、已分配的 KiB 块。稀疏文件的逻辑大小和分配大小可能不同。],
  [`%m`, `%M`], [八进制权限位、符号权限字符串。],
  [`%u`, `%U`, `%g`, `%G`], [用户名、数字 UID、组名、数字 GID。],
  [`%i`, `%D`, `%n`, `%d`], [inode、设备号、硬链接数、相对于起始路径的深度。],
  [`%y`, `%Y`, `%l`], [文件类型字母、符号链接目标的类型、符号链接保存的目标文本。],
  [`%F`, `%S`, `%Z`], [文件系统类型、稀疏度、SELinux 安全上下文。],
  [`%a`, `%c`, `%t`], [访问、状态改变、修改时间的类 `ctime` 文本形式。],
  [`%A+FORMAT`, `%B+FORMAT`, `%C+FORMAT`, `%T+FORMAT`], [按 `strftime` 格式输出访问、创建、状态改变、修改时间；例如 `%TY-%Tm-%Td`。创建时间依赖文件系统和系统支持。],
  [`%A@`, `%T@`], [输出访问或修改时间的 Unix epoch 秒数，可带小数。],
  [`%%`, `\n`, `\t`, `\0`], [字面量百分号、换行、制表符、NUL。],
)

=== sed

用途：流编辑器。未指定脚本来源时，第一个非选项参数是脚本；指定了 `-e` 或 `-f` 后，全部非选项参数均是输入文件。未指定输入文件或指定 `-` 时读取标准输入。

退出状态：GNU sed 的常见退出状态为：`0` 成功，`1` 脚本或正则语法错误，`2` 无法打开输入文件，`4` 运行期 I/O 错误；`q` 和 `Q` 可返回自定义状态码。

```bash
sed [OPTION]... [SCRIPT] [INPUTFILE]...
```

==== 命令行选项

下文的“GNU 扩展”表示 GNU sed 支持、但 POSIX 不要求支持；它不等于“世界上只有 GNU sed 实现了它”。BSD sed、BusyBox sed 等可能实现相同扩展。

#option-table(
  [`-n`, `--quiet`, `--silent`], [禁止每轮结束时自动输出模式空间。通常与 `p` 或 `s///p` 组合，精确选择要打印的记录。],
  [`-e SCRIPT`, `--expression=SCRIPT`], [追加一段编辑脚本；可多次使用，所有脚本按给定顺序拼接执行。],
  [`-f FILE`, `--file=FILE`], [从文件读取编辑脚本；可与 `-e` 混用，也可多次使用。],
  [`-i[SUFFIX]`, `--in-place[=SUFFIX]`], [非 POSIX 的原地编辑功能。GNU sed 允许省略备份后缀：`-i.bak` 会保留 `file.bak`，无后缀会直接覆盖原文件，并隐含 `-s`。BSD sed 也常有 `-i`，但参数语法和细节不同。],
  [`--follow-symlinks`], [GNU sed 的非 POSIX 长选项，仅与 `-i` 有关：原地编辑时跟随符号链接并修改其目标；GNU 默认会替换链接本身。],

  [`-l N`, `--line-length=N`], [设置 `l` 命令显示长行时的换行宽度；`0` 表示不换行。],
  [`-s`, `--separate`], [将多个输入文件视为独立输入流；行号、`$`、地址范围会在每个文件重置。],
  [`-u`, `--unbuffered`], [最小化输入和输出缓冲，适合实时管道。],
  [`-z`, `--null-data`, `--zero-terminated`], [以 NUL 而非换行分隔记录。],
  [`-b`, `--binary`], [Windows 等区分文本和二进制模式的平台按二进制模式打开文件；Unix 上通常没有可见效果。],

  [`-E`, `-r`, `--regexp-extended`], [使用 ERE 扩展正则。`-E` 已进入 POSIX；`-r` 和长选项不是 POSIX],
  [`--sandbox`], [GNU sed 的非 POSIX 选项，拒绝 `e`、`r`、`w` 等可执行外部命令或访问额外文件的命令族，适合运行不可信脚本。],
  [`--posix`], [GNU sed 的非 POSIX 选项，关闭 GNU 扩展，帮助检查脚本是否接近 POSIX sed 语法。],
  [`--debug`], [GNU sed 的非 POSIX 选项，显示规范化后的脚本和逐步执行状态，用于调试复杂脚本。],
)

==== 脚本

一个脚本由 '地址 命令' 组成，例如 `sed '2d' file`，意思就是删除第二行。

每轮通常读入一条记录到“模式空间”，按顺序执行脚本，最后自动输出模式空间。保持空间是可在多轮之间保存文本的第二块缓冲区。默认使用 BRE 正则。

===== 匹配地址

#option-table(
  [`N`], [任意行号。],
  [`$`], [只对当前输入流的最后一行记录执行命令。],
  [`/REGEX/`], [仅对匹配正则的记录执行命令。],
  [`\cREGEXc`], [用任意字符 `c` 作正则定界符，适合模式本身包含大量 `/` 的情况。],
  [`ADDR1,ADDR2`], [地址范围：从首次命中 `ADDR1` 开始，到首次命中 `ADDR2` 结束，两端都包含。],
  [`ADDR!`], [反选地址，即对未命中该地址或范围的记录执行命令。],

  [`FIRST~STEP`], [GNU sed 的非 POSIX 地址形式；从 `FIRST` 开始，每隔 `STEP` 条记录选中一次，例如 `1~2` 选择奇数行。],
  [`0,ADDR2`], [GNU sed 的非 POSIX 地址形式；仅当 `ADDR2` 是正则地址时可用，从输入开始匹配到首次命中 `ADDR2` 的记录，常用于处理文件起始部分。],
  [`ADDR1,+N`], [非 POSIX 地址形式；GNU sed 和 FreeBSD sed 都支持。从 `ADDR1` 命中处开始，连续选择该行及其后 `N` 条记录。],
  [`ADDR1,~N`], [GNU sed 的非 POSIX 地址形式；从 `ADDR1` 开始，到下一个行号为 `N` 倍数的记录结束。],
)

===== 脚本命令

#option-table(
  [`p`, `P`], [打印，通常配合 `-n` 使用。`P` 只输出到多行空间的第一行。],
  [`d`, `D`], [删除；`D` 只删除到多行空间的第一行。],
  [`s/REGEX/REPL/FLAGS`], [替换。可将 `/` 换成其他单字符定界符，例如 `s#old/path#new/path#g`。],
  [`a\ TEXT`, `i\ TEXT`, `c\ TEXT`], [在当前行追加、插入和替换为文本。`a\`、`i\`、`c\` 是 POSIX 形式；GNU sed 的较短 `a TEXT`、`i TEXT`、`c TEXT` 写法是非 POSIX 语法。],
  [`r FILE`, `R FILE`], [在当前行后排队插入文件内容；`r` 是 POSIX 命令，GNU 的 `R` 是非 POSIX 命令，每次执行读取指定文件的下一条记录。],
  [`w FILE`, `W FILE`], [将模式空间写入文件；`w` 是 POSIX 命令，GNU 的 `W` 是非 POSIX 命令，只写多行空间第一行。],
  [`q[CODE]`, `Q[CODE]`], [`q` 是 POSIX 命令，会按自动输出规则输出当前模式空间；退出码 `CODE` 和静默退出命令 `Q` 都是 GNU sed 的非 POSIX 扩展。],
  [`n`, `N`], [`n` 按自动输出规则处理当前模式空间后读取下一条记录；`N` 将下一条记录附加到模式空间，中间保留记录分隔符。],
  [`h`, `H`, `g`, `G`, `x`], [保持空间操作：覆盖保存、追加保存、取回覆盖、取回追加、交换两个空间。它们用于跨行或多行算法。],
  [`y/SRC/DST/`], [逐字符转换，类似 `tr`；源字符和目标字符数量必须一致。],

  [`=`], [输出当前输入记录号。],
  [`F`, `v [VERSION]`, `z`], [GNU sed 的非 POSIX 命令：输出当前文件名、要求 GNU sed 版本、清空模式空间。],
  [`l [N]`], [`l` 是 POSIX 命令，以无歧义形式输出模式空间；可选宽度 `N` 是 GNU sed 的非 POSIX 扩展。],

  [`b [LABEL]`], [无条件跳转到标签；省略标签时直接开始下一轮。],
  [`t [LABEL]`, `T [LABEL]`], [`t` 是 POSIX 命令，在自上次读入或条件跳转后发生过成功替换时跳转；`T` 是 GNU sed 的非 POSIX 命令，在没有成功替换时跳转。],
  [`: LABEL`], [定义供 `b`、`t`、`T` 使用的跳转标签，本身不修改文本。],

  [`{ COMMANDS }`], [把多个命令组成一组，常用于让同一地址控制多步操作。],
  [`# COMMENT`], [注释到当前脚本行结束。脚本首字符为 `#n` 时可能隐式开启 `-n`，不应依赖该行为。],
  [`e [COMMAND]`], [GNU sed 的非 POSIX 命令。无参数时执行模式空间中的 shell 命令并用输出替换模式空间；有参数时执行给定命令。不要把不可信文本送入该命令。],
)

对于 `a`、`c`、`i`、`r`、`R`、`w`、`W`、`e` 及带 `w` 或 `e` 标志的替换命令，后续文本会延续到脚本行末，因此不应再用分号拼接下一个命令；改用换行或另一个 `-e`。

===== `s` 替换命令的文本与标志

#option-table(
  [`g`], [替换所有匹配项，而非仅第一个。],
  [`NUMBER`], [仅替换第 `NUMBER` 次匹配。POSIX 未规定它与 `g` 联用的行为；GNU sed 定义为从该次匹配起替换后续所有匹配。],
  [`p`], [替换成功后额外输出模式空间。常见写法为 `sed -n 's/foo/bar/p'`。],
  [`i`, `I`], [`i` 是当前 POSIX 标准的大小写无关替换标志；`I` 是非 POSIX 别名。],
  [`m`, `M`], [GNU 扩展；多行匹配模式，影响模式空间含内嵌换行时 `^` 和 `$` 的含义。],
  [`w FILE`], [替换成功后将替换结果写入文件。],
  [`e`], [GNU 扩展；替换成功后把结果作为 shell 命令执行并以其输出替换模式空间。],

  [`&`], [在替换文本中代表整个正则匹配结果。],
  [`\\`, `\/`], [在替换文本中表示字面量反斜杠或当前定界符。],
  [`\L`, `\U`, `\E`, `\l`, `\u`], [GNU 扩展：后续替换文本转小写、转大写、停止转换、下一个字符转小写、下一个字符转大写。],
)

=== diff

用途：逐行比较两个文件，或比较两个目录中对应的文件。它只输出差异，不会修改输入文件。

```bash
diff [OPTION]... FROM-FILE TO-FILE
diff [OPTION]... FROM-DIR TO-DIR
```

==== 输出格式

#option-table(
  [`--normal`], [普通 diff 格式，默认。使用 `a`、`c`、`d` 描述添加、修改、删除，不含上下文。],
  [`-q`, `--brief`], [只报告文件是否不同，不显示具体差异。],
  [`-s`, `--report-identical-files`], [当文件相同时也输出报告；与普通 diff 输出格式可组合。],

  [`-u`], [unified diff，默认显示三行上下文，也是 Git 补丁最常用的格式。],
  [`-U NUM`, `--unified[=NUM]`], [unified diff，显示 `NUM` 行上下文。],

  [`-y`, `--side-by-side`], [并排双栏显示差异。中间标记 `|` 表示两侧不同，`<`、`>` 表示仅一侧存在。],
  [`-W NUM`, `--width=NUM`], [设置并排模式的总显示宽度，默认通常为 130 列。],
  [`--left-column`], [并排模式中，共同行仅显示左列。],
  [`--suppress-common-lines`], [并排模式中不显示相同行。],

  [`-c`], [context diff，默认显示三行上下文。],
  [`-C NUM`, `--context[=NUM]`], [context diff，显示 `NUM` 行上下文。传统补丁格式，适合人工阅读。],

  [`-e`, `--ed`], [生成可由 `ed` 应用的编辑脚本。],
  [`-f`, `--forward-ed`], [生成正向 `ed` 脚本，较少使用。],
  [`-n`, `--rcs`], [生成 RCS 格式的编辑脚本。],
  [`-D NAME`, `--ifdef=NAME`], [将差异输出为 C 预处理条件块，例如包含 `#ifdef NAME` 的合并文本。],

  [`-p`, `--show-c-function`], [在 context 或 unified 输出中显示附近的 C 风格函数头；未指定格式时会选择 context 格式。],
  [`-F REGEX`, `--show-function-line=REGEX`], [在 context 或 unified 输出中显示最近一条匹配正则的章节或函数标题。],
  [`--label=LABEL`], [替换 context 或 unified 头部显示的文件名和时间；可使用两次，分别表示两侧。],
)

==== 忽略内容差异

#option-table(
  [`-i`, `--ignore-case`], [比较时忽略大小写。],
  [`-E`, `--ignore-tab-expansion`], [忽略 tab 展开为空格后的差别；注意这与 `sed -E` 的含义完全不同。],
  [`-Z`, `--ignore-trailing-space`], [忽略每行末尾的空白。],
  [`-b`, `--ignore-space-change`], [忽略空白数量差异，并将行内连续空白视为等价。],
  [`-w`, `--ignore-all-space`], [忽略所有非换行空白差异；可能掩盖有意义的格式变化。],
  [`-B`, `--ignore-blank-lines`], [忽略只由空行构成的差异块。],
  [`-I REGEX`, `--ignore-matching-lines=REGEX`], [若一个差异块中所有变更行都匹配正则，则忽略该块；可多次指定多个正则。],
)

==== 输入

#option-table(
  [`-a`, `--text`], [即使文件被检测为二进制，也强制按文本逐行比较。],
  [`--binary`], [在 Windows 等区分文本和二进制模式的平台按二进制方式读写；Unix 上通常没有可见效果。],
  [`--strip-trailing-cr`], [比较时将行尾的 CRLF 中 `\r` 视为不存在，适合比较混合 Windows/Unix 换行的文本。],
  [`-r`, `--recursive`], [递归比较两侧的子目录。],
  [`--no-dereference`], [比较符号链接本身而不是跟随链接目标。],
  [`-N`, `--new-file`], [目录比较时将任一侧缺失的文件视为空文件。],
  [`--unidirectional-new-file`], [仅将第一侧缺失的文件视为空文件。],
  [`-x GLOB`, `--exclude=GLOB`], [目录比较时跳过匹配通配符的条目。],
  [`-X FILE`, `--exclude-from=FILE`], [从文件逐行读取目录比较时的排除通配符。],
  [`-S FILE`, `--starting-file=FILE`], [目录比较按名称从 `FILE` 开始，适合从中断位置继续。],
  [`--ignore-file-name-case`], [目录比较时以大小写不敏感方式配对文件名。],
  [`--no-ignore-file-name-case`], [恢复默认的文件名大小写敏感配对。],
  [`--from-file=FILE`], [将每个其余操作数与指定 `FILE` 进行比较。],
  [`--to-file=FILE`], [将指定 `FILE` 与每个其余操作数进行比较。],
)

==== 输出格式

#option-table(
  [`-t`, `--expand-tabs`], [输出时将制表符展开为空格，便于在固定宽度终端中对齐。],
  [`-T`, `--initial-tab`], [为输出行添加初始制表符，使后续内容更容易对齐。],
  [`--tabsize=NUM`], [设置 tab stop 宽度。],
  [`--suppress-blank-empty`], [空输出行前不输出额外空格或制表符。],
  [`-l`, `--paginate`], [通过 `pr` 分页输出，主要用于打印。],
  [`--color[=WHEN]`], [以 ANSI 颜色标记差异。常用值是 `auto`、`always`、`never`。],
  [`--palette=PALETTE`], [自定义 GNU diff 的 ANSI 颜色调色板，通常仅在终端显示需求特殊时使用。],
  [`-d`, `--minimal`], [用更高的时间和内存成本尝试生成更小的差异集合。],
  [`--speed-large-files`], [对大型文件和分散的小差异使用更快的启发式算法，可能得到不如默认策略直观的分块。],
  [`--horizon-lines=NUM`], [保留更多公共前后缀行，可让差异分块更易读，但可能降低性能。],
  [`--old-group-format=FMT`], [自定义只存在于旧文件的差异块格式。],
  [`--new-group-format=FMT`], [自定义只存在于新文件的差异块格式。],
  [`--changed-group-format=FMT`], [自定义两侧都存在但内容不同的差异块格式。],
  [`--unchanged-group-format=FMT`], [自定义相同块的格式。],
  [`--old-line-format=FMT`], [自定义旧文件行格式。],
  [`--new-line-format=FMT`], [自定义新文件行格式。],
  [`--unchanged-line-format=FMT`], [自定义相同行格式。],
  [`--line-format=FMT`], [一次为旧、新、相同行设置同一行格式。],
  [`--GTYPE-group-format=FMT`], [上述 group-format 选项的通用形式；`GTYPE` 是 `old`、`new`、`changed`、`unchanged`。],
  [`--LTYPE-line-format=FMT`], [上述 line-format 选项的通用形式；`LTYPE` 是 `old`、`new`、`unchanged`。],
)

高级格式中，`%<` 表示旧文件行，`%>` 表示新文件行，`%=` 表示共同行；`%L` 表示含换行的当前行，`%l` 表示不含末尾换行的当前行。一般场景优先使用 `-u`，只有生成专用报告或供其他程序消费时才需要自定义格式。

==== Unified diff 读法

```diff
--- old.txt
+++ new.txt
@@ -2,3 +2,4 @@
 unchanged
-old line
+new line
+added line
 unchanged
```

`---` 是旧文件，`+++` 是新文件；`@@ -2,3 +2,4 @@` 表示旧文件从第 2 行起的 3 行对应新文件从第 2 行起的 4 行。空格开头是上下文行，`-` 开头表示旧文件独有，`+` 开头表示新文件独有。

退出状态：`0` 表示相同，`1` 表示不同，`>1` 表示读取、权限或命令错误。差异检查脚本必须把 `1` 当作预期的“有差异”结果，而不是无条件当作失败。

=== patch

用途：读取 `diff` 生成的补丁，将其中的改动应用到当前文件树。`patch` 主要修改文件；使用前应先以 `--dry-run` 预演。

```bash
patch [OPTION]... [ORIGFILE [PATCHFILE]]
```

未指定 `PATCHFILE` 时从标准输入读取补丁。通常流程是：

```bash
# 先预演，确认路径和修改目标
patch --dry-run -p1 < change.patch

# 确认后正式应用
patch -p1 < change.patch

# 用同一补丁反向撤销改动
patch -R -p1 < change.patch
```

对于 Git 风格补丁，文件名通常是 `a/src/main.c` 和 `b/src/main.c`；`-p1` 会去掉第一层 `a` 或 `b`，让 patch 在当前目录寻找 `src/main.c`。

==== 输入与匹配

#option-table(
  [`-p NUM`, `--strip=NUM`], [从补丁中文件路径移除前 `NUM` 层目录。`-p0` 保留原路径，Git 风格补丁通常使用 `-p1`。],
  [`-F LINES`, `--fuzz=LINES`], [设置不精确匹配的 fuzz 因子。数值越大，patch 匹配上下文时可忽略越多上下文行，也越可能应用到错误位置。],
  [`-l`, `--ignore-whitespace`], [匹配补丁与目标文件时忽略空白差异。适合格式变化，但可能降低匹配可靠性。],
  [`-c`, `--context`], [强制将输入解释为 context diff。],
  [`-e`, `--ed`], [强制将输入解释为 `ed` 编辑脚本。],
  [`-n`, `--normal`], [强制将输入解释为普通 diff 格式。],
  [`-u`, `--unified`], [强制将输入解释为 unified diff 格式，也是最常见的补丁格式。],
  [`-N`, `--forward`], [忽略看起来已应用或方向相反的补丁，避免重复应用同一改动。],
  [`-R`, `--reverse`], [假定补丁中旧文件和新文件顺序相反，用于撤销此前应用的补丁。],
  [`-i PATCHFILE`, `--input=PATCHFILE`], [从指定文件读取补丁，而不是从标准输入读取；例如 `patch -p1 -i change.patch`。],
)

==== 输出、冲突与时间

#option-table(
  [`-o FILE`, `--output=FILE`], [将打补丁后的内容写入 `FILE`，而不是直接替换目标文件。],
  [`-r FILE`, `--reject-file=FILE`], [将无法应用的补丁块写入 `FILE`；默认通常生成与目标文件关联的 `.rej` 文件。],
  [`-D NAME`, `--ifdef=NAME`], [将冲突或差异输出为 C 预处理条件块，例如使用 `#ifdef NAME` 选择旧、新代码。],
  [`--merge`], [无法直接应用时，以冲突标记合并内容，而不是只生成 reject 文件。应用后必须人工解决冲突。],
  [`-E`, `--remove-empty-files`], [打补丁后若输出文件为空，则删除该文件。],
  [`-Z`, `--set-utc`], [按补丁中的 UTC/GMT 时间戳设置已修改文件的时间。],
  [`-T`, `--set-time`], [按补丁中的本地时间时间戳设置已修改文件的时间。],
  [`--quoting-style=WORD`], [设置诊断信息中如何引用文件名。可选 `literal`、`shell`、`shell-always`、`c`、`escape`；默认读取 `QUOTING_STYLE`，未设置时通常为 `shell`。],
)

==== 备份与版本控制

#option-table(
  [`-b`, `--backup`], [应用补丁前备份每个将被修改的原文件。],
  [`--backup-if-mismatch`], [仅在补丁块不能精确匹配时备份原文件。],
  [`--no-backup-if-mismatch`], [不因不精确匹配自动备份，除非其他选项已经要求备份。],
  [`-V STYLE`, `--version-control=STYLE`], [设置备份命名方式：`simple` 为简单后缀，`numbered` 为编号备份，`existing` 根据已有备份决定。],
  [`-B PREFIX`, `--prefix=PREFIX`], [在备份文件完整名称前加前缀。],
  [`-Y PREFIX`, `--basename-prefix=PREFIX`], [仅在备份文件的基名部分前加前缀。],
  [`-z SUFFIX`, `--suffix=SUFFIX`], [在备份文件名后加后缀。],
  [`-g NUM`, `--get=NUM`], [与旧式 RCS 等版本控制系统集成。正数时尝试取回文件，负数时询问；现代 Git 工作流通常不需要。],
)

==== 杂项与安全运行

#option-table(
  [`-t`, `--batch`], [批处理模式：不询问用户，跳过不满足 `Prereq` 前置版本条件的补丁，并假定疑似反向的补丁应反向应用。],
  [`-f`, `--force`], [强制模式：类似 `-t`，但忽略错误的 `Prereq` 条件，并假定补丁方向未反转。],
  [`-s`, `--quiet`, `--silent`], [安静模式，除错误外尽量不输出信息。],
  [`--verbose`], [输出更多处理过程信息，排查补丁未应用时很有用。],
  [`--dry-run`], [不实际改动任何文件，只报告将会如何应用。正式运行前应优先执行一次。],
  [`--posix`], [按 POSIX 指定的兼容行为运行，禁用部分 GNU 扩展或启发式处理。],
  [`-d DIR`, `--directory=DIR`], [先切换到 `DIR`，再寻找补丁中的目标文件；例如 `patch -d project -p1 < change.patch`。],
  [`--reject-format=FORMAT`], [设置 reject 文件格式为 `context` 或 `unified`。],
  [`--binary`], [以二进制模式读写数据，主要影响 Windows 等区分文本和二进制模式的平台。],
  [`--read-only=BEHAVIOR`], [遇到只读输入文件时的处理方式：`ignore` 忽略只读属性，`warn` 警告并继续（默认），`fail` 直接失败。],
  [`-v`, `--version`], [显示版本信息并退出。],
  [`--help`], [显示帮助并退出。],
)

应用失败时不要立刻重复运行 `patch`。先检查终端输出和 `.rej` 文件，确认失败原因是路径层级、补丁已应用、上下文变化，还是目标文件版本不一致。对不确定的补丁，优先执行 `patch --dry-run -p1 < change.patch`。

== 存储和文件
=== 操作

#command-table(
  [`coreutils`], [`cp`], [复制文件和目录。],
  [`coreutils`], [`mv`], [移动或重命名文件和目录。],
  [`coreutils`], [`rm`], [删除文件；配合递归选项可删除目录树。],
  [`coreutils`], [`rmdir`], [删除空目录。],
  [`coreutils`], [`mkdir`], [创建目录。],
  [`coreutils`], [`ln`], [创建硬链接或符号链接。],
  [`coreutils`], [`link`], [创建单个硬链接。],
  [`coreutils`], [`unlink`], [删除一个目录项，通常用于删除单个文件。],
  [`coreutils`], [`install`], [复制文件到目标位置，并可设置权限、属主和目录。],
  [`coreutils`], [`touch`], [更新文件时间戳；文件不存在时可创建空文件。],
  [`coreutils`], [`truncate`], [把文件截断或扩展到指定长度。],
  [`coreutils`], [`mkfifo`], [创建命名管道。],
  [`coreutils`], [`mknod`], [创建块设备、字符设备或 FIFO 特殊文件。],
  [`coreutils`], [`mktemp`], [安全地创建临时文件或临时目录。],
  [`coreutils`], [`dd`], [按块复制和转换底层数据。],
  [`coreutils`], [`shred`], [反复覆盖文件内容以降低恢复可能性，效果受文件系统和存储介质限制。],
  [`coreutils`], [`chgrp`], [修改文件或目录的所属组。],
  [`coreutils`], [`chmod`], [修改文件或目录的访问权限。],
  [`coreutils`], [`chown`], [修改文件或目录的属主和所属组。],
  [`coreutils`], [`chroot`], [以指定目录作为进程根目录执行命令。],
)

=== 状态

#command-table(
  [`coreutils`], [`df`], [显示已挂载文件系统的空间使用情况。],
  [`coreutils`], [`du`], [估算文件和目录树占用的磁盘空间。],
  [`coreutils`], [`ls`], [列出目录内容。],
  [`coreutils`], [`dir`], [以 GNU `dir` 的默认格式列出目录内容。],
  [`coreutils`], [`vdir`], [以长格式列出目录内容，相当于 GNU `ls -l` 的常用效果。],
  [`coreutils`], [`dircolors`], [生成设置 `LS_COLORS` 的 shell 代码，控制 GNU `ls` 的颜色。],
  [`coreutils`], [`basename`], [去掉路径中的目录部分和后缀部分，输出文件名],
  [`coreutils`], [`dirname`], [去掉路径的最后一个组件，输出目录部分。],
  [`coreutils`], [`pathchk`], [检查路径名是否可移植，以及是否超出文件系统限制。],
  [`coreutils`], [`readlink`], [输出符号链接的目标。],
  [`coreutils`], [`realpath`], [解析符号链接和 `.`、`..`，输出规范化路径。],
  [`coreutils`], [`stat`], [显示文件或文件系统的详细状态信息。],
  [`coreutils`], [`sync`], [将文件系统缓存数据同步写入存储设备。],
)

== 归档和压缩

#command-table(
  [`tar`], [`tar`], [创建、列出、追加或提取 tar 归档。],
)

== 文本
=== 编辑

#command-table(
  [`coreutils`], [`cat`], [连接文件内容并写到标准输出。],
  [`coreutils`], [`csplit`], [按行号或上下文正则表达式切分文件。],
  [`coreutils`], [`cut`], [按字节、字符或字段提取每一行的一部分。],
  [`coreutils`], [`expand`], [把制表符转换为空格。],
  [`coreutils`], [`unexpand`], [把连续空格转换为制表符。],
  [`coreutils`], [`fmt`], [按指定宽度重新排版普通文本段落。],
  [`coreutils`], [`fold`], [把过长的输入行折叠到指定宽度。],
  [`coreutils`], [`head`], [输出文件开头的若干行或字节。],
  [`coreutils`], [`tail`], [输出文件末尾的若干行或字节，并可持续跟踪追加内容。],
  [`coreutils`], [`join`], [按共同字段连接两个已排序文本文件的记录。],
  [`coreutils`], [`nl`], [为输入行编号。],
  [`coreutils`], [`od`], [以八进制、十六进制或其他格式转储文件内容。],
  [`coreutils`], [`paste`], [把多个文件的对应行并排合并。],
  [`coreutils`], [`pr`], [将文本分页和排版，便于打印。],
  [`coreutils`], [`ptx`], [生成置换索引，用于关键词索引文本。],
  [`coreutils`], [`sort`], [按字段或规则排序文本行。],
  [`coreutils`], [`split`], [按行数、字节数或块数切分文件。],
  [`coreutils`], [`tac`], [反向连接文件，按行从后向前输出。],
  [`coreutils`], [`tee`], [把标准输入同时写到标准输出和文件。],
  [`coreutils`], [`tr`], [转换、删除或压缩字符。],
  [`coreutils`], [`tsort`], [对由依赖关系构成的节点做拓扑排序。],
  [`coreutils`], [`uniq`], [过滤或统计相邻的重复行。],
  [`coreutils`], [`wc`], [统计行数、单词数、字符数或字节数。],
  [`sed`], [`sed`], [按编辑脚本逐行变换输入流。],
  [`gawk`], [`awk`], [由 Gawk 提供的 POSIX `awk` 兼容入口，用模式-动作规则处理文本记录。],
)

=== 查找

#command-table(
  [`coreutils`], [`shuf`], [随机打乱输入行或随机抽取项目。],
  [`findutils`], [`find`], [递归遍历目录树，按条件筛选文件并执行操作。],
  [`grep`], [`grep`], [搜索匹配基本正则表达式的文本行。],
)

=== 比较与合并

#command-table(
  [`coreutils`], [`comm`], [逐行比较两个已排序文件，并显示仅在左、仅在右或共有的行。],
  [`diffutils`], [`cmp`], [按字节比较两个文件，并报告第一个差异的位置。],
  [`diffutils`], [`diff`], [逐行比较两个文件或目录，生成差异报告或补丁输入。],
  [`diffutils`], [`patch`], [读取 diff 补丁并将改动应用到目标文件树。],
  [`diffutils`], [`diff3`], [比较三个文件，辅助三方合并和冲突处理。],
  [`diffutils`], [`sdiff`], [并排显示两个文件的差异，并可辅助交互式合并。],
  [`patch`], [`patch`], [按照 diff 的补丁修改文件]
)


== 工具
=== 命令行环境

#command-table(
  [`coreutils`], [`date`], [显示或设置系统日期和时间。],
  [`coreutils`], [`env`], [显示或临时修改环境变量后执行命令。],
  [`coreutils`], [`printenv`], [显示全部或指定环境变量。],
  [`coreutils`], [`pwd`], [输出当前工作目录。],
  [`coreutils`], [`groups`], [显示用户所属的组。],
  [`coreutils`], [`users`], [显示当前登录用户的简要列表。],
  [`coreutils`], [`hostid`], [显示主机标识号。],
  [`coreutils`], [`id`], [显示用户和组的 UID、GID 及名称。],
  [`coreutils`], [`logname`], [显示当前登录会话的登录名。],
  [`coreutils`], [`who`], [显示当前登录会话的详细信息。],
  [`coreutils`], [`whoami`], [显示当前有效用户名。],
  [`coreutils`], [`pinky`], [显示精简版 `finger` 用户信息。],
  [`coreutils`], [`uname`], [显示内核、主机、架构等系统信息。],
  [`coreutils`], [`tty`], [显示标准输入连接的终端设备名。],
  [`coreutils`], [`stty`], [查看或设置终端行规程参数。],
  [`coreutils`], [`nproc`], [显示当前进程可用的处理器数量。],
)

=== 命令行工具

#command-table(
  [`findutils`], [`xargs`], [从标准输入读取项目，构造成命令行参数并执行命令。],
  [`coreutils`], [`yes`], [持续输出指定字符串，默认输出 `y`。],
  [`coreutils`], [`sleep`], [暂停指定时长。],
  [`coreutils`], [`nice`], [以调整后的调度优先级运行命令。],
  [`coreutils`], [`nohup`], [使命令忽略挂断信号后运行。],
  [`coreutils`], [`stdbuf`], [调整命令标准输入、输出或错误输出的缓冲方式。],
  [`coreutils`], [`timeout`], [限制命令的最长运行时间，超时后发送信号。],
)

=== 数字处理

#command-table(
  [`coreutils`], [`expr`], [计算字符串、整数和正则表达式表达式。],
  [`coreutils`], [`factor`], [输出整数的质因数分解。],
  [`coreutils`], [`seq`], [生成数字序列。],
  [`coreutils`], [`numfmt`], [在可读单位和纯数值之间转换或格式化数字。],
)

=== 编码与校验

#command-table(
  [`coreutils`], [`b2sum`], [计算或校验 BLAKE2 摘要。],
  [`coreutils`], [`base32`], [以 Base32 编码或解码数据。],
  [`coreutils`], [`base64`], [以 Base64 编码或解码数据。],
  [`coreutils`], [`basenc`], [进行多种 Base-N 编码格式的转换。],
  [`coreutils`], [`cksum`], [计算文件的校验和和字节数。],
  [`coreutils`], [`md5sum`], [计算或校验 MD5 摘要。],
  [`coreutils`], [`sha1sum`], [计算或校验 SHA-1 摘要。],
  [`coreutils`], [`sha224sum`], [计算或校验 SHA-224 摘要。],
  [`coreutils`], [`sha256sum`], [计算或校验 SHA-256 摘要。],
  [`coreutils`], [`sha384sum`], [计算或校验 SHA-384 摘要。],
  [`coreutils`], [`sha512sum`], [计算或校验 SHA-512 摘要。],
  [`coreutils`], [`sum`], [计算传统的文件校验和。],
)
