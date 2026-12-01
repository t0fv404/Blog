#import "/typst/site.typ": template
#import "@preview/tablem:0.3.0": *
#show: template.with(
  title: "回归 Arch",
  description: "错误的，systemd 是对的。",
  date: datetime(year: 2026, month: 9, day: 22),
  modified: datetime(year: 2026, month: 9, day: 28),
  category: "environment/distro",
  lang: "zh",
)

= 回归 Arch

我还是回到 Arch 了，因为我的 t480s 烧不了固件，不知道为什么，也许哪天我再试试。

总之为了打游戏和迅速开发，我很快地恢复了 Arch Linux。

总而言之还是记录一点需要的内容吧。

== 安装 Arch

推荐文章：
- Arch：https://github.com/SHORiN-KiWATA/Shorin-ArchLinux-Guide
- SecureBoot+TPM+Cryption：https://heylyle.com/posts/arch-secure-boot-fde-tpm2

== 注意

=== bash
需要修改 .bashrc .bash_profile .bash_logout 位置为 XDG_CONFIG_HOME/bash，那么就需要给系统默认的配置文件修改。

在 /etc/profile.d 添加脚本，里面添加命令：
```bash
# Only load this user's profile file in Bash, not sh/POSIX mode.
if test "$BASH" &&\
   test "$PS1" &&\
   test -z "$POSIXLY_CORRECT" &&\
   test "${0#-}" != sh &&\
   test -r /etc/bash.bashrc
then
    . "$HOME/.config/bash/profile"
fi
```
给 /etc/bash.bashrc 添加 `[[ -f $HOME/.config/bash/bashrc ]] &&  . $HOME/.config/bash/bashrc`
给 /etc/bash.bash_logout 添加 `[[ -f $HOME/.config/bash/logout ]] && . $HOME/.config/bash/logout`

=== systemd

开启 fstrim，plocate，gammastep

=== tlp 配置

移动 tlp 配置

=== nvidia 模块

```conf
options nvidia NVreg_EnableS0ixPowerManagement=1
```

开启 nvidia-powerd 和 nvidia 的休眠恢复服务。

== 推荐软件

#tablem[
  |    软件功能    |                           软件                            |
  | :------------: | :-------------------------------------------------------: |
  |     Agent      |                           pi                              |
  |    配色管理    |                         wallust                           |
  |   窗口合成器   |                          river                            |
  |   窗口管理器   |                          clrwm                            |
  |     状态栏     |                          tsbar                            |
  |   终端模拟器   |                           foot                            |
  |   终端分离器   |                          abduco                           |
  |   终端复用器   |                           dvtm                            |
  | 脚本默认 Shell |                           dash                            |
  |   登录 Shell   |                           bash                            |
  |   显示器输出   |      kanshi wlr-randr wl-mirror brightnessctl gammastep   |
  |      背景      |                          swaybg                           |
  |      锁屏      |      swayidle swaylock wayland-pipewire-idle-inhibit      |
  |    按键映射    |                            wev                            |
  |   应用启动器   |                          bemenu                           |
  |     粘贴板     |                   cliphist wl-clipboard                   |
  |      截图      |                        grim slurp                         |
  |   消息监听器   |                      libnotify mako                       |
  |   文本编辑器   |                           vis                             |
  |   密码管理器   |         pass pass-{import,otp,update} passbemenu          |
  |     输入法     |                     fcitx5 rime 万象                      |
  |    光标主题    |                        ani2xcursor                        |
  |   文件管理器   |                    fzf、exa、bat、fd                      |
  |     浏览器     |                        qutebrowser                        |
  |    办公套件    |                         libreoffce                        |
  | 本地媒体播放器 |                            mpv                            |
  |  电子书阅读器  |                          zathura                          |//
  |      邮箱      |                          neomutt                          |//
  |   Rss 浏览器   |                         newsboat                          |//
  |     下载器     |                  wegt curl ariac2 yt-dlp                  |
  |    文件分享    |          rsync samba android-file-transfer qrtool         |
  |    终端软件    | tealdeer zoxide fzf bat jq fd imagemagick git jj fastfetch btop hex typst |
]
