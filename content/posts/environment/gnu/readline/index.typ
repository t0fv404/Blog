#import "/typst/site.typ": template
#show: template.with(
  title: "Readline",
  description: "GNU Readline 库的设置介绍",
  date: datetime(year: 2026, month: 8, day: 31),
  // modified: datetime(year: 2025, month: 1, day: 1),
  category: "environment/GNU",
  lang: "zh",
)

= Readline

Readline 是 GNU 的一个库，许多软件都用到了它，学习还是很有必要的。

== 配置文件位置

配置文档位置默认是 `~/.inputrc`，可通过环境变量 `INPUTRC` 设置

== 文件语法

行类型：
- 空行忽略
- 为注释
- \$ 开头是条件结构
- 其他为按键绑定或变量设置

示例：
```
C-M-u: universal-argument
"\C-x\C-r": re-read-init-file
```

=== 键位

示例：
- C-x 表示 Ctrl+x
- M-x 表示 Meta+x（无 Meta 键的键盘为 ESC 再按 x）
- M-C-x 表示 ESC → Ctrl+x
- 命令可带数字参数，正向/负向影响执行方向

=== 输入宏

按键可以绑定到字符串，需使用引号，示例：

```
C-o: "> output"
"\e[11~": "Function Key 1"
```

宏内转义序列表：
- `\C-x`
- `\M-x`
- `\"`  `\'`  `\\`
- `\n` `\t` `\r` 等转义
- `\nnn` 八进制字符
- `\xHH` 十六进制字符

== 变量

#table(
  columns: (auto, auto, auto),
  align: (center + horizon, center + horizon, center + horizon),
  table.header([变量], [默认], [作用]),

  [`bell-style`], [audible], [响铃方式：none/visible/audible],
  [`comment-begin`], [\#], [M-\# 插入的注释前缀],
  [`completion-ignore-case`], [Off], [补全忽略大小写],
  [`convert-meta`], [On], [高位元 → ESC 前缀序列],
  [`disable-completion`], [Off], [禁用补全],
  [`editing-mode`], [emacs], [emacs 或 vi],
  [`enable-keypad`], [Off], [启用小键盘],
  [`expand-tilde`], [Off], [补全时进行 ~ 展开],
  [`horizontal-scroll-mode`], [Off], [水平滚动显示长行],
  [`input-meta`], [Off], [允许 8 位输入],
  [`keymap`], [emacs], [当前键盘映射],
  [`mark-directories`], [On], [补全目录名后加 /],
  [`mark-symlinked-directories`], [Off], [补全符号链接目录后加 /],
  [`match-hidden-files`], [On], [补全时匹配隐藏文件],
  [`show-all-if-ambiguous`], [Off], [多匹配时直接列出],
  [`visible-stats`], [Off], [补全显示文件类型标记],
)

设定示例：
```
set editing-mode vi
set completion-ignore-case on
```

== 条件结构

```
$if mode=emacs
   ...配置...
$endif

$if term=sun
   ...配置...
$endif

$if Bash
   "\C-xq": "\eb\"\ef\""
$endif

$include /etc/inputrc
```

== 默认按键

记录一些常用命令按键。

=== 光标移动

#table(
  columns: (auto, auto, auto),
  align: (center + horizon, center + horizon, center + horizon),
  table.header([命令], [默认键], [功能]),

  [`beginning-of-line`], [C-a], [到行首],
  [`end-of-line`], [C-e], [到行尾],
  [`forward-char`], [C-f], [前移一字符],
  [`backward-char`], [C-b], [后移一字符],
  [`forward-word`], [M-f], [前移一词尾],
  [`backward-word`], [M-b], [后移一词首],
  [`clear-screen`], [C-l], [清屏并重绘],
)

=== 历史命令

#table(
  columns: (auto, auto, auto),
  align: (center + horizon, center + horizon, center + horizon),
  table.header([命令], [默认键], [功能]),

  [`previous-history`], [C-p], [历史上一个],
  [`next-history`], [C-n], [历史下一个],
  [`reverse-search-history`], [C-r], [增量后向搜索（ESC / C-j 终止，C-g 取消）],
  [`forward-search-history`], [C-s], [增量前向搜索（同上）],
  [`non-incremental-reverse-search-history`], [M-p], [非增量后向搜索],
  [`non-incremental-forward-search-history`], [M-n], [非增量前向搜索],
  [`yank-last-arg`], [M-.], [插入上一条命令的最后一个参数],
)

=== 文本编辑

#table(
  columns: (auto, auto, auto),
  align: (center + horizon, center + horizon, center + horizon),
  table.header([命令], [默认键], [功能]),

  [`delete-char`], [C-d], [删除光标处字符],
  [`backward-delete-char`], [Backspace], [删除前一个字符],
  [`transpose-chars`], [C-t], [交换相邻两个字符],
  [`upcase-word`], [M-u], [词变大写],
  [`downcase-word`], [M-l], [词变小写],
  [`capitalize-word`], [M-c], [词首字母大写],
)

=== 剪切 / 粘贴

注意这里粘贴板是使用 kill-ring。

#table(
  columns: (auto, auto, auto),
  align: (center + horizon, center + horizon, center + horizon),
  table.header([命令], [默认键], [功能]),

  [`kill-line`], [C-k], [剪切到行尾],
  [`backward-kill-line`], [C-x Backspace], [剪切到行首],
  [`kill-word`], [M-d], [剪切词尾],
  [`backward-kill-word`], [M-Backspace], [剪切词首],
  [`yank`], [C-y], [粘贴],
  [`yank-pop`], [M-y], [轮换 kill ring],
)

=== 补全

#table(
  columns: (auto, auto, auto),
  align: (center + horizon, center + horizon, center + horizon),
  table.header([命令], [默认键], [功能]),

  [`complete`], [Tab], [普通补全],
  [`possible-completions`], [M-?], [显示可能补全],
  [`complete-filename`], [M-/], [文件补全],
  [`complete-command`], [M-!], [命令补全],
  [`dynamic-complete-history`], [M-Tab], [基于历史补全],
  [`menu-complete`], [无默认], [类似 shell 的菜单补全],
)

=== 宏

#table(
  columns: (auto, auto, auto),
  align: (center + horizon, center + horizon, center + horizon),
  table.header([命令], [默认键], [功能]),

  [`start-kbd-macro`], [C-x (], [开始录制宏],
  [`end-kbd-macro`], [C-x )], [结束录制],
  [`call-last-kbd-macro`], [C-x e], [执行宏],
)

=== 其他

#table(
  columns: (auto, auto, auto),
  align: (center + horizon, center + horizon, center + horizon),
  table.header([命令], [默认键], [功能]),

  [`undo`], [C-\_], [撤销],
  [`revert-line`], [M-r], [恢复原始行],
  [`insert-comment`], [M-\#], [插入 comment-begin],
  [`re-read-init-file`], [C-x C-r], [重新加载 inputrc],
  [`display-shell-version`], [C-x C-v], [显示版本],
)