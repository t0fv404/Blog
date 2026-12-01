#import "/typst/site.typ": template
#show: template.with(
  title: "Git",
  description: "Git 命令速记",
  date: datetime(year: 2026, month: 8, day: 31),
  modified: datetime(year: 2026, month: 9, day: 1),
  category: "environment",
  lang: "zh",
)

= Git

发现自己此前学习过于不仔细，闹了笑话。重新学了一遍，了解了许多用法，分清了概念，此处记录。

文章由 AI 生成，当然我做了些修改，请您甄别。这里的命令都十分简单，也足够使用，更复杂的建议遇到需求再去寻找。

实际上更建议直接 -h 看一下所有命令子选项，非常有帮助，而且 git 的 help 是有中文版本的#footnote[之所以这样强调，是因为我有个朋友看到我的截图才知道有中文版本]。

== 使用注意
=== 提交相关

- *提交粒度要合理*
  一个提交只做一件事，避免一次提交包含多个不相关的修改。这样后续回滚或查看历史时更精准。
- *提交信息要规范*
  用简洁明了的语言描述 “做了什么”，最好遵循约定式提交：
  - `feat: 新增xxx功能`（新功能）
  - `fix: 修复xxxbug`（bug 修复）
  - `docs: 更新接口文档`（文档修改）
  - `refactor: 重构用户模块代码`（代码重构，不影响功能）
  - `style: 调整代码风格`（仅格式、空格、分号等，不改动逻辑）
  - `perf: 性能优化`（提升性能的改动）
  - `test: 补充或修改测试`（单测、集成测试等）
  - `chore: 杂项任务`（构建流程、依赖升级、脚手架配置等，不影响源码或测试逻辑）
  - `build: 构建相关`（打包、编译、CI 构建脚本等）
  - `ci: 持续集成配置`（GitHub Actions、GitLab CI、Jenkins 等配置修改）
  - `revert: 回滚提交`（回滚某次历史提交）
  - `merge: 合并分支`（有的团队会专门用这个，或直接用默认的 merge 信息）
  - `deps: 依赖调整`（添加、升级、移除依赖）
  - `release: 发布相关`（打 tag、版本号变更等）
  这块可以学习 https://www.conventionalcommits.org/zh-hans/
- *避免模糊描述*
- *提交前检查修改内容*
  提交前用 `git status` 确认要提交的文件，用 `git diff` 检查具体修改内容，避免误提交敏感信息（如密码、密钥）或无关文件（如日志、临时文件）。

=== 分支管理

- *使用有意义的分支命名*
  分支名应体现用途，例如：

  - `feature/user-login`（新功能：用户登录）
  - `bugfix/payment-error`（bug 修复：支付错误）
  - `hotfix/security-vulnerability`（紧急修复：安全漏洞）
  - `refactor/xxx`：重构，不改变外部行为
  - `perf/xxx`：性能优化
  - `test/xxx`：测试相关
  - `docs/xxx`：文档相关
  - `release/xxx`：发布版本分支
  - `chore/xxx`：杂项维护，不直接影响业务逻辑
  - `build/xxx`：构建、打包相关
  - `build/xxx`：构建、打包相关

  避免 `dev1`、`test` 等模糊名称。
- *保持主分支稳定*
  `main`/`master` 分支应始终保持可部署状态，开发新功能时从主分支创建新分支，完成后通过 PR/MR 合并，合并前必须经过代码 review 和测试。
- *定期同步主分支更新*
  在功能分支开发时，定期从主分支同步最新代码（`git merge main` 或 `git rebase main`），避免后期合并时出现大量冲突。

=== 协作相关

- *推送前先拉取（pull）*
  推送本地修改到远程前，先用 `git pull` 拉取远程最新代码，解决本地与远程的冲突后再推送，减少远程仓库的冲突概率。
- *不强行推送已公开的历史*
  已推送到远程的提交，不要用 `git push --force` 强行覆盖（除非团队明确约定），就算用也最好用`--force-with-lease`。若需修改已推送的历史，优先用 `git revert` 而非 `git reset`。
- *及时清理无用分支*
  功能上线或 bug 修复后，删除对应的本地和远程分支（`git branch -d <分支名>`、`git push origin --delete <分支名>`），避免分支过多导致混乱。

=== 撤销与备份

- *谨慎使用 `git reset --hard`*
  该命令会彻底删除工作区和暂存区的修改，执行前务必确认没有需要保留的未提交内容，可先用 `git stash` 暂存（`git stash save "临时暂存"`），后续用 `git stash pop` 恢复。
- *善用 `git reflog` 备份操作记录*
  所有分支切换、提交、重置等操作都会被 `git reflog` 记录，即使误删提交，也能通过它找到历史哈希值恢复（`git reset --hard <哈希>`）。
- *重要节点打标签（tag）*
  发布版本时，用标签标记重要提交（`git tag -a v1.0 -m "正式发布v1.0版本"`），方便后续追溯特定版本的代码。

== 概念
=== 仓库

仓库是存放代码的地方，分为本地仓库和远程仓库、正常仓库和 bare 仓库。

=== 四个分区

- *工作区*：本地正在编辑的代码文件所在目录
- *暂存区*：一个准备提交的缓存区
- *提交*：见下面底层对象的 commit
- *Stash*：一个临时存放空间

=== 底层对象

- *blob*：文件内容（每个版本的文件内容是一个 blob 对象）
- *tree*：目录结构（记录“这个目录下有哪些文件/子目录，它们指向哪个 blob/tree”）
- *commit*：提交（指向一个顶层 tree + 父提交 + 提交信息）
- *tag*：带注释的标记（可以指向 commit）
- *refs*：各种指针的统一称呼

=== 存放方式

Git 中相似的 blob 按 hash 计算，如果 hash 一样就全部指向同一个 blob。

同时对于相似的 blob 或 tree，git 会存放一个完整版本，其他的则用补丁记录。

== 配置

```bash
git config [<scope>] <key> [<value>]
# 查看或设置配置项
# <scope>：--system（系统级）、--global（当前用户）、--local（当前仓库，默认）

git config --list --show-origin
# 列出所有生效配置及其来源文件；默认不显示来源
# 使用场景：排查某个配置是在哪里被设置的
```

常用配置项有：
- *user.email/user.name*: 设置提交的邮箱和用户名
- *init.defaultBranch*: 设置创建新仓库的时候默认分支名
- *pull.rebase*: 设置拉取时是否默认 rebase
- *branch.dev.rebase*: 对于 dev 这个分支设置拉取时是否默认 rebase
- *core.autocrlf*: 对文件换行符的转化规则

== 功能
=== 初始化

```bash
git init [<options>] [<directory>]
# 在当前目录或 <directory> 初始化一个新的 Git 仓库

-b <name>, --initial-branch <name>
# 指定初始化时的首个分支名；默认使用 init.defaultBranch 或内置值（如 main/master）
# 使用场景：统一使用 main 作为默认分支；例：git init -b main

--template <目录>
# 从指定模板目录拷贝 hooks、配置等初始化仓库；默认使用系统模板目录
# 使用场景：团队统一预置 commit-msg hook 等；例：git init --template /path/to/template

--bare
# 创建 bare 仓库，仅含 .git 内容，无工作区；默认 false（普通仓库）
# 使用场景：作为远程中央仓库（服务器端）；例：git init --bare repo.git

--separate-git-dir <gitdir>
# 将 Git 仓库存放在 <gitdir>，当前目录仅作为工作区；默认 .git 目录在当前目录
# 使用场景：共享对象库、多 worktree 高级用法；例：git init --separate-git-dir =/repo/store
```

=== 远程

==== 克隆

```bash
git clone [<options>] <repo> [<dir>]
# 克隆仓库到本地
# <repo> 远程地址
# <dir>  本地目录名（可选）

-b <branch>, --branch <branch>
# 克隆后直接检出指定分支；默认检出远程 HEAD
# 使用场景：只关心某个开发分支；例：git clone -b dev <url>

--depth <n>
# 浅克隆，只保留最近 n 次提交；默认完整历史
# 使用场景：CI 环境或大仓库只需最新代码，速度极快

--recurse-submodules
# 初始化并更新子模块；默认不处理子模块
# 使用场景：项目包含子模块且需要完整运行环境

-j <n>, --jobs <n>
# 并行拉取子模块的数量；默认 1
# 使用场景：加速包含大量子模块的仓库克隆

-o <name>, --origin <name>
# 自定义远程仓库名；默认 origin
# 使用场景：Fork 模式下将原仓库命名为 upstream
```

==== 远程

```bash
git remote <subcommand> <args>
# 管理远程仓库连接

add <name> <url>
# 添加远程仓库；例：git remote add origin https://...

remove/rm <name>
# 删除远程关联；例：git remote remove origin

set-url <name> <newurl>
# 修改远程 URL；例：git remote set-url origin git@github.com: user/repo.git
# 使用场景：从 HTTPS 切换到 SSH 协议

prune <name>
# 清理本地已失效的远程分支引用；同 git fetch -p
# 使用场景：远程分支已删，但 git branch -r 还能看到

-v, --verbose
# 显示详细 URL 信息；默认只显示名称
# 使用场景：查看 fetch/push 的具体地址；例：git remote -v
```

==== 拉取

```bash
git fetch [<options>] [<repository>]
# 从远程拉取更新到本地跟踪分支（如 origin/main），不合并

-p, --prune
# 清理本地已过期的远程分支引用；默认不清理
# 使用场景：保持本地远程分支列表整洁

--all
# 拉取所有远程仓库的更新；默认只拉取当前关联的远程
# 使用场景：配置了多个远程（如 origin 和 upstream）时

--tags
# 强制拉取 tag；默认根据配置决定
# 使用场景：确保本地拥有所有发布版本标签
```

```bash
git pull [<options>] [<repository> [<refspec>...]]
# 拉取并合并（fetch + merge/rebase）

-r, --rebase
# 使用变基代替合并；默认 merge
# 使用场景：保持提交历史线性整洁；例：git pull -r

--autostash
# 拉取前自动 stash 本地修改，拉取后 pop；默认 false
# 使用场景：本地有未提交工作但也想同步远程代码；例：git pull -r --autostash
```

==== 推送

```bash
git push [<options>] [<repository> [<refspec>...]]
# 推送本地提交到远程

-u, --set-upstream
# 建立追踪关系；默认不建立
# 使用场景：新分支首次推送；例：git push -u origin feature-a

-f, --force
# 强制推送（覆盖远程）；默认拒绝非快进推送
# 使用场景：本地 rebase 重写历史后同步到远程（慎用）

--force-with-lease
# 安全的强制推送，仅当远程引用未被他人更新时才覆盖；默认无
# 使用场景：想强推但怕覆盖同事刚推上去的代码（推荐代替 -f）

-d, --delete
# 删除远程分支或标签；默认无
# 使用场景：删除已合并的远程分支；例：git push origin -d feature-a

--tags
# 推送所有本地标签；默认不推送标签
# 使用场景：发布版本时；例：git push origin --tags

--follow-tags
# 推送代码时顺带推送相关的 annotated tags；默认不推
# 使用场景：日常推送代码并附带版本号
```

=== 查询
==== 比较

比较两者差异，需要说明的是 `<path>` 是可选项，可以是目录或者文件。`<字母>` 是任意提交/分支/tag

```bash
git diff [<options>] [<commit>|<A>] [<B>] [--] [<path>...]
# 比较不同版本/状态之间的差异；不带提交时为 工作区 vs 暂存区

git diff
# 比较：工作区 vs 暂存区；默认显示未暂存改动
# 使用场景：提交前查看还没 add 的内容

git diff --staged
# 比较：暂存区 vs HEAD；默认关闭（需显式写出）
# 使用场景：查看即将提交的内容

git diff --cached
# 同 --staged；默认关闭
# 使用场景：与 --staged 等价命令

git diff <A>
# 比较：(工作区+暂存区) vs 提交 A；默认关闭
# 使用场景：当前状态与某历史提交的差异

git diff <A> <B> -- <path>
# 比较：提交 B vs 提交 A（顺序影响 + / - 方向）；默认不限定 path
# 使用场景：对特定文件/目录在两个版本间的差异

git diff A...B
# 等价于 git diff $(git merge-base A B) B；即 B 相对 (A 和 B 的共同祖先) 的改动
# 使用场景：看分支 B 自从从 A 分出去之后自己做了什么
```

```bash
--no-index
# 即使不在 Git 仓库中，也比较两个路径；默认要求在仓库
# 使用场景：把 git 当通用 diff 工具；例：git diff --no-index a.txt b.txt

-u, -p
# 输出补丁格式(统一 diff)，显示具体行级增删；默认即为补丁格式
# 使用场景：日常查看改动内容、代码审查

-z
# 输出 diff-raw，行结尾使用 NUL；默认用换行
# 使用场景：脚本逐行安全解析（含特殊字符路径）

-w, --ignore-all-space
# 完全忽略空白差异（缩进、空格数变化）；默认不忽略
# 使用场景：统一格式化后只看逻辑变化；例：git diff -w HEAD~1

--ignore-space-at-eol
# 忽略行尾空白差异；默认不忽略
# 使用场景：避免无意义尾空格改动干扰

--ignore-space-change
# 忽略空白数量变化（多个空格变一个）；默认不忽略
# 使用场景：仅关注 token 变化，不关心空格数量

--diff-filter=<ACDMRT>...
# 只显示特定类型变更（A 新增、D 删除、M 修改、R 重命名、C 拷贝、T 类型变化）；默认全部
# 使用场景：只看新增/删除/重命名文件；例：git diff --diff-filter = D --name-only

--word-diff
# 行内级 diff，以词（或小片段）为单位显示差异；默认行级
# 使用场景：同一行小改动时更易看清

--color-moved
# 高亮显示移动的代码块；默认关闭
# 使用场景：大范围重构/移动代码时区分“移动 vs 新删”

--stat
# 显示每个文件增加/删除多少行及总改动摘要；默认显示完整补丁
# 使用场景：快速了解改动规模；例：git diff --stat

--numstat
# 每行输出 “新增行数 删除行数 文件名”；默认关闭
# 使用场景：脚本统计改动规模

--patch-with-stat
# 同时输出 stat 概览和详细 patch；默认关闭
# 使用场景：既要摘要又要行级细节

--name-only
# 只显示改动文件名；默认显示内容
# 使用场景：只关心哪些文件变了

--name-status
# 显示文件名及状态（A/M/D 等）；默认不显示状态汇总
# 使用场景：查看新增/修改/删除文件列表

-R
# 交换比较方向；默认从左到右
# 使用场景：需要反向看 + / -（通常较少用）

-B
# 检测几乎完全重写的文件，将大量改动视为重写；默认轻度检测
# 使用场景：大量重写文件时更合理的 diff 表达

-M
# 检测重命名文件；默认有限检测（视设置）
# 使用场景：重命名文件不想被看成“删一个加一个”

-C
# 检测拷贝文件；默认不做复杂 copy 检测
# 使用场景：识别从现有文件复制出来的新文件

-l <n>
# 限制重命名检测的路径数上限；默认较大
# 使用场景：极大仓库提高 diff 性能

-O<file>
# 按 <file> 中列出的路径顺序输出 diff；默认按路径排序
# 使用场景：自定义审阅顺序

-S<string>
# 找到引入或删除特定字符串的变更；默认不筛选
# 使用场景：定位引入某函数/常量的提交

--pickaxe-all
# 配合 -S，在命中时显示所有文件的 diff；默认只显示匹配文件
# 使用场景：查看某个改动上下文的完整提交影响

-a, --text
# 将所有文件当作文本处理，即便看起来像二进制；默认按类型判断
# 使用场景：误判为二进制的文本文件（如含特殊字符的 log）
```

==== 状态

显示哪些文件已经暂存还未提交，哪些被跟踪且被修改，哪些未被跟踪的文件。

```bash
git status [<options>] [--] [<path>...]
# 显示工作区、暂存区相对于 HEAD 的状态：已暂存、未暂存、未跟踪文件等

git status
# 详细状态，包含提示信息；默认命令
# 使用场景：日常了解当前改动情况

-v, --verbose
# 显示更详细信息（某些模式下可以附带 diff）；默认关闭
# 使用场景：希望在 status 中直接看到更多上下文

-s, --short
# 简洁输出（双列状态码，如 M 、A、D、??）；默认长格式
# 使用场景：快速查看变更概况；例：git status -s

--porcelain[=<version>]
# 机器可读稳定格式（无颜色、固定字段）；默认人类可读
# 使用场景：脚本解析仓库状态

-b, --branch
# 显示当前分支名和与上游的 ahead/behind 信息；默认已包含
# 使用场景：关注当前分支相对远程的进度

-z, --null
# 用 NUL 分隔路径名而不是换行；默认换行
# 使用场景：脚本安全处理包含空格/特殊字符的文件名

-u[=<mode>], --untracked-files[=<mode>]
# 控制未跟踪文件显示；默认 all
# mode: all（全部）、normal（普通）、no（不显示）
# 使用场景：大量生成文件时用 -uno 减少噪音；例：git status -uno

--ignore-submodules[=<when>]
# 忽略子模块变更；默认 all
# when: all（全部忽略）、dirty（忽略已提交状态的子模块中的本地改动）、untracked（忽略子模块内未跟踪文件）
# 使用场景：含子模块项目但暂时不关心其内部变更

--no-ignore-submodules
# 不忽略子模块变更；默认按 ignore-submodules 设置
# 使用场景：需要检查子模块状态时显式开启

--ignored[=<mode>]
# 显示被 .gitignore 忽略的文件；默认 traditional（有限提示）
# mode: traditional（传统行为）、matching（列出所有匹配忽略规则的文件）、no（不显示）
# 使用场景：检查 .gitignore 是否正确；例：git status --ignored = matching
```

==== 日志

log 本质展示的是 commit 的信息和关系。

```bash
git log [<options>] [<revision range>] [[--] <path>...]
# 查看提交历史

--oneline
# 单行简洁显示（Hash + 标题）；默认显示完整信息
# 使用场景：快速浏览历史脉络

--graph
# ASCII 图形化显示分支合并路径；默认无图
# 使用场景：查看分支分叉和合并结构

--decorate
# 显示分支和标签指向（通常配合 --oneline）；默认 auto
# 使用场景：查看提交对应的引用名称

--all
# 显示所有分支的历史，不仅是当前分支；默认仅当前
# 使用场景：配合 --graph 查看整个仓库的演进；例：git log --oneline --graph --all

-p, --patch
# 显示每次提交的具体代码差异；默认仅显示元数据
# 使用场景：代码审查，查看具体改了什么

--stat
# 显示每次提交的文件增删统计；默认无
# 使用场景：了解每次提交的改动规模

-n <number>
# 限制显示最近 n 条；默认显示所有
# 使用场景：只看最近几次提交；例：git log -n 5

--author="<pattern>"
# 按作者筛选；默认所有作者
# 使用场景：查找某个人的提交

--grep="<pattern>"
# 按提交信息搜索；默认无
# 使用场景：查找包含 "bugfix" 的提交

-S "<string>"
# 搜索代码内容的变动（添加或删除）；默认搜 message
# 使用场景：查找 "const API_URL" 这行代码是哪次提交写的

--since="2 weeks ago"
# 按时间筛选；默认所有时间
# 使用场景：生成周报或月报
```

ls-tree 用于列出树对象（目录/文件快照）的内容，不改变工作区。

```bash
git ls-tree -r <commit> --name-only
# 列出某个提交中包含的所有文件名；默认不加 -r 只列当前目录
# 使用场景：查看某历史版本的文件列表
```

git blame 用于查询文件中每行代码的历史修改。

```bash
git blame [<options>] [<rev>] [--] <file>
# 查询文件中每行代码是谁、在哪个提交中最后修改的

<无参数>
# 显示每行的提交哈希、作者、时间、行号、内容
# 使用场景：追溯某行代码的引入原因，找到责任人

-L <start>,<end>
# 只查看指定行范围；默认整个文件
# 使用场景：只看某段代码的历史；例：git blame -L 10,50 main.py

-L :<funcname>
# 只查看指定函数范围；默认整个文件
# 使用场景：追踪某个函数的所有变更；例：git blame -L :login src/auth.py

-e, --show-email
# 显示作者邮箱而非用户名；默认显示用户名
# 使用场景：需要发邮件联系作者时

-s
# 隐藏作者名和时间戳，只显示提交哈希；默认显示全部
# 使用场景：只关心提交归属，信息更简洁

-w
# 忽略空白变更（缩进、空格调整不计入 blame）；默认不忽略
# 使用场景：大规模格式化代码后，仍能追溯到真正的逻辑作者

-M[<score>]
# 检测行在文件内的移动；默认不检测
# 使用场景：代码被挪动位置后，仍能追溯到原始作者

-C[<score>]
# 检测行在文件内及跨文件的复制；默认不检测
# 使用场景：代码被复制到其他文件后，仍能追溯到原始作者

--ignore-rev <rev>
# 忽略指定的提交（如纯格式化提交）；默认不忽略
# 使用场景：跳过 "prettier" 或 "format all" 这类大规模机械化提交

--ignore-revs-file <file>
# 从文件中读取要忽略的提交列表；默认无
# 使用场景：团队维护一个 .git-blame-ignore-revs 文件，统一跳过格式化提交

--color-by-age
# 按代码年龄着色，越旧的行颜色越深；默认不着色
# 使用场景：直观感受代码中哪些部分长期未变、哪些是新加的

--color-lines
# 用不同颜色区分相邻行中重复的元数据；默认不着色
# 使用场景：多行归属同一提交时，视觉上更清晰
```

reflog 同 log 不一样，它是整个 git 操作的本地存储，你可以通过 reflog 和 reset 撤回到任意动作。

```bash
git reflog [<options>]
# 查看引用日志

<无参数>
# 显示 HEAD 的变动历史
# 使用场景：找回被 reset --hard 丢弃的提交，或找回被删分支的末端提交

show <branch>
# 显示指定分支的变动历史
# 使用场景：查看某个分支的指针移动轨迹

--date=iso
# 显示具体操作时间；默认相对时间
# 使用场景：按时间点定位误操作
```

=== 工作流
==== 暂存

```bash
git add [<options>] [--] <pathspec>...
# 将工作区改动加入暂存区，为下一次提交做准备

git add file/dir
# 添加单个文件或者目录当前改动到暂存区；默认递归子目录
# 使用场景：选择性地提交部分文件

git add .
# 添加当前目录下所有修改和新文件（但不记录删除）；默认基于当前目录
# 使用场景：简单场景快速暂存所有新增和修改

git add -u
# 只添加已跟踪文件的修改和删除（不包含新文件）；默认不启用
# 使用场景：只提交已有文件的变动；例：git add -u && git commit

git add -A
# 添加所有修改，包括新增/修改/删除；默认不启用
# 使用场景：本次提交希望完全反映当前状态；等价于旧版本中 git add . && git add -u

git add -n, --dry-run
# 预演，显示哪些文件将被添加，但不实际添加；默认 false
# 使用场景：确认 add 的文件范围；例：git add -n .

git add -v, --verbose
# 显示添加时的详细信息；默认关闭
# 使用场景：调试暂存内容

git add -i, --interactive
# 交互式暂存菜单（按文件/块操作）；默认关闭
# 使用场景：需要更精细控制暂存内容

git add -p, --patch
# 按 hunk 交互式选择暂存；默认关闭
# 使用场景：一个文件里做了多处不相关改动，只想提交其中部分；例：git add -p app.js

-U<n>, --unified <n>
# 配合 -p，显示每个 hunk 前后 n 行上下文；默认 3 行
# 使用场景：在 patch 模式下看更多上下文方便判断

--inter-hunk-context <n>
# 若两个 hunk 之间行距 <= n，则合并显示中间上下文；默认仅分段显示
# 使用场景：相近多处改动希望作为一个整体查看/暂存

-e, --edit
# 在编辑器中手动编辑当前 diff 后再应用到暂存区；默认关闭
# 使用场景：需要非常精细地删减/重组补丁（高级）

-f, --force
# 强制添加被 .gitignore 忽略的文件；默认不添加被忽略文件
# 使用场景：个别 ignore 规则中的文件确实要入库；例：git add -f debug.log

--pathspec-from-file <file>
# 从 <file> 中读取要添加的路径列表；默认从命令行参数
# 使用场景：脚本/批量操作指定大量路径
```

==== 提交

```bash
git commit [<options>] [--] [<pathspec>...]
# 将暂存区内容生成一个新的提交

-m "<message>"
# 在命令行直接指定提交说明；默认打开编辑器填写
# 使用场景：简洁说明提交内容；例：git commit -m "fix: 修复登录 bug"

-a, --all
# 在提交前自动暂存所有已跟踪文件的修改和删除（等价于 git add -u）；默认不启用
# 使用场景：小改动、只涉及已跟踪文件时简化流程；例：git commit -am "small fix"

--dry-run
# 预演提交，显示将要提交的内容但不真正创建提交；默认 false
# 使用场景：确认暂存内容是否符合预期

--amend
# 修改上一次提交（内容和/或 message），生成新提交替换旧提交；默认 false
# 使用场景：刚提交完发现漏了文件或信息写错；例：git commit --amend

--amend --no-edit
# 仅修改上次提交内容，不更改提交说明；默认需要编辑信息
# 使用场景：只想往上一次提交里补文件

-v, --verbose
# 在编辑器中附带显示本次提交的 diff；默认不显示
# 使用场景：边看 diff 边写 message；例：git commit -v

--template <file>
# 使用指定模板文件作为默认提交信息；默认无模板
# 使用场景：团队统一 commit message 格式

--cleanup <mode>
# 控制提交信息中空行和注释的清理方式；默认 strip
# 使用场景：需要保留特定格式时调整

--fixup=<commit>
# 创建一个“修复”指定提交的特殊提交（自动带 fixup! 前缀）；默认不启用
# 使用场景：配合 rebase -i --autosquash 将修复提交自动合并回原提交

# 与 fixup 搭配的常用命令：
git rebase -i --autosquash <base>
# 交互式变基并自动整理 fixup!/squash! 提交；默认不开启 autosquash
# 使用场景：清理历史前将多次修正压缩到原提交
```

==== 还原

还原文件内容/状态

```bash
git restore [<options>] [--source=<tree-ish>] [--] <file>...
# 还原文件内容/状态到某个提交或暂存区状态

git restore <file>
# 恢复工作区中文件为 HEAD 版本；默认只影响工作区（等价 --worktree）
# 使用场景：丢弃尚未暂存的修改；例：git restore app.js

-W, --worktree
# 显式指定只恢复工作区；默认开启
# 使用场景：明确只想丢弃本地修改不动暂存区

-S, --staged
# 恢复暂存区（index）中文件为指定版本；默认不影响暂存区
# 使用场景：撤销 git add；例：git restore --staged app.js

--source=<branch/commit>
# 指定从哪个版本恢复，默认 HEAD
# 使用场景：从其他分支或历史版本恢复文件；例：git restore --source = main path/to/file

-q, --quiet
# 安静模式，抑制进度输出；默认关闭
# 使用场景：脚本中减少噪音

--progress / --no-progress
# 控制是否显示进度条；默认终端显示进度

-m, --merge
# 在恢复时进行三方合并，保留当前改动并尝试合并目标版本；默认直接覆盖
# 使用场景：希望将另一个版本的更改合并进当前修改而不是覆盖

-2, --ours
# 在冲突状态下，选择“我们的版本（当前分支）”；默认不改变冲突选择
# 使用场景：解决冲突时批量保留当前分支版本

-3, --theirs
# 在冲突状态下，选择“对方版本（合入分支）”；默认不改变冲突选择
# 使用场景：解决冲突时批量接受远程或目标分支版本

-p, --patch
# 交互式按 hunk 选择恢复哪些改动；默认恢复整个文件
# 使用场景：只想丢弃一部分改动；例：git restore -p file

-U <n>, --unified <n>
# 修补显示时的上下文行数（配合 -p）；默认 3
# 使用场景：在 patch 模式恢复时查看更多上下文

--pathspec-from-file <file>
# 从文件中读取要恢复的路径列表；默认从命令行参数
# 使用场景：批量恢复大量路径
```

==== 删除

```bash
git rm [<options>] [--] <path>...
# 删除工作区文件并将删除操作加入暂存区

git rm filename.txt
# 删除该文件并暂存删除；默认不强制删除有未提交修改的文件
# 使用场景：从项目中移除文件，并在下次提交中记录删除

--cached
# 只从暂存区和版本控制中删除，不删除工作区文件；默认会删除文件
# 使用场景：停止跟踪某文件但保留本地副本；例：git rm --cached config.local

-r
# 递归删除目录下所有受控文件；默认仅删除单个文件
# 使用场景：移除整个模块目录；例：git rm -r old_module/

-f, --force
# 强制删除即使本地有未提交修改；默认拒绝以防止数据丢失
# 使用场景：确认改动不再需要时
```

==== 回退

```bash
git reset [<mode>] [<commit>] [--] [<paths>...]
# 重置当前分支 HEAD 和 index/工作区到指定状态，常用于“撤销提交/暂存”

git reset --soft HEAD~1
# 仅移动 HEAD（撤销最近一次提交），保留暂存区和工作区；默认模式为 --mixed
# 使用场景：想修改最近提交的 message 或合并提交内容

git reset --mixed HEAD~1
# 移动 HEAD 并重置暂存区为该提交，但保留工作区；这是默认模式
# 使用场景：撤销提交并退回到“只改了文件还没 add”的状态

git reset --hard HEAD~1
# 移动 HEAD 并同时重置暂存区和工作区为该提交；会丢失未保存改动
# 使用场景：完全放弃最近提交及当前修改（危险）

git reset --hard <commit>
# 将当前分支回退到指定提交；默认会丢弃之后所有提交和本地修改
# 使用场景：重置分支历史（未推送时使用）

git revert <commit>
# 创建一个新的提交来“反做”指定提交的改动；默认保留历史
# 使用场景：已推送的提交需要撤销，但不想重写历史；例：git revert HEAD

git revert HEAD
# 撤销最近一次提交，生成反向提交

-n, --no-commit
# 执行反转但不自动生成提交；默认自动提交
# 使用场景：连续撤销多个提交，最后一次性 commit
```

==== stash

```bash
git stash [push] [<options>]
# 临时保存工作区进度

-m "<message>"
# 保存当前进度并添加说明；默认无说明
# 使用场景：需切换分支处理紧急任务；例：git stash -m "WIP: login form"

-u, --include-untracked
# 同时暂存未追踪的文件；默认只暂存已追踪
# 使用场景：新增了文件还没 add，想一起暂存

pop [<index>]
# 恢复最近一次进度并从列表中删除；默认 stash@{0}
# 使用场景：回到之前的任务继续工作

apply [<index>]
# 恢复进度但不删除；默认 stash@{0}
# 使用场景：尝试恢复，确保无冲突后再 drop

list
# 列出所有 stash 记录
# 使用场景：查看保存了哪些现场

drop [<index>]
# 删除指定的 stash；默认 stash@{0}

clear
# 清空所有 stash；(慎用)
```

==== 标记

```bash
git tag [<options>] [<tagname> [<commit>]]
# 管理版本标签

-a <name> -m "<msg>"
# 创建附注标签（推荐）；默认轻量标签
# 使用场景：发布版本 v1.0.0

-d <name>
# 删除本地标签

<无参数>
# 列出所有标签
```

=== 分支

==== 管理

```bash
git branch [<options>] [<branch-name>]
# 管理分支

-a, --all
# 查看所有分支（本地+远程）；默认仅本地
# 使用场景：查看远程有哪些分支

-d
# 删除已合并的分支；默认不删除未合并分支
# 使用场景：清理已完成的功能分支

-D
# 强制删除分支；默认拒绝
# 使用场景：丢弃无用的实验性分支或错误分支

-m <old> <new>
# 重命名分支；默认无
# 使用场景：纠正拼写错误；例：git branch -m masetr master

-vv
# 显示分支对应的远程上游及领先/落后情况；默认简略
# 使用场景：检查本地分支是否与远程同步

--contains <commit>
# 列出包含指定提交的分支；默认无
# 使用场景：判断某个 bug 修复是否已经合并到了 release 分支
```

==== 切换

```bash
git switch [<options>] <branch>
# 切换分支

-c, --create <new-branch>
# 创建并切换到新分支；默认仅切换
# 使用场景：开始新功能开发；例：git switch -c feature-new

-
# 切换回上一个分支（类似 cd -）；默认无
# 使用场景：在两个分支间频繁切换对比

--detach <commit>
# 切换到游离 HEAD 状态；默认切换分支
# 使用场景：只想查看某个历史提交，不创建新分支
```

==== 合并

```bash
git merge [<options>] <commit>
# 合并指定分支到当前分支

--no-ff
# 禁止快进合并，强制生成 merge commit；默认允许快进
# 使用场景：保留分支合并的历史痕迹（Feature Flow 常用）

--squash
# 将目标分支所有提交压缩为一个变更，不自动提交；默认 false
# 使用场景：将琐碎的开发提交合并成一个整洁的提交

--abort
# 终止合并，恢复到合并前状态；默认无
# 使用场景：解决冲突太麻烦，想放弃合并
```

==== 变基

```bash
git rebase [<options>] <upstream>
# 将当前分支的修改“移植”到上游分支之上

-i, --interactive
# 交互式变基；默认自动
# 使用场景：修改历史、合并提交、调整提交顺序、删除提交；例：git rebase -i HEAD~3

--continue
# 解决冲突后继续变基
# 使用场景：变基过程中断后继续

--abort
# 终止变基，回到操作前状态
# 使用场景：变基搞砸了，想重来

--onto <newbase> <oldbase> <branch>
# 变基移植，将 <branch> 从 <oldbase> 移植到 <newbase>；默认无
# 使用场景：高级分支修剪；例：把 feature 从 dev 移植到 main
```

==== Cherry-pick

```bash
git cherry-pick [<options>] <commit>...
# 将特定的提交应用到当前分支

-n, --no-commit
# 应用修改但不自动提交；默认自动提交
# 使用场景：想把改动拿过来再修补一下

-e, --edit
# 编辑提交信息；默认使用原提交信息
```



== 符号
=== 名称与引用

- HEAD：当前检出的提交/分支。
- HEAD^ 或 HEAD~：父提交（上一个版本）。
- HEAD~n：第 n 级父提交。例：HEAD~2（爷爷节点）。
- HEAD^n：第 n 个父节点（用于合并提交）。例：HEAD^2（Merge 时的第二个分支来源）。
- hash：SHA-1 哈希值（前 7 位通常够用）。
- branch@{n}：Reflog 引用。例：main@{yesterday}（昨天 main 分支指向哪里）。

=== 通配符

```
*：通配符。
	例：git log *.js（查看所有 js 文件的历史）。
:：魔术前缀。
  :/<text>：全局按提交信息搜索最近的提交。例：git show :/fix（显示最近包含 fix 的提交）。
  :(top) 或 :/：从项目根目录开始匹配。例：git grep "TODO" :/（在整个项目搜 TODO）。
  :(exclude) 或 :!：排除模式。例：git add . :!vendor/（添加当前目录但不包含 vendor 文件夹）。
.. 和 ...：范围选择。
  A..B：在 B 中但不在 A 中的提交（A 到 B 的补集）。
  A...B：A 和 B 的对称差（Diff 中常用，Log 中表示两个分支各自独有的提交）。
```

== git特殊文件
=== .gitignore

生效范围：.gitignore 只影响未跟踪文件；根目录文件作用于整个仓库，子目录文件仅作用于该子目录且优先级更高；`~/.gitignore_global` 通过 core.excludesfile 对所有仓库生效。

规则：
- 文件名/目录名：直接写名字匹配所有同名项，末尾 / 限定仅匹配目录。
- \*：匹配任意字符但不跨 /。
- \*\*：匹配任意层级目录。
- /：开头锚定仓库根目录，中间表示目录层级。
- !：否定规则，需写在被否定规则之后，取消忽略。
- \#：行首为注释，行内 \# 后的内容也视为注释。
- \：转义 \#、!、\* 等特殊字符。

=== .gitattributes

作用：按路径模式为文件设置属性，对已跟踪文件同样生效。放在根目录对全仓库生效，子目录内的只对该子目录生效；优先级高于 core.autocrlf 等 config 配置。

常用属性：
- text / -text / text=auto：行尾规范化处理（强制 / 不处理 / 自动检测）
- eol=lf / eol=crlf：指定行尾风格
- binary：标记二进制文件，不做 diff/merge
- diff / merge：指定自定义差异、合并驱动
- filter：自定义内容过滤器（如 LFS）
- export-ignore：归档导出（git archive）时排除
- working-tree-encoding：声明工作区文件编码
- linguist-\*：GitHub 语言统计相关属性

=== .gitmodules

作用：记录仓库中所有 submodule 的清单，供 git submodule 系列命令读取；放在根目录。

每项字段：
- path：子模块在工作区中的路径
- url：子模块仓库地址
- branch（可选）：指定跟踪的分支
- ignore（可选）：忽略子模块脏状态判定
- shallow（可选）：浅克隆子模块


注意：clone 未带 --recursive 时，需执行 git submodule update --init --recursive 拉取内容。

=== .git-blame-ignore-revs

作用：记录需要在 git blame 中跳过的提交（如大范围格式化、重构），避免 blame 结果被噪声提交干扰。

使用：
- 每行一个提交哈希，\# 开头的行是注释
- 默认不生效，需配置：git config blame.ignoreRevsFile .git-blame-ignore-revs
- GitHub 网页端会自动读取该文件并用于 blame 视图

=== .gitkeep

占位空文件，是一个约定俗称的命名。

== Hook

Git Hooks（钩子）是 Git 在特定事件（如提交、推送、合并）发生时自动触发的脚本。它们允许开发者在 Git 执行流程的特定点“插入”自定义逻辑。

通常位于项目的 `.git/hooks/` 目录下。

- *位置*：`.git/hooks/`。
- *激活方式*：去掉文件名后缀 `.sample`，并赋予可执行权限 (`chmod +x`)。
- *语言*：任意可执行脚本（Bash, Python, Node, Ruby 等），只要有正确的 Shebang (如 `#!/bin/sh`)。
- *阻断机制*：如果脚本退出码（Exit Code）*非 0*，Git 会*中止*当前操作（适用于 `pre-` 开头的钩子）。

#table(
  columns: (auto, auto, auto, auto),
  align: (center + horizon, center + horizon, center + horizon, center + horizon),
  table.header([钩子名称], [类型], [阻断操作?], [典型用途]),

  [`pre-commit`], [客户端], [*是*], [Lint 代码、格式化、简单的单元测试],
  [`prepare-commit-msg`], [客户端], [否], [自动生成提交信息模板],
  [`commit-msg`], [客户端], [*是*], [校验提交信息的格式规范],
  [`post-commit`], [客户端], [否], [发送通知],
  [`pre-push`], [客户端], [*是*], [运行全量测试、防止推送到受保护分支],
  [`pre-receive`], [服务端], [*是*], [权限校验、大文件拦截],
  [`post-receive`], [服务端], [否], [触发 CI 构建、自动部署脚本],
)
