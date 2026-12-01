#import "/typst/site.typ": template
#show: template.with(
  title: "Rust",
  description: "我已锈化",
  date: datetime(year: 2026, month: 10, day: 14),
  // modified: datetime(year: 2025, month: 1, day: 1),
  category: "language",
  lang: "zh",
)

= Rust

== TODO

动态大小类型和 Sized trait

== 文档和资源

Cargo: https://rustwiki.org/zh-CN/cargo/reference/index.html
Rust 文档：https://rustwiki.org/zh-CN/std/index.html
特殊符号速查表：https://rustwiki.org/zh-CN/book/appendix-02-operators.html

== 代码风格

代码风格：一律按照官方 fmt 工具风格即可。

命名规则：
- 目录名，文件名，模块名：蛇形命名法
- 函数名，方法名，宏：蛇形命名法
- 变量名，结构体字段，参数名：蛇形命名法
- 常量：全大写蛇形命名法
- 类型，Trait：大驼峰
- 生命周期参数：简短的小写名称

注意点：
- 变量名前面加上 `_`，会让编译器不警告未使用的变量。
- 缩写不用全大写，首字母大写即可，例如 UUID 应该写作 Uuid。
- 方法名最好表达语义和所有权。
- 当代码有可能以有害状态结束时，建议让代码 panic，在此之后的代码需要摆脱这种有害状态，而不是在每一步都检查这个问题。
- 对于 panic 和 错误处理最好的区分方式就是区分传递值是用户给的值，还是别人调用你的代码给的值。

== 项目管理

=== cargo、clippy

cargo：包管理器
clippy：linter
rls：lsp

如果 `$PATH` 中有类似 `cargo-something` 的可执行文件，就可以通过 `cargo something` 来像 Cargo 子命令一样运行它。像这样的自定义命令也可以运行 `cargo --list` 来展示出来。

=== 编译脚本

你可以在 build.rs 写个二进制程序，在编译你的 crate 前，Rust 会先编译它并且运行一遍。通常用这个去添加环境变量，处理 C 语言等等适合编译前干的事情。

你可以打印出各种语句，Cargo 会接受作为标准输入流处理，下面是一些使用范例：
```rust
// 设置环境变量
let now = std::time::SystemTime::now().duration_since(std::time::UNIX_EPOCH).unwrap().as_secs();
println!("cargo:rustc-env=BUILD_TIME={now}"); // 设置 BUILD_TIME 环境变量，主程序可以用 env! 去调用。

// 生成代码
let out = std::env::var("OUT_DIR").unwrap(); // Cargo 给的专属工作目录
let mut f = std::fs::File::create(format!("{out}/numbers.rs")).unwrap();
write!(f, "pub fn lucky() -> u32 {{ {} }}", 40 + 2).unwrap(); // 生成一段 Rust 代码
```

可以查看文档学习如何使用编译脚本，不多写。

=== 导入和导出 ABI 代码

Rust 与 C/C++ 甚至可以在代码内完成链接，你只需要在 unsafe 块中导入，因为 Rust 认为其他语言默认是 unsafe 的代码。

你可以用 `#[link_name = ""]` 来说明实际导入的函数签名。

Rust 的函数签名会像 C++ 一样修改名字来实现重载，你可以使用 `#[no_mangle]` 来抑制。

=== crate、package 和 workspace

crate 是一个二进制，crate root 是一个源文件，这是 Rust 项目的最基础单元。package 包含一个或多个 crate，不同的 package 放在不同文件中，组成了一个完整项目。工作项目根目录下是工作空间，它负责管理 package 的关系。它的 toml 不会有 `[package]`，而是有 `[workspace]`，需要在里面写明组成成员和依赖关系。

Cargo 遵循的一个约定：src/main.rs 就是一个与 package 同名的 bin crate 的 crate root。同样的，如果 package 目录中包含 src/lib.rs，则包带有与其同名的 lib crate，且 src/lib.rs 是 crate root。
通过将文件放在 src/bin 目录下，一个包可以拥有多个二进制 crate，因为每个 src/bin 下的文件都会被编译成一个独立的二进制 crate，但是只能有一个 lib crate。

通常的习惯是在 lib.rs 写好功能，main.rs 只是调用，main 函数责任应该限制在：
+ 使用参数值调用命令行解析逻辑
+ 设置任何其他的配置
+ 调用 lib.rs 中的 run 函数
+ 如果 run 返回错误，则处理这个错误

=== mod 和 use

在代码中使用 `mod 模块名 {}` 来定义模块，模块彼此之间会构成模块树，树的最顶层节点叫做 `crate`。

引入模块的 API 有以下关键字：使用 `::` 作为连接符，`super` 表示树的上一层，用 `self` 表示本层。

Rust 中默认所有项（函数、方法、结构体、枚举、模块和常量）都是私有的。父模块中的项不能使用子模块中的私有项，但是子模块中的项可以使用他们父模块中的项。可以通过 `pub` 暴露 API 乃至结构体的具体变量，但是 `pub` 的暴露是一层一层的，所以最里面一个的 API 需要路径上的所有东西都暴露出来，除了枚举成员默认公有。

我们可以用 `use` 把一个模块引入作用域，类似于 C++ 的 `using`。如果两个同名函数都被引入，调用时你需要声明父模块区分二者。使用 `use ... as` 可以取别名。用 `pub use` 可以将项引入作用域并同时使其可供其他代码引入自己的作用域，通常用来重导出方便其他人调用。

`use` 可以使用类似 bash 的星号扩展和花括号扩展。

=== 注释和文档

Rust 使用 `//` 来注释；使用 `///` 来记录文档，并且支持 markdown 语法；用 `//!` 介绍 crate 和 mod，会显示下级文档注释，通常写在 src/lib.rs 或者模块根文件。

文档注释可配合 `cargo doc` 一起使用显示成 WebUI，同时 test 可以把文档的示例也拿来测试！

一般来说，会有以下场景可能要介绍：
- Example：代码的使用范例
- Panics：这个函数可能会 panic! 的场景。并不希望程序崩溃的函数调用者应该确保他们不会在这些情况下调用此函数。
- Errors：如果这个函数返回 Result，此部分描述可能会出现何种错误以及什么情况会造成这些错误，这有助于调用者编写代码来采用不同的方式处理不同的错误。
- Safety：如果这个函数使用 unsafe 代码，这一部分应该会涉及到期望函数调用者支持的确保 unsafe 块中代码正常工作的不变条件（invariants）。

== 数据

=== 类型转化和别名

Rust 可以用 `type` 取别名，用法和 C++ 的 `using` 差不多

Rust 的转化有以下几种：
`as`: 基本类型截断强转，不报错
`From`/`Into`: 安全强制转化，不可能失败，需要实现 `impl From<A> for B { fn from(value: A) -> Self; }`，可调用 `from` 和 `into`
`TryFrom`/`TryInto`: 安全尝试转化，可能失败，需要实现 `impl TryFrom<A> for B { type Error = ...; fn try_from(value: A) -> Result<Self, Self::Error>; }`，可调用 `try_from` 和 `try_into`，如果某类型已实现 `From<A>`，标准库会自动提供 `TryFrom<A> (Error = Infallible)`
`FromStr`: 为 `&str` 的 `parse()` 方法实现的特质，方便从 `&str` 转化成指定类型，需要实现 `impl FromStr for B { type Err; fn from_str(s: &str) -> Result<Self, Self::Err>; }`
`AsRef`/`AsMut`: 标明泛型为 `AsRef<A>` 或者 `AsMut<A>` 即可转化引用为对应引用使用

=== 变量和常量

创建格式：
```rust
let x = 5;           // 创建不可变变量
let mut x = 5;       // 创建可变变量，同时重复使用 let 同名变量，遮蔽前面变量。mut T 和 T 的类型是一致的
const CONSTVAR = 5;  // 创建常量，只能设置为常量表达式，在任何作用域都可以声明
```

=== 所有权和引用

==== 所有权

所有权规则：
- Rust 中的每一个值都有一个作为其所有者的变量。
- 值在任一时刻有且只有一个所有者。
- 当所有者离开作用域，这个值将被丢弃。

也就是说 Rust 自动实现 RAII 这个原则，故而变量默认是移动，且堆上数据会随着离开作用域调用 `drop`。

如果需要深复制，则需要调用 `clone` 方法。如果是开销小的栈数据，默认是复制，`clone` 方法和传递赋值没有区别，这是因为 Rust 为这些类型实现了 `Copy trait`。

==== 引用

为了避免所有权反复移动的麻烦，Rust 实现了*引用*。`&` 允许你使用值但不转移所有权，等于一个安全指针。

同一时间在有一个可变引用的情况下不允许有其他引用，意思在作用域中只有完全不使用这个引用后，才可以使用其他引用。

我们可以通过类似于 `&s[0..4]` 的格式切片，这里的 range 写法可以少首、尾和两者。

Rust 在调用方法时自动解引用，这样就不需要 `->` 符号了。另外字段访问和索引也不需要。

==== 生命周期

Rust 还引入了引用生命周期的概念，主要为了进一步避免悬空引用的问题：也就是说除非引用对象生命周期在被引用对象的生命周期内，才可以通过编译。

假设下面代码没有 `'a`，我们无法确认返回值的生命周期是来自 x 和 y，还是来自于函数内部创建的 String 引用。Rust 的借用检查器没有这么智能，它只能分析函数内的生命周期。所以我们需要这样写：
```rust
fn longest<'a>(x: &'a str, y: &'a str) -> &'a str {
    if x.len() > y.len() {
        x
    } else {
        y
    }
}
```

有些生命周期关系比较常见，Rust 就实现了以下的省略规则：
+ 函数或者方法的参数被称为输入生命周期，每个是引用的参数都有自己独立的生命周期参数
+ 返回值的生命周期被称为输出生命周期，只有一个输入生命周期参数，那么它被赋予所有输出生命周期参数
+ 如果有多个输入生命周期参数并且其中一个是 `&self` 或 `&mut self`，那么所有输出生命周期赋予 `self` 的生命周期
+ 仍然无法确认明确的生命周期情况下，需要手动指明

关于生命周期还有几个注意点：
- Rust 会在返回值时，返回值的生命周期为生命周期更短的参数的同等生命周期
- 结构体也可以标注泛型生命周期，`impl` 也要添加相关生命周期
- `'static` 静态生命周期能够存活在整个程序当中，所有字符串字面量都是静态生命周期

==== 智能指针

智能指针是实现了 `Deref`/`DerefMut` 和 `Drop` trait 的类型。可以理解成 C++ 中的智能指针，本质和使用方式几乎一样。

`Deref` 允许智能指针结构体实例表现的像引用一样，这样就可以编写既用于引用、又用于智能指针的代码；`Drop` 允许我们自定义当智能指针离开作用域时运行的代码。

常用的智能指针：
- `Box<T>`: 用于在堆上分配值。通常用来处理递归类型，因为指针本身的大小是确认的。
- `Rc<T>`: 一个引用计数类型，其数据可以有多个所有者，避免了 `Box` 直接转移所有权的问题。并非并发安全。
- `Ref<T>` 和 `RefMut<T>`: 通过 `RefCell<T>` 访问和修改指向值，而不需要标记 mut，而且其借用也可以通过解引用来修改指向值。其内部通过 unsafe 代码实现功能，违反借用规则的冲突会在运行时发现。
- `Weak<T>`: 和 C++ 一致，`Rc` 和 `Ref` 很明显会出现循环引用的问题，所以 Rust 也实现了弱引用。它不能使用 `*` 来解引用，只能用 `upgrade()` 去处理` Option`，强制你去处理数据已死的问题，如果返回的是 `Some` 引用数量会直接 +1。

还有一个有用的借用枚举，目的是避免不必要的分配/克隆：函数可以返回借用数据，只有在确实需要修改时才克隆出一份拥有所有权的数据：
```rust
pub enum Cow<'a, B: ?Sized + ToOwned> {
     Borrowed(&'a B),
     Owned(<B as ToOwned>::Owned),
 }
```

=== 单类型

注意点：
- Rust 是类型后置语言。
- 在 Release 下编译整数不会出现溢出，而是默认改成回绕。可使用标准库中针对原始数字类型提供的 API 来处理溢出问题。

==== 整数

类型：`{u,i}{8,16,32,64,128}`、`usize`/`isize`

数字形式（下划线在任何进制都可以随意作为分隔符使用）：
十进制：`98_222`
十六进制：`0xff`
八进制：`0o77`
二进制：`0b1111_0000`
字节 (仅限于 u8)：`b'A'`

==== 浮点数

类型：`f32` 和 `f64`

==== 布尔值

类型：`true` 和 `false`

==== 字符类型

类型：`char`

说明：Rust 中字符类型是 4 个字节，表示一个 Unicode 标量值。其字面量需要*单引号*包裹。

==== `!`

称为 never type，可以转成任何类型，比如 `continue` 返回值就是 `!`，循环的返回值就是 `!`

=== 复合类型

注意点：
- 没有任何值的元组是一种特殊的类型，只有一个值，也写成 `()`。该类型被称为单元类型，该值被称为单元值。如果表达式不返回任何其他值，就隐式地返回单元值。

==== 元组

使用方式：
```rust
let tup : (i32, f64, u8) = (500, 6.4, 1); // 显示声明元组，绑定变量 tup 上
let (x, y, z) = tup;                      // 通过模式匹配解绑
let _x = tup.0;                           // 根据下标获取对应变量
```

==== 数组

使用方式：
```rust
let arr = [1, 2, 3, 4];              // 数组长度固定
let arr: [i32; 5] = [1, 2, 3, 4, 5]; // 显式声明
let arr = [3; 5];                    // 生成 5 个 3
let first = arr[0];                  // 获取数组指定元素
```

说明：Rust 的数组也是放在栈上。并且 Rust 会对运行时访问数组下标做检查，越界便会 panic

== 控制流

=== if

```rust
if condition1 {

} else if condition2 {

} else {

}

let a = if condition1 {5} else condition2 {6} // 可以看出由于表达式和语句的分离，有比较高的可玩性
```
=== loop

```rust
loop {
  'label: loop {
    loop {
      // break 和 continue 只会作用于最内部的循环，你可以通过标签（就是这段代码叫做 label 的地方）修改作用循环
      break 'label;
      if true { continue 'label; }
    }
  }
}

while condition {}
```

=== for

```rust
let arr = [1, 2, 3, 4, 5];
for a in arr {}
for i in (1..3) {} // 迭代器
```

=== 模式匹配

Rust 匹配模式：
- 通配模式：`_ =>`、`x =>`、`mut x =>`
- 字面量和常量模式：`5 =>`
- 元组模式：`(x, y, z) =>`、`(0, y) =>`、`(x, ..) =>`
- 结构体模式（包含枚举量和元组结构体）：`Some(x) =>`、`Point { x, .. } =>`
- 数组和切片模式：`[a, b, c] =>`、`[first, .., last] =>`、`[head, tail @ ..] =>`
- 引用模式：`&x =>`、`&mut x =>`

Rust 用 `_` 表示抛弃绑定的单个变量，用 `..` 表示抛弃剩余所有的变量，`..=` 两端表示范围，用 `|` 表示或，用 `变量名 @ 模式` 来让变量名绑定模式所覆盖内容，用 if 去在匹配成功后添加判断条件。

模式匹配的注意点：
- `match` 模式匹配是有穷的，而 `if let` 非有穷。
- 模式匹配是按照顺序的。
- 模式匹配也会发生所有权传递的
- match 所有分支必须返回相同类型。

```rust
match 变量 {
  模式 => 执行内容,
  ...,
}

// let 本身其实就是模式匹配，只不过是不可反驳的模式匹配，所以其可以解包。另外函数列表也是模式。
let 模式 = 表达式
fn foo((x, y): (i32, i32)) {}

// 可能失败，相等于 match 的语法糖
if let 模式 = 表达式 {
  执行内容;
} else if 条件 { // else if 可以混着

} else if let 模式 = 表达式 {

} else { // 类似与 _ =>

}

// 只要模式匹配就一直循环
while let 模式 = 表达式 {}
```

=== 错误处理

```rust
panic!("error!"); // 错误发生位置和错误信息，可以通过设置 RUST_BACKTRACE 获取栈调用链
```

```rust
// Rust 使用 Option<T> 和 Result<T, E> 两个枚举量作为错误处理的标准模型。这两个都被 use 进作用域了。
let f = File::open("hello.txt").unwrap(); // open 会返回一个 Result，unwrap 会在 Result 正常时返回 T，不正常时直接 panic
let f = File::open("hello.txt").expect("error!"); // 类似于 uwrap，只不过自己写错误信息
let f = File::open("hello.txt").unwrap_or_else(|| {
    println!("error");
}) // 等于自己处理错误
let f = File::open("hello.txt").unwrap_default(); // 如果实现了 Default trait 的 default 方法，出错就会使用该方法。

eprintln!("error"); // 输出到标准错误流

// ? 意味这执行结果是错误，它会把问号传给 From trait 的 from 方法，在函数会直接返回 from 方法的值，而 from 根据函数签名自动匹配
// 注意 main 默认返回 ()，也允许返回 Result<T, E>
fn read_username_from_file() -> Result<String, io::Error> {
  let mut s = String::new();
  File::open("hello.txt")?.read_to_string(&mut s)?;
  Ok(s)
}
```

=== 并发和并行

记录几个常用 API：
- `thread::spawn`: 创建一个闭包的新线程，可获取 `JoinHandle` 类型，闭包从其他线程获取值必须使用 `move`。
- `thread::scope`: 允许线程借用栈上数据而不需要 move
- `thread::sleep`: 线程休眠一段时间
- `thread_local!`: 为当前线程存储局部值
- `thread::current()`: 获取当前句柄
- `thread::park`/`thread::unpark`: 阻塞和恢复线程
- `thread::Builder`: 线程优先级和自定义，依赖平台
- `Builder::name`: 线程指定名称，便于调试
- `JoinHandle::join`: 等待该线程结束
- `mpsc::channel`: 返回 (tx, rx)，左边是发送端，右侧为接收端
- `Arc<T>` 是线程安全的 `Rc<T>`
- `Mutex<T>` 锁

`Send` trait 允许在线程间转移所有权。任何完全由 `Send` 的类型组成的类型也会自动被标记为 `Send`。几乎所有基本类型都是 `Send` 的，除了裸指针。所以使用 `Rc<T>` 时编译不通过，因为它没有实现。

`Sync` 的类型可以安全的在多个线程中拥有其值的引用。换一种方式来说，对于任意类型 `T`，如果 `&T` 是 `Send` 的话 `T` 就是 `Sync` 的，这意味着其引用就可以安全的发送到另一个线程。

== 函数

=== 形式
```rust
fn name(p1: t1, p2: t2) -> t3 {
  value
}
```

Rust 要求函数必须声明其所有参数类型，来保证几乎不用在代码其他地方声明任何类型。

Rust 中任何语句无法返回值，只有表达式可以。函数调用、宏定义和声明作用域的大括号都是表达式。

返回值末尾不携带分号，因为带上分号便是语句。

=== 闭包

```rust
let expensive_closure = |num| {
    num
};
```

本质就是 lambda，只是在函数式的语境下术语闭包。

规则：
- 参数：写在 | | 之间；多个参数用逗号分隔，如 |a, b|。
- 闭包体：写在 { } 中；只有一个表达式时可以省略大括号，例如 |num| num。
- 类型推断：不同于函数，Rust 认为这种内联代码不需要显式标注类型，当然你可以标注。泛型肯定要标注了。

一般来说为了实现惰性计算和缓存结果，并且为了精简代码，我们通常用闭包和结构体去实现，可是由于每一个闭包实例有其自己独有的匿名类型，我们需要使用 `Fn` 系列 trait 来约束闭包泛型：
```rust
struct Cacher<T>
    where T: Fn(u32) -> u32
{
    calculation: T,
    value: Option<u32>,
}
```

不止如此，既然是闭包，必然有捕获变量，你可以直接在闭包体中使用同名变量，分为三种获取方式：
- `Fn`: 获取不可变的借用值
- `FnMut`: 获取可变的借用值
- `FnOnce`: 获取所有权

所有闭包都实现了 `FnOnce`，那些并没有移动被捕获变量的所有权到闭包内的闭包也实现了 `FnMut` ，而不需要对被捕获的变量进行可变访问的闭包则也实现了 `Fn`。
如果你希望强制闭包获取其使用的环境值的所有权，可以在参数列表前使用 move 关键字。这个技巧在将闭包传递给新线程以便将数据移动到新线程中时最为实用。

=== 函数指针

```rust
fn do_twice(f: fn(i32) -> i32, arg: i32) -> i32 {
    f(arg) + f(arg)
}
```

可以看到 f 是一个函数类型形参，这被称为函数指针，它实现了三个闭包 trait，可以传递闭包，也可以直接传递 fn 函数。

一个只期望接受 fn 而不接受闭包的情况的例子是与不存在闭包的外部代码交互时，例如 C 语言的函数可以接受函数作为参数，但 C 语言没有闭包。

同样，可以返回闭包，但是由于闭包是 trait，所以必须用 Box 和 dyn 封装。

== 面向对象

=== 结构体和枚举量

```rust
// 声明方式
struct User {
  active: bool,
  name: String,
}

// 构造方式
let u = User {
  name: String::from("fuck"),
  active: true,
};

// 字段初始化简写语法
fn generate_user(active: bool, name: String) -> User {
  User {
    name,
    active,
  }
}

// 结构体更新语法
// 要考虑到被修改的变量和未修改的变量是否有实现 Copy trait
let user1 = User {
  email: String::from("someone@example.com"),
  username: String::from("someusername123"),
  active: true,
  sign_in_count: 1,
};

let user2 = User {
  email: String::from("another@example.com"),
  ..user1
};

// 元组结构体
struct Tuple(i32, i32, i32);

// 类单元结构体，通常用来专门实现某种 trait 而不需要存放变量使用
struct AlwaysEqual;

// 枚举
// 直接让多种类型直接绑定枚举量
enum Message {
    Quit,
    Move { x: i32, y: i32 },
    Write(String),
    ChangeColor(i32, i32, i32),
}
```

=== 方法

```rust
struct Rectangle {
    width: u32,
    height: u32,
}

// 给类加上方法
impl Rectangle {
// &self 是 self: &Self 的语法糖
    fn area(&self) -> u32 {
        self.width * self.height
    }
}
```

=== 特质

```rust
// 声明
trait Summary: Display { // 父 trait，意味这你必须先实现 Display
  type Item;
  fn next(&mut self) -> Option<Self::Item>; // 关联类型，作为实现者类型的占位类型
  fn summarize(&self) -> String;
  fn func(&self) -> String {
    String::from("abc")
  }
}

pub struct NewsArticle {}

// 实现
impl Summary for NewsArticle {
  type Item = u32;

  fn next(&mut self) -> Option<Self::Item> {}
  fn summarize(&self) -> String {
    ...
  }
}

// 调用
fn notify(item: impl Summary) {
    println!("Breaking news! {}", item.summarize());
}
// trait bound 语法糖
fn notify<T: Summary>(item: T) {
    println!("Breaking news! {}", item.summarize());
}
fn notify(item: impl Summary + Display){}
fn notify<T: Summary + Display>(item: T){}
fn some_function<T, U>(t: T, u: U) -> i32
    where T: Display + Clone,
          U: Clone + Debug
{}

// 返回，注意只能返回一种实现 trait 的类型
fn returns_summarizable(switch: bool) -> impl Summary {}
```

=== 特质对象

```rust
pub trait Draw {
    fn next(&mut self) -> Option<Self::Item>;
}

// 特质对象
pub struct Screen {
    pub components: Vec<Box<dyn Draw>>,
}
```

同泛型的区别在于它可以接受多个不同质的对象，在运行时替换，算是 Rust 风味的虚函数。

只有对象安全的 trait 才能作为 trait 对象，对象安全的定义为：
- 返回值类型不为 Self
- 方法没有任何泛型类型参数

=== 孤儿规则

一句话：孤儿规则禁止你写 `impl Display for Vec<String>`（trait 和类型都是外来的），那就用自己定义的包装类型把 Vec 包一层，在包装上实现。

先说孤儿规则为什么存在：如果允许任何 crate 给 `Vec` 实现 `Display`，你的项目引入两个 crate、各自都给 `Vec` 实现了 `Display` 时，编译器就不知道该用哪个。所以规则定为：trait 和类型至少有一个是当前 crate 定义的。

绕过的方式就是构造一个本地类型封装，下例：

```rust
struct Wrapper(Vec<String>);

impl fmt::Display for Wrapper {
    fn fmt(&self, f: &mut fmt::Formatter) -> fmt::Result {
        write!(f, "[{}]", self.0.join(", "))
    }
}

fn main() {
    let w = Wrapper(vec![String::from("hello"), String::from("world")]);
    println!("w = {}", w);
}
```

这个 Wrapper 是没有运行时性能消耗的，另外通过实现 `Deref` 可以让它使用内部类型所有方法。

这称为 newtype，通常为了类型安全和抽象使用它，这样可以限制直接调用某些使用通用类型的公用 API，以及隐藏内部泛型。

=== 默认类型参数和重载运算符

```rust
trait Add<RHS = Self> {   // 设置默认值为 Self
   type Output;
   fn add(self, rhs: RHS) -> Self::Output;
}

// 为 Point 重载 +
impl Add for Point {
    type Output = Point;

    fn add(self, other: Point) -> Point {
        Point {
            x: self.x + other.x,
            y: self.y + other.y,
        }
    }
}
```

== 泛型

泛型可以在任何直觉可以使用的地方的使用，语法和原理基本和 C++ 一样。

要说明一下如果要为泛型结构体实现方法，要类似 `impl<T>`，这样 Rust 就知道 Point 的尖括号中的类型是泛型而不是具体类型。否则只能为泛型中的具体某个类型写方法。

== 宏

使用 `macro_rules!` 的声明宏，和三种过程宏：
- 自定义 `#[derive]` 宏在结构体和枚举上指定通过 derive 属性添加的代码
- 类属性（Attribute-like）宏定义可用于任意项的自定义属性
- 类函数宏看起来像函数不过作用于作为参数传递的 token

宏相比函数有以下不同功能：
- 一个函数标签必须声明函数参数个数和类型。相比之下，宏能够接受不同数量的参数。
- 编译器展开
- 在一个文件里调用宏之前必须定义它，或将其引入作用域，而函数则可以在任何地方定义和调用。

=== 声明宏

这个后续要抛弃，略微了解即可，这里放个例子看看。

```rust
#[macro_export]             // 导出宏，否则无法被其他 crate 引入作用域
macro_rules! vec {
    ( $( $x:expr ),* ) => { // 模式 => 生成代码
        {
            let mut temp_vec = Vec::new();
            $( temp_vec.push($x); )* // 按匹配次数重复生成
            temp_vec
        }
    };
}
```

=== 过程宏

过程宏要求三点：
- 需要在 Cargo.toml 中添加 `[lib] proc-macro = true`，而且不能在宏定义包使用过程宏，因为要先生成代码。
- 输入输出都是 `proc_macro::TokenStream`（token 流）
- 入口用属性标注，区别只在于用哪个入口属性、以及调用形式不同

过程宏：
- 自定义 #[derive] 宏: `#[proc_macro_derive(名字)]`，被 `#[derive(名字)]` 调用，只能用于结构体和枚举
- 类属性宏：`#[proc_macro_attribute]`，被 `#[属性]` 调用，所有都可用
- 类函数宏：`#[proc_macro]`，被 `名字!(...)` 调用

一个例子：
```rust
extern crate proc_macro;

use crate::proc_macro::TokenStream;
use quote::quote;
use syn;

// 解析结构体
#[proc_macro_derive(HelloMacro)]
pub fn hello_macro_derive(input: TokenStream) -> TokenStream {
   // 将 Rust 代码解析为语法树以便进行操作
   let ast = syn::parse(input).unwrap();

   // 构建 trait 实现
   impl_hello_macro(&ast)
}

// 实现宏
fn impl_hello_macro(ast: &syn::DeriveInput) -> TokenStream {
   let name = &ast.ident;
   let gen = quote! {
       impl HelloMacro for #name {
           fn hello_macro() {
               println!("Hello, Macro! My name is {}!", stringify!(#name));
           }
       }
   };
   gen.into()
}
```

== 测试

test 示例代码：
```rust
#[cfg(test)] // 告诉 Rust 只在执行 cargo test 时才编译和运行测试代码，而在运行 cargo build 时不这么做。给单元测试用
mod tests{
  #[test] // 标明是测试函数
  #[ignore] // 正常测试是不会运行
  #[should_panic(expected = "...")] // 标明这个函数必须发生 panic，expected 表示需要的输出包含该字串的 panic
  fn test() {
    // 以下 assert 会把除了条件判断以外的条件传递给 format! 宏来输出信息
    assert!(true, "{}", ""); // 条件不为 true 便报错
    assert_eq!(left, right); // 左右不相等便报错
    assert_ne!(left, right); // 左右相等便报错
  }
}
```

`cargo test --help -- --help` 左侧命令传给 Cargo 本身，右侧传给测试二进制。

test 的注意点：
- test 默认是用线程并行运行，所以需要确保测试不能相互依赖，或依赖任何共享的状态，包括依赖共享的环境，比如当前工作目录或者环境变量。
- test 可以指定名字运行测试，或者指定部分名字子串来运行匹配子串的测试。
- test 允许测试私有函数。

用以下参数可以调整测试的运行方式：
- `--test-threads=1`: 控制测试线程数量
- `--show-output`: 打印测试时输出
- `--ignored`: 运行 ignored 测试

Rust 一般把单元测试写在一个文件里或者一个文件夹里，集成测试写在 tests 文件夹中，运行 `cargo test` 它会编译这个目录中的文件，并且把单个文件当成一个测试程序，如果有个共用的工具函数，建议放在 tests/common/mod.rs 中

Rust 经常在 lib.rs 中写主要功能，让 main.rs 调用库里功能。因为 main.rs 不能用导入库的方式直接调用 main.rs 里的函数

== unsafe

unsafe 是必要的，毕竟要用来系统开发。Rust 推荐把 unsafe 封装进安全抽象 API 中。

unsafe 可以干以下事情：
- 解引用裸指针：裸指针的类型为 `*type`，创建是安全的，但是必须在 `unsafe` 块中解引用。
- 不安全函数：`unsafe fn` 表示函数内部就是 `unsafe` 代码，只能在 `unsafe` 块中调用。
- 导出或者导入其他 ABI：`extern "C" {}`。
- 访问和修改可变静态变量：`static mut X = 0;`
- 实现不安全 trait
- 访问联合体字段

== 官方库

=== 迭代器

所有迭代器都实现了 Iterator trait，其核心定义是：
```rust
 pub trait Iterator {
     type Item;

     fn next(&mut self) -> Option<Self::Item>;
 }
```

可以见到需要实现 next 方法，Some 包裹内容，None 代表消费完毕。并且使用 mut，因为要不断更新迭代器本身状态。

iter 获取值的方式有三种：
- `iter()`: &T 只读借用
- `iter_mut()`: &mut T 可写借用
- `iter_into()`: T 获取所有权

利用迭代器，配合迭代器适配器，可以做到需要函数式写法，迭代器本身也是惰性求值的东西，不消费不使用。

`collect()` 收集迭代器转化成指定类型

=== `Vec<T>`

```rust
// 创建
let v = Vec::new();
let v = vec![1, 2, 3];

// 添加
v.push(1);

// 获取指定值
// 这里的 & 是对元素的引用，如果直接获取值，且类型未实现 Copy trait，会编译不通过，必须显式 clone
// 两种的区别在于一个越界会直接 panic，一个会返回一个 Option
let a = &v[0]
let a = v.get(0);
```

=== `String`

String 本质就是封装好的 Vec<u8>。

str 表示一个动态长度的 UTF-8 文本，&str 表示一个固定长度的 str 切片。

```rust
// 创建
String::new();
"hello".to_string();
String::from("hello");

// 修改
s.push_str("hhh");
s + "hhh";           // 获取所有权
format!("{}hhh", s); // 不获取所有权

// 获取特定值
// 由于索引需要 O1，并且对于 UTF-8 支持会导致索引的歧义，Rust 不支持 String 的索引语法
let hello = "Здравствуйте";
let s = &hello[0..4];
let s = &hello[0..1]; // panic，因为一个西里尔字母需要两个字节

// 遍历
// 获取单个 Unicode 字母
for c in "नमस्ते".chars() {
  println!("{}", c);
}
// 遍历单个原始字节
for b in "नमस्ते".byte() {
  println!("{}", b);
}
```

=== `HashMap<K, V>`

```rust
use std::collections::HashMap;

// 创建
let mut h = HashMap::new();

// 插入
h.insert(String::from("a"), 1);
h.insert(String::from("a"), 100); // 更新只需要覆盖即可
// 配合 vec
let name = vec![String::from("b"), String::from("c")];
let value = vec![2, 3];
let h: HashMap<_, _> = name.iter().zip(value.iter()).collect(); // 这里标注 HashMap 是必要的，因为 collect 可以构造出多个类型
h.entry(String::from("a")).or_insert(1); // 如果没有键，则插入值，如果存在返回该元素的可变引用

// 获取
let v = h.get(String::form("b")); // 返回 Option
```

=== 常用 trait

常用 trait 按实现方式可以分成两类：一类是可以用 `#[derive(...)]` 让编译器自动生成的，另一类一般需要手写。下面两张表分别按类别列出它们的用法和典型场景。

可以 derive 的 trait：
#table(
    columns: (auto, auto, auto),
    align: (center + horizon, left + horizon, left + horizon),
    table.header([trait], [提供的能力], [典型用途]),
    [`Clone`], [`.clone()` 显式克隆], [想复制一个值又不丢原值],
    [`Copy`], [赋值/传参隐式按位复制], [小类型（数字、bool）；要求所有字段 Copy 且无 Drop，必须先有 Clone],
    [`Debug`], [`{:?}` / `{:#?}` 格式化], [调试打印、测试断言],
    [`Default`],
    [`T::default()`],
    [默认配置；`..Default::default()` 结构体更新语法；枚举可用 `#[default]` 标记默认变体（1.62+）],

    [`PartialEq` / `Eq`], [`==`、`!=`], [相等比较；`Eq` 是标记 trait，表示自反等价],
    [`PartialOrd` / `Ord`], [`<`、`>`、`.sort()`、`.max()`], [排序、比较],
    [`Hash`], [计算哈希值], [`HashMap` / `HashSet` 的 key（需要 `Eq + Hash`）],
  )

一般手写的 trait：
#table(
    columns: (auto, auto, auto),
    align: (center + horizon, left + horizon, left + horizon),
    table.header([trait], [提供的能力], [备注]),
    [`Display`], [`{}` 用户友好输出], [实现后自动获得 `ToString`（blanket impl），`.to_string()` 免费],
    [`Debug`], [`{:?}` 格式化], [和 `Display` 分工：调试 vs 展示],
    [`Error`], [`std::error::Error`、错误链 `source()`], [配合 `Box<dyn Error>` 和 `?`],
    [运算符 trait],
    [`Add`、`Sub`、`Mul`、`Div`、`Neg`、`Index`、`IndexMut`、`AddAssign` 等],
    [让 `+`、`[]`、`+=` 作用于自定义类型],

    [`Write` / `Read`], [I/O 读写], [`std::io` 抽象],
    [`Send` / `Sync`], [能否跨线程转移 / 共享], [自动 trait，编译器自动推导],
  )
