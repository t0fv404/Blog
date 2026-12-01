#import "/typst/site.typ": template
#show: template.with(
  title: "Keymap",
  description: "自用软件的键位设置速记",
  date: datetime(year: 2026, month: 9, day: 1),
  // modified: datetime(year: 2025, month: 1, day: 1),
  category: "environment",
  lang: "zh",
)

= Keymap

给个人用的软件的键位速记。

== cmdline
lazygit lazydocker fastfetch btop cgdb vimpdb hex
duf eza fzf bat jq fd zoxide tealdeer

== helix

记录一些容易被忘记的有用键位，不是全键位。

=== 寄存器

除了录制功能，Helix 还允许你创建自己的命名寄存器来*存储文本*，例如：
- `"ay`: 将当前选区复制到寄存器 a。
- `"op`: 将寄存器 o 中的文本粘贴到选区之后。

如果在调用更改或删除命令之前选择了某个寄存器，*选区将被存入*该寄存器，同时*执行相应操作*：
- `"hc`: 将选区存入寄存器 h，然后更改它（删除并进入插入模式）。
- `"md`: 将选区存入寄存器 m 并删除它。

默认寄存器：
#table(
  columns: 2,
  [*寄存器字符*], [*内容*],
  [`/`], [上次搜索],
  [`:`], [上次执行的命令],
  [`"`], [上次复制的文本],
  [`@`], [上次录制的宏],
)

特殊寄存器：
#table(
  columns: 3,
  [*寄存器字符*], [*读取时*], [*写入时*],
  [`_`], [不返回任何值], [所有值都被丢弃],
  [`#`], [选区索引（第一个选区为 1，第二个为 2，以此类推）], [此寄存器不可写],
  [`.`], [当前选区的内容], [此寄存器不可写],
  [`%`], [当前文件的名称], [此寄存器不可写],
  [`+`], [从系统剪贴板读取], [合并并复制到系统剪贴板],
  [`*`], [从主剪贴板读取], [合并并复制到主剪贴板],
)

=== 选择器

大多数选择器使用 fzf 语法进行模糊匹配。两个例外是：全局搜索选择器使用正则表达式；工作区符号选择器将搜索词直接传给语言服务器。

如果选择器显示多列，你可以通过在列名前加上 % 前缀来对特定列应用过滤条件。列名可以缩写为任意前缀，因此 %p、%pa 或 %pat 与 %path 含义相同。例如，在全局搜索选择器中查询 helix %p .toml !lang，表示搜索路径以 .toml 结尾但不包含 lang 的文件中的 "helix" 一词。

如果在未输入过滤条件的情况下直接按回车，全局搜索选择器将使用搜索寄存器的内容。例如，按下 \*-空格-/-回车，就会对当前选中的文本发起全局搜索。

Alt-Enter: 在后台打开所选项，不关闭选择器
Ctrl-s: 水平打开
Ctrl-v: 垂直打开
Ctrl-t: 切换预览

=== 选择
==== 环绕

环绕如果要选择外面的括号，需要加上数字作为层次。

选择对象看提示

==== 跳转匹配

[] 等于直接跳转到相应情况，而不查看picker，具体对象看提示。

==== 语法树选择

一个函数可能会被解析成这样：
```
(call
  function: (identifier) ; func
  arguments:
    (arguments           ; (arg1, arg2, arg3)
      (identifier)       ; arg1
      (identifier)       ; arg2
      (identifier)))     ; arg3

            ┌────┐
            │call│
      ┌─────┴────┴─────┐
      │                │
┌─────▼────┐      ┌────▼────┐
│identifier│      │arguments│
│  "func"  │ ┌────┴───┬─────┴───┐
└──────────┘ │        │         │
             │        │         │
   ┌─────────▼┐  ┌────▼─────┐  ┌▼─────────┐
   │identifier│  │identifier│  │identifier│
   │  "arg1"  │  │  "arg2"  │  │  "arg3"  │
   └──────────┘  └──────────┘  └──────────┘

```

alt-n/p, alt-←/→：选择上一个或者下一个兄弟节点
alt-o/i, alt-↑/↓：扩展到父节点或者子节点
alt-a: 选中所有兄弟节点
alt+I, alt+shift+↓：选中所有子节点
alt-e/b: 移动到父节点的末尾或者开头

==== 搜索

\*: 将当前选区作为搜索模式，自动在单词边界处包裹 \b
Alt-\*: 将当前选区作为搜索模式

=== 选区

s 选中选区内所有匹配正则的文本
S 按正则匹配将选区拆分为子选区
Alt-s	按换行符拆分选区
Alt-minus	合并选区
Alt-\_	合并相邻的选区
&: 将选区按列对齐
\_ 修剪选区中的空白字符
; 将选区折叠为单个光标
Alt-; 交换选区光标与锚点
Alt-: 确保选区为正向
, 只保留主选区
Alt-, 移除主选区
C	将选区复制到下一行（在下方添加光标）
Alt-C	将选区复制到上一行（在上方添加光标）
(	向后轮换主选区
)	向前轮换主选区
Alt-(	向后轮换选区内容
Alt-)	向前轮换选区内容
%	选中整个文件
J	合并选区内的行
Alt-J	合并选区内的行并选中插入的空格
K	保留匹配正则的选区
Alt-K	移除匹配正则的选区
Ctrl-c	注释/取消注释选区

=== 跳转列表

Ctrl-s 手动保存一个跳转。用 Ctrl-o 在跳转列表中向后跳转；用 Ctrl-i 向前跳转。按空格键-j 打开跳转列表选择器，查看并从中选择。

以下是一份不完全列表，列举了哪些操作会向跳转列表添加跳转：
- 切换缓冲区
  - 使用缓冲区选择器，前往上一个/下一个缓冲区
  - 前往最近访问/修改过的文件
  - 新建文件（:new FILE）
  - 打开文件（:open FILE）
  - 包括 :log-open、:config-open、:config-open-workspace、:tutor
  - 通过选择器、全局搜索或文件浏览器导航
  - goto_file（gf）
- 大型文件内移动
  - select_regex（s）
  - split_regex（S）
  - 搜索（/）
  - keep_selections 和 remove_selections（K 和 <A-K>）
  - goto_file_start（gg）
  - goto_file_end
  - goto_last_line（ge）
  - :goto 123 / :123 / 123G
  - goto_definition（gd）
  - goto_declaration（gD）
  - goto_type_definition（gy）
  - goto_reference（gr）
- 其他
  - Ctrl-s 手动创建跳转
  - 尝试关闭一个已修改的缓冲区时，会切换到该缓冲区并创建一个跳转
  - 调试器在跳转栈帧时也会创建跳转

=== 编辑
==== 格式化

\=: 格式化选区

==== shell

|: 将每个选区通过 shell 命令管道处理，用输出替换选区
Alt-|: 将每个选区通过管道传入 shell 命令，忽略输出
!: 运行 shell 命令，将输出插入到每个选区之前
Alt-!: 运行 shell 命令，将输出追加到每个选区之后
\$: 将每个选区通过管道传入 shell 命令，保留命令返回码为 0 的选区

==== lsp
Alt-p/n: 上下一个签名
Shift-Tab/Tab, Ctrl-p/n, Up: 上下一个条目
Enter: 关闭菜单并接受补全
Ctrl-c: 关闭菜单并拒绝补全
Ctrl-u/d: 弹出窗口向上下滚动

==== 撤销

u/U: 撤销修改和取消撤销
alt-u/U: 在历史记录中向更早或者更晚移动

==== 重复
Alt+.: 重复 fFtT 的动作
.: 重复编辑动作

==== 提示符

alt+b/f 后退前进一个单词
ctrl+b/f 后退前进一个字符
ctrl+e/a 到末尾开头
ctlr+w/d 删除上下一个单词
ctrl+u/k 删除到行首尾
ctrl+h/d 删除上下一个单词
ctrl+n/p 上下一个历史命令
ctrl+r\<寄存器\> 插入寄存器中的文本
