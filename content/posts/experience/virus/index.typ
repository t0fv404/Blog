#import "/typst/site.typ": template
#show: template.with(
  title: "C2 开发学习",
  description: "学习参考用，未在任何实战下使用。",
  date: datetime(year: 2026, month: 9, day: 24),
  modified: datetime(year: 2026, month: 9, day: 28),
  category: "从0到1的计算机之旅/C2",
)

= C2 开发学习

许多内容 AI 写的，虽然改了一些内容，应该能一眼丁真，就不一一说明哪里 AI 写的，注意甄别。

== 术语和开源项目

这个领域有一堆神秘术语，这里记录一下：
- *C2*: Command & Control 的简写。
- *IOC*: Indicator of Compromise，失陷指标，意思就是静态残留物。
- *IOA*: Indicator of Attack，攻击指标，意思就是行为链，比如经典的 `VirtualAllocEx → WriteProcessMemory → CreateRemoteThread`。
- *YARA*: 一个写规则和匹配字节模式的工具。

几个优秀开源项目：
- https://sliver.sh/
- https://docs.metasploit.com/
- https://www.simpleremoter.com/

== 插件加载器

攻击者对于 C2 的功能要求会随着攻击情况而改变，所以不可能所有功能都是最开始编译好的放在里面，一个成熟的 C2 客户端必然是插件化的。

直接拿现代化的开源 C2 #link("https://github.com/BishopFox/sliver")[Sliver] 举例，它有 memmod、bofloader、CLR host、wazero、Donut 和 malasada/beignet 6 种加载器，分别负责手工映射 PE、加载 BOF、加载 .NET assembly、加载 Wasm、辅助 PE/.NET 转化为 shellcode 和辅助 so 转化为 shellcode。

实现一个通用的加载器，我们就可以去调用别人已经写好的插件，是一个十分划算的方式，我们应当参考通用加载方式的情况下在加上自己的创新。（虽然极有可能大部分开源插件都被 edr 和杀软标记了）

因为我们着重 Windows 和原生二进制插件，所以主要讲讲二进制的通常加载方式。

=== 二进制加载方式

主要五种：
- 系统 API 加载：使用 API 去加载二进制文件获取函数。只能加载磁盘文件，不能从内存加载字节。
- BOF：使用 COFF，没有 PE 头，由加载器现场做重定位和符号解析，入口固定。
- 手工映射：用户态直接加载二进制文件。
- RDI：相比手工映射，loader 是做在模块内部。
- ShellCode：直接调用 PIC（地址无关代码）。

=== 调用方式

主要四种：
- 使用名字查找导出表
- 使用序号查找导出表
- 使用虚表
- 使用一个导出函数，导出函数根据参数更改控制流

对于字符串方式需要考虑：字符串加密，导出表的映射关系，以及空间大小。

=== 优劣势分析和使用场景

几种方式各有取舍，下面按优势、劣势、适用场景对比：

#table(
    columns: (auto, auto, auto, auto),
    align: (center + horizon, center + horizon, center + horizon, center + horizon),
    table.header([方式], [优势], [劣势], [使用场景]),

    [系统 API 加载], [最省事，功能最全，异常处理、TLS、资源都正常，好调试], [必须落盘留文件 IOC，会进 PEB 模块列表，`LoadLibrary` 调用被监控], [开发期验证、不在乎痕迹的内网场景],
    [BOF], [体积最小、没有 PE 头、有现成生态(Cobalt 的 beacon.h 契约),加载器现场解析], [单线程短任务、要自己写 COFF 加载器、能力受限], [按需下发；一个功能一个文件],
    [手工映射], [不落盘、不进模块列表、映射全程可控、可常驻可加密], ["有 PE 头却不在模块列表里"本身是矛盾点，异常表、TLS 要自己处理], [隐藏文件痕迹又需要常驻复用的场景],
    [RDI], [模块自带加载器，丢进任何进程都能自加载，宿主逻辑极简], [体积大、回扫 MZ 和 PEB hash 易被特征化、loader 明文驻留], [远程注入时传 DLL、需要自包含的场景],
    [ShellCode], [结构特征最少、最灵活、任何字节缓冲区都能放], [无标准契约；能否反复调用看是否写成可重入（很多不返回、自毁），几乎无法排障], [需要“无结构”的场景],
  )

=== 检测点

先区分两个概念：*特征*是代码长什么样，*检测点*是扫描器 / EDR 具体抓什么。特征不一定被检测，检测点一定对应某个具体检查。

- *系统 API 加载*：
  - 内存里是完整明文 PE，YARA 直接按字节匹配。
  - 文件本体就是静态 IOC，能被列举、哈希、上报。
  - 模块进 PEB 模块列表，可以直接检查相关信息合规与否。
  - Windows 的 Prefetch / ShimCache / Amcache 会记录它的执行历史。

- *手工映射*：
  - 页权限往往异常（RWX，或与 PE 头声明的权限不符）。
  - 可执行内存不属于任何已加载模块，Moneta / pe-sieve 扫描即中。
  - 内存里有 PE 头、但 PEB 模块列表里没有对应记录，像 ldrmodules 和 Moneta 这种内存扫描器可以直接查找这些情况，不一致就报 phantom image（幽灵二进制）。

- *RDI（ReflectiveLoader）*：
  - 除了手工映射的全部检测点，还多几个固定代码套路——回扫 `MZ` 找自身基址、PEB 遍历加 ROR hash 的自举序列，这些能被 YARA 规则直接匹配。

- *BOF*：
  - 没有 PE 头、也不在任何模块记录里，是“无主可执行内存”最纯粹的一种，比手工映射更显眼。

- *ShellCode*：
  - 无结构的可执行内存。
  - RWX 页或 RW→RX 翻转。
  - 线程起始地址不在任何模块内（Sysmon Event 8 能抓到）。
  - 栈回溯断链（EDR 做 stack walk 追调用链，返回地址不在模块里就失败）。

- *远程注入*：`OpenProcess → VirtualAllocEx → WriteProcessMemory → CreateRemoteThread` 四连击是最典型的行为 IOA，EDR 按调用序列告警。

=== 注意点

实现加载器时有几个容易踩的坑，后果和对应办法如下：

#table(
    columns: (auto, auto, auto),
    align: (center + horizon, center + horizon, center + horizon),
    table.header([注意点], [后果], [对策]),

    [手工映射漏了异常表 / TLS], [SEH 或 C++ 异常一触发就崩，且极难查], [`RtlAddFunctionTable` 注册异常表、显式执行 TLS 回调],
    [重定位类型处理不全], [改完地址执行到错误位置直接崩], [注意编译成相对跳转],
    [改了代码没刷指令缓存], [CPU 执行到旧指令], [`NtFlushInstructionCache` 刷新],
    [跨模块传 STL / `delete` 对方 `new` 的对象], [两边堆 / CRT 不一致导致崩溃], [谁创建谁销毁，缓冲区由调用方提供],
    [持锁时调插件], [插件回调重入，死锁], [锁内只改注册表，锁外才回调插件],
    [崩溃转储泄漏明文], [加密驻留白做], [崩溃处理里先加密再放行，或限制 WER 转储],
    [插件在进程内线程里崩了], [整个进程一起死], [高风险插件放独立进程；线程只解决不阻塞，不解决崩溃],
    [并发访问同一块加密内存], [一个解密一个执行就崩], [引用计数 + 空闲时统一加密],
    [直接卸载], [极有可能出现悬垂指针、线程回调残留], [热更新用"加载新版 + 失效旧注册项"，旧映像留到进程退出],
  )

== 通信方式

=== http

http 作为互联网最有名和常见的协议之一，自然会出现利用它的方式，Beacon 成为请求器，服务器作为 http 服务器。

但是如果直接传命令太愣了，所以一般使用 html，甚至可能是加密 html 传递命令，把命令藏在大量 html 代码中。

为了使 Beacon 与 Server 之间的通信流量看起来像正常数据，需要给操作员自定义流量的权限，例如：是否开启 SSL、自定义响应头、HOST、PORT、URI、证书、返回给 beacon 的 html内容等。

=== ws

websocket 作为全双工协议，是天然适合作为 C2 的协议。

=== dns

在 C2 中我们可以借助DNS协议将通信流量伪装成正常的 DNS 查询从而有效地规避安全防护软件的检测，这种技术被称为 DNS 隧道（DNS Tunneling）。

== 隐藏手段

=== 域前置

使用云函数/CDN 来隐藏实际地址。

=== Rookit

用户态的 Rookit 本质就是注入和 hook 和 unhook。

内核态就是直接从注册表取消掉相应进程和去掉 EDR 的眼睛。

== 加密手段

=== mTLS

就是客户端本身也要提供证书，双向证书保证。

=== 内存加密

 TODO
