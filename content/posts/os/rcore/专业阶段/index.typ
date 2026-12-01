#import "/typst/site.typ": template
#show: template.with(
  title: "Rcore 专业阶段",
  description: "很不喜欢操作系统",
  date: datetime(year: 2026, month: 11, day: 12),
  // modified: datetime(year: 2025, month: 1, day: 1),
  category: "os",
  lang: "zh",
)

= Rcore 专业阶段

== ch1 应用程序与基本执行环境

=== 用户态执行环境

首先要搞清楚 rust 如何区分不同架构的二进制，一个 host 的例子：`x86_64-unknown-linux-gnu`，被分成了 x86_64 CPU 架构、unknown CPU 产商、linux 操作系统和 gnu 运行时库。

我们写操作系统，要使用 `#![no_std]` 和 `#![no_main]` 告诉编译器不使用标准库和标准的 start 语义项，用 `#[panic_handler]` 标记我们自己的 `panic` 函数。

然后写一个入口函数：
```rust
#[no_mangle]
extern "C" fn _start() {
    loop{};
}
```

入口函数不能返回，所以我们设置一个死循环，我们应该实现一个合法的退出函数，可以直接使用 `exit` 系统调用，就不多说了。

=== 裸机执行环境

==== RustSBI

前面实现了用户态的最小 rust 二进制，接下来是实现裸机二进制，也就是操作系统。

Rcore 的 bootloader 是 RustSBI，一个实现了 RISC-V SBI 规范的固件。它位于内核之下：开机时负责把内核拉起来，之后常驻后台当内核的“系统调用服务端”，也就是操作系统的操作系统（并不恰当，因为它只需要管理操作系统这个二进制）。

这是因为 RISC-V 特权架构分成了用户 U、操作系统 S、机器 M 三个特权等级。这是出于内核安全性和机器加电特殊情况考虑的等级分层。实际上所有主流架构都是存在比内核高一级的权限态，只不过处于简化一般讲内核态和用户态。

由于有这个抽象层，我们可以像 ecall 系统调用一样向 SBI ecall 特定操作码，像下面代码我们就可以实现关机：
```rust
fn sbi_call(which: usize, arg0: usize, arg1: usize, arg2: usize) -> usize {
 let mut ret;
  unsafe {
      core::arch::asm!(
          "ecall",
...

const SBI_SHUTDOWN: usize = 8;

pub fn shutdown() -> ! {
    sbi_call(SBI_SHUTDOWN, 0, 0, 0);
    panic!("It should shutdown!");
}

// os/src/main.rs
#[no_mangle]
extern "C" fn _start() {
    shutdown();
}
```

==== 链接脚本

除此之外，我还需要让 elf 满足 RustSBI 约定的入口函数地址，可以使用链接脚本来修改：
```
OUTPUT_ARCH(riscv)
ENTRY(_start)
BASE_ADDRESS = 0x80200000;

SECTIONS
{
    . = BASE_ADDRESS;
    skernel = .;

    stext = .;
    .text : {
        *(.text.entry)
        *(.text .text.*)
    }

    . = ALIGN(4K);
    etext = .;
    srodata = .;
    .rodata : {
        *(.rodata .rodata.*)
    }

    . = ALIGN(4K);
    erodata = .;
    sdata = .;
    .data : {
        *(.data .data.*)
    }

    . = ALIGN(4K);
    edata = .;
    .bss : {
        *(.bss.stack)
        sbss = .;
        *(.bss .bss.*)
    }

    . = ALIGN(4K);
    ebss = .;
    ekernel = .;

    /DISCARD/ : {
        *(.eh_frame)
    }
}
```

由于 qemu 的入口为 0x80000000，而 RustSBI 大概占用 2MB，所以其硬编码规定跳转到 0x80200000。

这个链接脚本下面的则是每个节的摆放关系，`.` 可以当成当前的卡标。先把 `.` 标记成首地址 `BASE_ADDRESS`，然后摆放 `.text` 段，`.text` 段中先放 `.text.entry` 这个段，再放其余代码段。

这样 `.` 就已经是代码段的结尾，可是 SV39 对于页的粒度是 4KB，所以我们要用 `ALIGN(4K)` 对齐到 4KB，这就是链接脚本的大概语法。

里面的符号，比如 `stext` 和 `etext` 标记了 `.text` 的首尾地址，链接器会在符号表放一个相应符号的。

使用 ` rustflags = ["-Clink-arg=-Tsrc/linker.ld", "-Cforce-frame-pointers=yes"]` 去使用链接脚本，并且强制保留栈指针，方便出问题回退函数查看。

==== 入口函数

```asm
# os/src/entry.asm
    .section .text.entry
    .globl _start
_start:
    la sp, boot_stack_top
    call rust_main

    .section .bss.stack
    .globl boot_stack
boot_stack:
    .space 4096 * 16
    .globl boot_stack_top
boot_stack_top:
```

```rust
// os/src/main.rs
#![no_std]
#![no_main]

mod lang_items;

core::arch::global_asm!(include_str!("entry.asm"));

fn clear_bss() {
    extern "C" {
        fn sbss();
        fn ebss();
    }
    (sbss as usize..ebss as usize).for_each(|a| {
        unsafe { (a as *mut u8).write_volatile(0) }
    });
}

#[no_mangle]
pub fn rust_main() -> ! {
    clear_bss();
    shutdown();
}
```

从 `.section .text.entry` 可以看到 `.text.entry` 就是入口函数，并且使用 `.globl _start` 导出 `_start` 函数。然后跳转到 `rust_main` 函数中，在 `rust_main` 中主动清空 `.bss` 段，随后关机。

== ch2 批处理系统

接下来是实现系统调用和批处理系统，目前 Rcore 是把用户程序直接编译在一起，然后把他们依次加载在 0x80400000 上。

=== 系统调用

所以这里要稍微注明一下 RISC-V 寄存器的情况了，上次了解还是在南大 PA，忘记了很多：RISC-V 寄存器编号从 `0~31`，表示为 `x0~x31`。其中 `x10~x17` 对应 `a0~a7`，`x1`：对应 `ra`。

`syscall` 可以写成：
```rust
fn syscall(id: usize, args: [usize; 3]) -> isize {
   let mut ret: isize;
   unsafe {
       core::arch::asm!(
           "ecall",
           inlateout("x10") args[0] => ret,
           in("x11") args[1],
           in("x12") args[2],
           in("x17") id
       );
   }
   ret
}
```

然后对系统调用依次封装就行了。

=== 加载应用

Rcore 的做法是把这些 elf 掐头去尾放入 .data 段，通过 make 自动创建一个 asm 文件，来加载相应的用户数量和开头。

这块先跳过，我们只需要知道这个管理者的结构体是这个就行了：
```rust
struct AppManager {
    num_app: usize,
    current_app: usize,
    app_start: [usize; MAX_APP_NUM + 1],
}

// 全局构造，lazy_static 代表这个全局变量第一次被使用才会初始化
lazy_static! {
    static ref APP_MANAGER: UPSafeCell<AppManager> = unsafe {
        UPSafeCell::new({
            extern "C" {
                fn _num_app();
            }
            let num_app_ptr = _num_app as usize as *const usize;
            let num_app = num_app_ptr.read_volatile();
            let mut app_start: [usize; MAX_APP_NUM + 1] = [0; MAX_APP_NUM + 1];
            let app_start_raw: &[usize] =
                core::slice::from_raw_parts(num_app_ptr.add(1), num_app + 1);
            app_start[..=num_app].copy_from_slice(app_start_raw);
            AppManager {
                num_app,
                current_app: 0,
                app_start,
            }
        })
    };
}

// AppManager 的附加函数
unsafe fn load_app(&self, app_id: usize) {
    if app_id >= self.num_app {
        panic!("All applications completed!");
    }
    info!("[kernel] Loading app_{}", app_id);
    // clear icache
    core::arch::asm!("fence.i");
    // clear app area
    core::slice::from_raw_parts_mut(APP_BASE_ADDRESS as *mut u8, APP_SIZE_LIMIT).fill(0);
    let app_src = core::slice::from_raw_parts(
        self.app_start[app_id] as *const u8,
        self.app_start[app_id + 1] - self.app_start[app_id],
    );
    let app_dst = core::slice::from_raw_parts_mut(APP_BASE_ADDRESS as *mut u8, app_src.len());
    app_dst.copy_from_slice(app_src);
}
```

主要看 `load_app`，首先由于要修改 CPU 取值部分的内容，我们需要清空 i-cache。然后清空相应位置，并且复制 elf。

=== 批处理

批处理主要要处理一下内容：
+ 启动应用程序时，需要初始化应用程序的用户态上下文，并能切换到用户态执行应用程序；
+ 应用程序发起系统调用后，需要切换到批处理操作系统中进行处理；
+ 应用程序执行出错时，批处理操作系统要杀死该应用并加载运行下一个应用；
+ 应用程序执行结束时，批处理操作系统要加载运行下一个应用。

可以看出这些都涉及特权级切换，首要的就是学习 RISC-V 的 S 特权级 Trap 规范，详情看手册。

里面值得注意的是换栈，最开始的 `.bss.entry` 并不是我们的内核栈，只是用来给 entry 使用的栈（所以其实可以直接让 entry 作为操作系统 main 函数入口的）。

那么我们肯定会有一个内核栈和用户栈，换栈只需要切换 sp 就行了，这个 RISC-V 机器会处理的，因为 csr 存放内核栈顶的位置。

== ch3 多道程序和分时多任务系统

现在改成了加载多个程序在不同的地址上，来实现分时多任务。要明确每一个程序都有它自己的内核栈。

=== 任务切换

首要的是任务切换，一个程序实际上有四个状态：未初始化、准备执行、正在执行和退出。

Rcore 实现了一个 switch 汇编，它接受两个参数：当前任务和下一个任务的内核栈上下文的地址。并且通过把这个汇编封装成函数，让编译器帮我们把 t0-t7、a0-a7 都插入在对应用户程序的内核栈上，switch 只需要管 sp、ra 和 a0-a7。

然后切换成对应内核栈和上下文，ret 到另一个任务的 `run_next_task` 函数，一个用来寻找下一个任务的函数。

=== lab1：实现 trace

通过上下文实现一个 trace_map 数组来解决问题。

== ch4 地址空间

=== 页表结构

qemu 给了足够多的地址，我们可以把内核之外的地址拿取部分作为操作系统的内存来使用。

一个最简单的想法是，设置一个分配器，用一个范围规定尚未分配的内存，以及一个栈来存放回收回来的页。

为了实现 RISC-V 规定的 39 页表功能，我们需要创建一个页结构，因为每个页表都要占据一个物理页。一个页结构，应该包含一个 PPN 和一个用来自动 drop 的类型方便我们丢弃时直接把页放回分配器。

另外需要说明一个页表项的结构为 10 位保留位 | 44 位物理页号 PPN | 2 位 RSW | 8 位标志位，总共 64 位，8 字节。一个页能存放 512 个表项。

=== 内核地址空间

由于切换成 39 页表模式，会导致内核访问地址时都被 CPU 当成 VA，而内核的地址默认是确认，并且为了能够直接访问应用的内存，我们需要在内核初始化的时候给使用的 qemu 内存直接映射会对应的地址，这样转化后也是一样的。

在此基础上，我们可以把部分物理页再次映射到高位虚拟地址，比如内核栈，并且在每个内核栈专门空出一个页用作保护避免覆写它人内核栈中。因为这样方便设置保护页和设置权限。

内核地址最高位需要设置一个跳板代码，因为执行切换页表代码的时候，由于 pc 取值也是虚拟地址，可能导致内核映射的代码位置和应用映射的代码位置不一致导致 pc 指向错误指令。所以这块切换的代码，应该在应用和内核设置成同一个地方，我们称之为跳板。

satp 结构为 4 位 mode | 16 位 ASID | 44 位 PPN，在切换时把模式和根页表 PPN 分配上去。

=== 应用地址空间

由于 asid 不一致，我们可以给各个程序分配统一的虚拟内存布局，所以 rCore 写了统一的链接脚本来编译二进制，并且把 BASE_ADDRESS 设为 0x0。

同时 rCore 也给每个应用内存布局高位放置了跳板和 trap 时的上下文。之所以在用户栈存放，是因为在隔离的情况下，我们无法在不破坏任何寄存器下切换到内核栈上。

=== lab2：实现 munmap 和 mmap

难度不大，不多介绍。

== ch5 进程及进程管理

主要在于添加了 fork 和 exec 这两个系统调用，以及依次为基础通过不断 fork 和 exec 以及使用 getchar 去获取输入实现了 user shell。

为此抽象出了 Pid 分配器，和前面的内存页分配器一样的实现机制。然后用抽象出了 kernel stack 分配器，用于分配内核栈位置，进而解绑了 Pid 和 kernel stack 的关系。

在 TCB 中添加了互斥锁来包裹可变部分，添加了父子进程关系。更关键的是把处理器资源和任务管理器彼此分开了。

接着就是 fork 和 exec 的具体细节，我想不用多说，本质就是复制和替换。

=== lab3：实现 spawn 和 stride 调度算法

首先是要又一次实现 get_time 和 mmap 函数。然后学习 stride 算法，并且实现，没什么好讲的。

== ch6 文件与文件描述符

=== os 封装

rCore 模仿 UNIX 的文件即一切的设计哲学，设计了统一的 File trait 和文件描述符。并且让标准输入和标准输出改成实现了 File trait 的类型，当然实际还是通过 SBI 去获取输入和输出。

文件的抽象后便是文件系统的接口，封装 open 和 close 两个系统调用，会让 easyfs 的 ROOT_INODE 去寻找对应文件名，如果没有则创建一个，返回一个 os 封装的 inode。

=== easyfs 底层

easyfs 的层块为 块设备驱动 -> 块设备接口 -> 块 -> 存储格式 -> 快管理器与 inode

块设备接口实际上就是块设备的抽象接口，需要由调用者实现它，实际上就等于写驱动了。easyfs 用 BlockDeive 作为 trait。

为了加速 IO，内存可以作为磁盘的缓存，也方便我们写入写出，这就是我们直接操作的块，也称为块缓存。在内存中除了内容之外只需要保存 block id 和设备名，以及是否被修改即可。

由于块缓存必然不能无限增大，我们要添加一个 manager，在 easyfs 中使用 queue 管理，遇到填满的情况，则找一个强引用状态为 1 的块替换。

=== easyfs 块关系

第一个块，称为超级块，存放魔术头，总块数，索引节点位图块数，索引节点块数，数据块位图块数，数据块块数。每个块大小为 4096 bit。

位图不多介绍，先看看索引节点。一个索引节点包含直接映射，一级间接映射和二级间接映射，类似于 ext4 的结构。一个 DiskInode 大小为 128 字节，一个块刚好容纳 4 个 DiskInode。

一个文件夹则有 32 字节，一同放在一个目录块中。

== ch8 并发

目前就是线程化，并发化，并且引入了锁，信号量，等待信号这三个并发语义，分别为互斥和同步解决问题。在进程上添加三个列表来存放相关线程。
