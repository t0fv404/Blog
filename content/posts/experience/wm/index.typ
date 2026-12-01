#import "/typst/site.typ": template
#show: template.with(
  title: "crwm 和 tsbar 的实现",
  description: "我说 River 是最好的 wayland 合成器有没有懂的？",
  date: datetime(year: 2026, month: 10, day: 17),
  // modified: datetime(year: 2026, month: 9, day: 28),
  category: "从0到1的计算机之旅/wm",
)

= clrwm 和 cdbar 的实现

随着 rice 的深入，我逐步使用愈发极简主义的窗口管理器，现在我正在使用 #link("https://codeberg.org/river/river-classic")[river-classic] 作为我的窗口管理器。而当我了解到 #link("https://codeberg.org/river/river")[river] 被改成一个 wayland 合成器来降低写一个 wayland 窗口管理器的难度后，我的 rice 之魂开始熊熊燃烧。即使我的代码能力比较弱，但是考虑到现在 AI 的飞速发展，所以我打算自己写一个窗口管理器。

另外我发现一个生态的空缺：一个不依赖任何窗口管理器且拥有托盘的极简主义状态栏至今都没有，我只能使用 #link("https://github.com/Alexays/Waybar")[waybar] 这个内存占用高达 70 mb 的 suck 软件。既然都要写窗口管理器了，那么也写一个状态栏吧。

为了锻炼我的 Rust 能力，我打算让两个软件都用 Rust 写。我的目的是一个可以让用户通过配置脚本或者命令行自由配置当前布局而不是一个写死的窗口管理器，这和 river-classic 是非常像的想法，所以我称呼我的窗口管理器为 crwm（classical river window manager）；而状态栏应该是一个接受标准输入流，并且根据某种方式可以标记颜色，带有托盘的状态栏，我称呼其为 tsbar（tray status bar/t0fv404\'s bar）。

让我们开干吧！

== wayland 和 river 的工作原理

=== 事先准备

为了写一个 wm，首先要了解需要实现什么。对于协议我是没有任何了解的欲望的，也不想翻看 river 的代码，那么最好的方式就是直接查看 river 官方给出的 wm 例子 #link("https://codeberg.org/river/tinyrwm")[tinyrwm] 的代码。为了快速了解，我配合 AI 理解了 C 语言版本的代码。

首先需要明白，对于 river 来说，wm 实际上也只是一个 wayland 客户端，只不过是可以和它通信更多东西的客户端罢了，所以从 wayland 的角度上看 wm 和其他图形软件是一样的。那么首先就要做 wayland 图形界面要做的事情。

而作为 wayland 图形界面，自然就要依赖 libwayland 和 wayland 协议的 API，我发现基本会去使用两个头文件：一个是 `wayland-client-core.h`，一个是 `wayland-client-protocol.h`。前面的头文件是 libwayland 的核心导出函数，它不关心协议，只负责做基本任务；而另一个就是协议要求的基本通信方式。

=== 示例代码的逻辑

所有说明都通过注释的形式写在下面的 C 代码块中：
```c
// wl_list 是 Wayland 自带的双向循环链表。
// 收到 window/output/seat 事件，就插入在里面，方便通过 wl_list_for_each 遍历
struct WindowManager {
  struct wl_list outputs; // Output
  struct wl_list windows; // Window
  struct wl_list seats; // Seat
};

struct WindowManager wm;

// 链表通过 wl_list_init 初始化，避免空指针解引用。
static void wm_init(void) {
  wl_list_init(&wm.outputs);
  wl_list_init(&wm.windows);
  wl_list_init(&wm.seats);
}

struct river_window_manager_v1 *window_manager_v1;
struct river_xkb_bindings_v1 *xkb_bindings_v1;

// global 的回调函数
// global 消息会通知 name，interface，version 三个属性
static void handle_global(void *data, struct wl_registry *registry, uint32_t name,
  const char *interface, uint32_t version) {
  if (strcmp(interface, river_window_manager_v1_interface.name) == 0) {
    if (version >= 4) {
    // 需要通过 bind 获取客户端代理，客户端和服务端都会使用这个新 ID
     	window_manager_v1 = wl_registry_bind(registry, name, &river_window_manager_v1_interface, 4);
    }
  } else if (strcmp(interface, river_xkb_bindings_v1_interface.name) == 0) {
    xkb_bindings_v1 = wl_registry_bind(registry, name, &river_xkb_bindings_v1_interface, 1);
  }
}

// global_remove 的回调函数
// 因为相关资源 river 已经处理了，所以不需要我们去处理
static void handle_global_remove(void *data, struct wl_registry *registry, uint32_t name) {}

static const struct wl_registry_listener registry_listener = {
  .global = handle_global,
  .global_remove = handle_global_remove,
};

int main(void) {
  // 首先要连接 river，wl_display 代表客户端和合成器的连接。
  struct wl_display *display = wl_display_connect(NULL);
  if (display == NULL) {
    fprintf(stderr, "failed to connect to Wayland server\n");
    return 1;
  }

  // 取消 WAYLAND_DEBUG 变量，避免传递这个变量给 fork 的子进程，也就是被 wm 启动的应用。
  // 这个变量会让 libwayland 打印所有被调用的协议信息。
  // 而我们在连接后取消，就可以保证程序接受该变量而避免继续传递。
  unsetenv("WAYLAND_DEBUG");

  // 因为启动的子进程退出后，父进程如果 wati/waitpid 会导致阻塞，所以不能 wait。
  // 那么在 Unix-like 的系统上它们就会变成僵尸状态，等待父进程读取退出状态。
  // 而我们实际上不关心退出状态，那么可以在接受到信号直接忽视来让内核去回收。
  signal(SIGCHLD, SIG_IGN);

  // wl_display_get_registry 会 wl_display.get_registry 的请求，并且在本地创建一个代理。
  // registry 后服务器会发送一条条 global 消息，即代表每个全局对象，也就是合成器能提供的功能，比如实现的 wayland 协议。这个发送被称为“the initial burst of events”。
  // 除此之外，新的全局对象创建和全局对象销毁也会发送 global 和 global_remove 消息。
  struct wl_registry *registry = wl_display_get_registry(display);
  // 本地注册接受到 global 和 global_remove 如何处理的回调函数
  wl_registry_add_listener(registry, &registry_listener, NULL);
  // 接收到的 global 需要
  // roundtrip 本质是一个 libwayland 的封装函数，实际等于先发送 wl_display.sync，
  // sync 要求服务器在处理完我之前所有请求后发出 done 事件，以便客户端了解 global 全部发送完毕，
  // 然后循环调用 wl_display_dispatch 去分发消息，调用回调函数，
  // 最后接受到服务器的 wl_callback.done 返回。
  if (wl_display_roundtrip(display) < 0) {
    fprintf(stderr, "roundtrip failed\n");
    return 1;
  }

  // 确认协议是否已经绑定。
  if (window_manager_v1 == NULL || xkb_bindings_v1 == NULL) {
    fprintf(stderr,
    		"river_window_manager_v1 or river_xkb_bindings_v1 "
    		"not supported by the Wayland server\n");
    return 1;
  }

  // 初始化 wm 链表头
  wm_init();

  // 为 river 事件注册回调函数
  river_window_manager_v1_add_listener(window_manager_v1, &wm_listener, NULL);

  while (true) {
    if (wl_display_dispatch(display) < 0) {
  		fprintf(stderr, "dispatch failed\n");
  		return 1;
    }
  }
  return 0;
}
```

=== river 协议

====
