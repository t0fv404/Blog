#import "/typst/site.typ": template
#import "@preview/theorion:0.6.0": *
#show: template.with(
  title: "Bash",
  description: "交互式 Bash 的内容，并非适合写脚本的语法",
  date: datetime(year: 2026, month: 8, day: 31),
  // modified: datetime(year: 2025, month: 1, day: 1),
  category: "environment/GNU",
  lang: "zh",
)

= Bash

本文是配合 AI 翻译 bash man 文档和总结所写，不一定准确，请自行辨别。

文章因为写的时间比较早，所以显得很凌乱和缺乏内容。当时认知不是很高，实际上这篇文章就是为了学习而写的，所以更像草稿。

== 登录方式

#table(
  columns: (auto, auto, auto, auto, auto),
  align: (center + horizon, center + horizon, center + horizon, center + horizon, center + horizon),
  table.header([模式], [是否交互], [是否登录], [加载文件], [典型用途]),

  [`bash -i`], [是], [否], [`/etc/bash.bashrc`, `~/.bashrc`], [交互调试，终端启动],
  [`bash -l`], [视 stdin 是否为终端而定], [是], [`/etc/profile` + 首个存在的 `~/.bash_profile` / `~/.bash_login` / `~/.profile`], [ssh，模拟登录情况],
  [`bash -r`], [视 stdin 是否为终端而定], [视是否带 `-l` 或 `-i` 而定], [与同模式下普通 bash 相同], [安全受限环境],
  [`bash -il`], [是], [是], [`/etc/profile` + profile 类文件，多数发行版还会再 source `~/.bashrc`], [登录式交互终端],
)

在 shell 内输入 `echo $-`，可获取 bash 的启动参数。

== 提示符

当 *bash* 在*交互模式*（interactive）下运行时，会显示提示符来告诉用户可以输入命令了。

而这些提示符是一个或多个变量控制的：

#table(
  columns: (auto, auto, auto, auto),
  align: (center + horizon, center + horizon, center + horizon, center + horizon),
  table.header([名称], [时机], [默认值], [说明]),

  [`PS0`], [命令执行后的第一个显示，适合做hook], [], [],
  [`PS1`], [等待用户输入时显示], [`\s-\v\$ `], [主提示符],
  [`PS2`], [需要更多输入行时显示], [`> `], [二级提示符（续行）],
  [`PS3`], [用于 `select` 命令的提示], [`#?`], [选择提示符],
  [`PS4`], [在 `set -x` 调试模式下每执行一条命令时显示], [`+ `], [跟踪提示符],
)

=== 反斜杠转义序列

这些是 Bash *专为提示符定制的特殊变量展开序列*（不是普通 Shell 转义）。

==== 时间日期类

#table(
  columns: (auto, auto),
  align: (center + horizon, center + horizon),
  table.header([转义], [含义]),

  [`\d`], [日期（短格式）`Tue May 26`],
  [`\t`], [当前时间 `HH:MM:SS`（24小时）],
  [`\T`], [当前时间 `HH:MM:SS`（12小时制）],
  [`\@`], [12小时 + am/pm],
  [`\A`], [24小时，不带秒],
  [`\D{format}`], [自定义时间格式，传给 `strftime(3)`，例如 `\D{%F %T}`],
)

==== 用户 / 系统信息类

#table(
  columns: (auto, auto),
  align: (center + horizon, center + horizon),
  table.header([转义], [含义]),

  [`\u`], [当前用户名],
  [`\h`], [主机名（`.`之前的部分）],
  [`\H`], [完整主机名],
  [`\s`], [Shell 名称（如 "bash"）],
  [`\v`], [bash 版本号（如 `5.2`）],
  [`\V`], [发行号（版本号+补丁，如 `5.2.15`）],
  [`\l`], [当前终端设备名（tty 名的一部分）],
)

==== 路径与状态类

#table(
  columns: (auto, auto),
  align: (center + horizon, center + horizon),
  table.header([转义], [含义]),

  [`\w`], [当前工作目录（~ 表示 HOME）],
  [`\W`], [当前目录的“基本部分”（basename）],
  [`\$`], [普通用户显示 `$`；root 显示 `#`],
  [`\!`], [历史编号],
  [`\#`], [当前会话命令编号（从 1 递增）],
  [`\j`], [当前 Shell 管理的作业数量],
)

==== 控制字符和符号类

#table(
  columns: (auto, auto),
  align: (center + horizon, center + horizon),
  table.header([转义], [含义]),

  [`\a`], [响铃（ASCII BEL 07）],
  [`\e`], [转义字符（ASCII ESC 033）],
  [`\n`], [新行],
  [`\r`], [回车],
  [`\\`], [字面意义的反斜杠],
  [`\nnn`], [八进制表示的字符],
  [`\[ ... \]`], [标记提示符中的“不可打印字符序列”（常用于颜色控制）],
)

=== 颜色

```bash
PS1='\[\e[32m\]\u@\h:\w\$\[\e[0m\] '
```

这里：

- `\[\e[32m\]` → 绿色开始；
- `\[\e[0m\]` → 颜色重置；
- 外层 `\[` `\]` 标识不可打印字符段，否则终端计算光标时会乱。

=== 提示符字符串的展开流程

设置好 `PS1` 后，bash 在显示之前会按以下顺序处理它：

+ 反斜杠转义（前面那一堆 `\x` 东西）
+ 参数扩展（Parameter Expansion）
+ 命令替换（Command Substitution）
+ 算术扩展（Arithmetic Expansion）
+ 去引号（Quote Removal）
+ 若开启 `shopt -s promptvars`，再对引用的变量进行展开。

`promptvars` 属于 *bash 的 shell 选项*，可通过内建命令 `shopt` 控制。

- 默认 *启用*：`shopt -s promptvars`
- 关闭：`shopt -u promptvars`

例子：

```bash
path="abc"
PS1='\u:$path\$ '
```

若 `promptvars` 开启，PS1 显示时会展开 `$path` → `abc`。若关闭，则原样显示 `$path`。

`PROMPT_COMMAND`: 一条命令或命令列表，在每次显示 prompt 前自动执行

== 别名

如果 shell 不是交互的，别名将不会展开，除非使用内建命令 *shopt* 设置了 *expand_aliases* 扩展。

别名中不能包含 = 。替换文本的第一个词也被检查是否是别名，但是如果它与被替换的别名相同，就不会再替换第二次。

不管什么情况下，别名都被 shell 函数超越。

```bash
alias [-p] [name=value ...] # 查看或设置别名
unalias [-a] name... # 删除别名
```

== 作业

当你在命令行中启动一个进程时，shell 会为它建立一个作业（job）。一个 job 代表一个或一组正在运行的命令。

举例：
```sh
sleep 30   # 前台作业，占用终端
sleep 30 & # 后台作业，不占用终端
```

shell 将每个管道分配给一个作业。它保存一个当前运行的作业表，可以用 `jobs` 命令来列出。当启动一个异步的作业时，它输出这样的一行：

#quote-block(`[1] 25647`)

表明这个作业的作业号是1，与作业相关连的管道中最后一个进程的进程ID是15647。管道中所有进程都是同一个作业的成员。

=== 作业引导符

% 是作业引用符:它告诉 bash "后面跟的是作业说明符,而不是 PID"。
- kill 1234 → 给进程 PID 1234 发信号
- kill %1 → 给作业 1(整个进程组)发信号

常见形式：
- %n: 作业号
- %%/%+: 当前作业
- %-: 上一个作业
- %str: 命令以 str 开头
- %?str: 命令行含 str

=== 作业控制命令

脚本默认没有作业控制，可以用`set -m`开启，`set +m`关闭。

#table(
  columns: (auto, auto),
  align: (center + horizon, center + horizon),
  table.header([命令], [作用]),

  [`&`], [把命令放到后台执行（后台作业）],
  [`jobs`], [查看当前后台作业列表],
  [`fg` \[job_id\]], [把后台作业调回前台运行（foreground）],
  [`bg` \[job_id\]], [把暂停的作业放到后台继续运行（background）],
  [`Ctrl+Z`], [暂停当前前台作业（停止信号 SIGTSTP）], 
  [`disown`], [从当前 shell 中移除作业，不再受控制],
)

=== 前台进程组、后台进程组

在实现层面上，Shell 把不同作业放在不同的 *进程组 (process group)* 中：

- *前台进程组* 接受终端输入（如你键盘输入）。
- *后台进程组* 不接受输入；尝试读取输入会被阻止（一般收到 `SIGTTIN`）。



== 历史

Bash 在启用 `set -o history` 时记录并维护命令历史列表，允许用户引用、编辑、重放以前执行的命令。

=== 控制变量与选项

#table(
  columns: (auto, auto, auto),
  align: (center + horizon, center + horizon, center + horizon),
  table.header([名称], [类型], [作用]),

  [`HISTSIZE`], [变量], [历史列表保留条目数],
  [`HISTFILE`], [变量], [历史文件路径，默认 `~/.bash_history`],
  [`HISTFILESIZE`], [变量], [文件中最大保存条目数],
  [`HISTCONTROL`], [变量], [控制保存行为，可取：\ `ignoredups`（忽略连续重复命令）\ `ignorespace`（忽略空格开头命令）\ `ignoreboth`（两者都启用）],
  [`HISTIGNORE`], [变量], [用通配模式定义不保存的命令],
  [`histappend`], [选项 (shopt)], [追加保存历史，不覆盖文件],
  [`cmdhist`], [选项 (shopt)], [将多行命令作为一个历史条目保存，必要时合并为一行],
  [`lithist`], [选项 (shopt)], [保留多行命令的原始换行符],
  [`HISTTIMEFORMAT`], [变量], [设置 `history` 输出时的时间戳格式],
  [`histverify`], [选项 (shopt)], [历史展开结果载入编辑缓冲区，而不是直接执行],
  [`histreedit`], [选项 (shopt)], [展开失败时把输入重新放入缓冲区以便编辑],
)

=== 历史命令

#table(
  columns: (auto, auto),
  align: (center + horizon, center + horizon),
  table.header([命令], [功能]),

  [`history`], [显示、控制、添加历史记录],
  [`history -c`], [清空历史列表],
  [`history -a/-n/-r/-w`], [追加、读入、合并、写入历史文件],
  [`history -p`], [仅显示展开结果而不执行],
  [`history -s`], [加入命令到历史列表但不执行],
  [`fc`], [列出、编辑、重新执行历史命令],
)

=== 历史扩展 (History Expansion)

可在交互式 shell 中启用，用于快速取用历史命令。
默认由 `!` 引出，可用 `set +H` / `set -H` 控制启停。

扩展在整行读完后、词拆分前进行，使用户能引用前面命令的全部或部分内容。

==== 事件指示器（Event Designators）

#table(
  columns: (auto, auto),
  align: (center + horizon, center + horizon),
  table.header([形式], [含义]),

  [`!!`], [上一条命令 (`!-1`)],
  [`!n`], [第 n 条命令],
  [`!-n`], [当前命令前第 n 条],
  [`!string`], [最近以 string 开头的命令],
  [`!?string[?]`], [最近包含 string 的命令],
  [`^old^new^`], [快速替换：上一条命令中替换第一个匹配 old 为 new],
  [`!#`], [当前输入到此为止的所有内容],
)

==== 词指示器（Word Designators）

用来选择事件中的某些部分，使用 `:` 分隔 event 与 word：

#table(
  columns: (auto, auto),
  align: (center + horizon, center + horizon),
  table.header([形式], [含义]),

  [`0`], [命令名（第一个词）],
  [`n`], [第 n 个参数],
  [`^`], [第一个参数（第 1 个词）],
  [`$`], [最后一个参数],
  [`x-y`], [从第 x 到第 y 个词],
  [`*`], [所有参数（相当于 `1-$`）],
  [`x*`], [从第 x 到最后一个词],
  [`x-`], [从第 x 到倒数第二个词],
  [`%`], [最近一次 `!?string?` 命中的词],
)

若未给出 event，默认引用上一条命令。

==== 修饰符（Modifiers）

附加在词指示器后，用 `:修饰符` 格式控制处理结果：

#table(
  columns: (auto, auto),
  align: (center + horizon, center + horizon),
  table.header([修饰符], [作用]),

  [`h`], [去掉路径尾部，仅保留目录部分],
  [`t`], [去掉路径前缀，仅保留文件名],
  [`r`], [去掉文件名后缀],
  [`e`], [仅保留文件名后缀],
  [`p`], [打印展开结果但不执行],
  [`q`], [引用展开结果，使其不再被重新解释],
  [`x`], [类似 q，但会按空白重新分词],
  [`s/old/new/`], [替换第一次出现的 old 为 new。分隔符可变],
  [`&`], [重复上一次替换],
  [`g`], [全局替换，结合 `s` 或 `&` 使用（如 `:gs/old/new/`）],
)

==== 扩展安全与验证

- 历史展开在命令读取后立即执行。
- 只有单引号 `'` 或反斜杠 `\` 可抑制 `!` 扩展。
- 使用 `histverify` 时，会先在 readline 缓冲区展示结果，需用户确认。
- 用 `history -p` 可预览展开而不执行。

=== 历史读写时机

+ shell 启动 → 载入 `$HISTFILE`。
+ 交互执行 → 每条命令在展开前被存入历史列表（经 HISTIGNORE / HISTCONTROL 过滤）。
+ shell 退出 → 将最近 `$HISTSIZE` 条写回 `$HISTFILE`。
+ 若启用 `histappend` → 追加模式保存，否则覆盖。
+ 若设置 `HISTFILESIZE` → 写入后截断文件。

== 补全

可以看 https://www.bilibili.com/video/BV1GfvXB4EAj/?vd_source=7503bad9471da09f6bdb22fda697a103 学习。

== 内建命令

只给出前面没有介绍的非语法式命令：
#table(
  columns: (auto, auto, auto),
  align: (center + horizon, center + horizon, left),
  table.header([分类], [命令], [要点]),

  [执行方式], [`:`], [空操作],
  [执行方式], [`.` / `source` *file*], [当前 shell 读文件执行],
  [执行方式], [`builtin`], [绕过同名函数执行内建命令],
  [执行方式], [`command` \[-pVv\]], [不查找函数；`-p` 用标准 PATH],
  [执行方式], [`eval`], [拼接后执行],
  [执行方式], [`exec` \[-cl\] \[-a name\]], [替换当前 shell；无 cmd 仅重定向],
  [执行方式], [`exit` \[n\]], [退出，触发 EXIT trap],
  [目录栈], [`cd` \[-L|-P\]], [`-` 回旧目录],
  [目录栈], [`pushd` / `popd` / `dirs`], [目录栈压入 / 弹出 / 显示],
  [I/O], [`printf` fmt], [`%b` 展开转义，`%q` 可重用输出],
  [I/O], [`read` \[-rpsatndu\]], [读行拆分为变量],
  [变量], [`shift` \[n\]], [左移位置参数],
  [变量], [`export` \[-fn\]], [导出变量/函数；`-n` 取消],
  [变量], [`readonly`], [标记只读],
  [变量], [`unset`], [删除变量/函数],
  [变量], [`local`], [函数内局部变量],
  [变量], [`declare` / `typeset`], [`-a` `-i` `-r` `-x` `-f` 声明属性],
  [变量], [`let`], [算术求值],
  [补全], [`compgen` / `complete`], [可编程补全],
  [作业/进程], [`wait` \[pid|job\]], [等待结束并返回状态],
  [作业/进程], [`suspend` \[-f\]], [挂起当前 shell],
  [测试], [`test` / `[`], [表达式求值 0/1],
  [信号], [`trap`], [EXIT / DEBUG / ERR / RETURN],
  [查找], [`type` \[-aftpP\]], [命令类型识别],
  [查找], [`hash` \[-lrtdp\]], [命令路径缓存],
  [资源], [`umask`], [文件创建掩码],
  [资源], [`ulimit`], [资源限制],
  [资源], [`times`], [CPU 时间统计],
)