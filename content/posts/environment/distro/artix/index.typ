#import "/typst/site.typ": template
#import "@preview/tablem:0.3.0": *
#show: template.with(
  title: "Artix Linux 几日游",
  description: "不要再折腾 Linux 了，是时候转向更权威的 BSD 了。",
  date: datetime(year: 2026, month: 8, day: 29),
  // modified: datetime(year: 2025, month: 1, day: 1),
  category: "environment/distro",
  lang: "zh",
)

= Artix Linux 几日游

作为一个第一次深度使用 Linux 就直接配置 Arch+Niri#footnote[那时 Niri 还没火] 的人，我已经几乎魔怔了。经历了 Arch -> Gentoo -> PopOs -> Void 这些小众发行版和我本人的强迫症的折磨下，我的系统洁癖被治好了#footnote[并没有，不然为什么我现在想去用 BSD 了]，居然已经能接受 elogind 了。

在接受 elogind 后，为了比较小的系统占用和比较广泛的软件包支持，我决定使用 Artix 这个系统。但是我真没想到，这个系统能这么丑陋，因为它为了支持 Arch 的生态，必然是各种 patch 横飞，Arch 本来打包就丑了，这些更丑了，而且我也厌倦了写各种乱七八糟 init 的脚本。所以我最终还是打算使用 BSD 了，当然这是另一篇文章的故事，现在是时候把我的完整安装经验记录一下，不然就白白搞了。

== 注意点

进入 ISO 前，注意在 UEFI 开启安全模式的设置模式，方便直接签名。

== 分配文件系统

```sh
# 获取安装基本配置
DISK=/dev/sda
EFISIZE=1GiB
SUBSTR=""
CRYPT=crypt
SWAPSIZE=4G

# 先修改 mirrorlist
vi /etc/pacman.d/mirrorlist
pacman -Sy artix-keyring gptfdisk parted

# 格式化
wipefs -af $DISK
dd if=/dev/zero of=$DISK bs=1M status=progress oflag=direct
sync
sgdisk --zap-all --clear $DISK # 创建分区表
partprobe $DISK # 写入分区表

# 创建分区
sgdisk -n 0:0:+$EFISIZE -t 0:ef00 -c 0:esp $DISK
sgdisk -n 0:0:0 -t 0:8309 -c 0:luks $DISK

# 建立文件系统
mkfs.vfat -n ESP $DISK${SUBSTR}1
cryptsetup luksFormat $DISK${SUBSTR}2
cryptsetup open $DISK${SUBSTR}2 $CRYPT
mkfs.xfs -L ROOT /dev/mapper/$CRYPT

# 挂载
mount /dev/mapper/$CRYPT /mnt
mount -m $DISK${SUBSTR}1 /mnt/boot/efi

# 建立 swapfile
mkswap -U clear --size $SWAPSIZE --file /mnt/swapfile
swapon /mnt/swapfile

# 下载基本系统
basestrap /mnt base base-devel runit elogind-runit polkit xfsprogs linux-zen linux-zen-headers linux-firmware amd-ucode bash-completion man

# 写入 fstab，并且修改
fstabgen -U /mnt >> /mnt/etc/fstab
sed -i -e '/vfat/s/fmask=[0-9]*/fmask=0137/;s/dmask=[0-9]*/dmask=0027/' -e '/swap/s/,discard//;s/defaults\b/defaults,discard/' /mnt/etc/fstab

artix-chroot /mnt
```

== 不写回的 zswap
通过设置 cgroup 从而让 zswap 无法写到 swap 中，既有 zram 的效果，又能休眠，一举两得。
```sh
mkdir etc/sysctl.d
echo "vm.swappiness = 1" > etc/sysctl.d/99-swappiness.conf

cat >> /etc/runit/1 <<EOF

if [ -w /sys/fs/cgroup/memory.zswap.writeback ]; then
    echo 0 > /sys/fs/cgroup/memory.zswap.writeback
fi

status "Boot tasks complete"
EOF
```

== 配置 UKI
修改 `/etc/mkinitcpio.d/linux-zen.preset`，开启所有 uki 选项#footnote[注意，不建议开启 fallback，或者你可以根据自己需求修改 fallabck选项，fallback 由于去除了 autodetect hook 导致塞入了大量模块，文件大小可以膨胀到 300 MB 以上]，关闭原本选项：
```sh
# mkinitcpio preset file for the 'linux-zen' package

ALL_config="/etc/mkinitcpio.conf"
ALL_kver="/boot/vmlinuz-linux-zen"
#ALL_kerneldest="/boot/vmlinuz-linux-zen"

PRESETS=('default')
#PRESETS=('default' 'fallback')

#default_config="/etc/mkinitcpio.conf"
#default_image="/boot/initramfs-linux-zen.img"
default_uki="/efi/EFI/Linux/arch-linux-zen.efi"
#default_options="--splash /usr/share/systemd/bootctl/splash-arch.bmp"

#fallback_config="/etc/mkinitcpio.conf"
#fallback_image="/boot/initramfs-linux-zen-fallback.img"
#fallback_uki="/efi/EFI/Linux/arch-linux-zen-fallback.efi"
#fallback_options="-S autodetect"
```

修改 `/etc/mkinitcpio.conf` 的 hooks#footnote[config 相关含义可以查看 #link("https://wiki.archlinuxcn.org/wiki/Mkinitcpio#%E9%85%8D%E7%BD%AE")[archlinuxcn wiki]]：
```sh
HOOKS=(base udev autodetect microcode modconf kms keyboard keymap consolefont block encrypt resume filesystems fsck) # 在 block 后面添加了 encrypt resume
```

修改 `/etc/kernel/cmdline`#footnote[crypt 相关参数请查看 #link("https://wiki.archlinux.org.cn/title/Dm-crypt/System_configuration#cryptdevice")[wiki]，resume 相关参数看#link("https://wiki.archlinuxcn.org/wiki/%E7%94%B5%E6%BA%90%E7%AE%A1%E7%90%86/%E6%8C%82%E8%B5%B7%E4%B8%8E%E4%BC%91%E7%9C%A0#%E4%BC%91%E7%9C%A0")[这篇 wiki 文章]]，*注意修改加密块设备路径*：
```sh
mkdir /etc/kernel
touch /etc/kernel/cmdline
DISK=/dev/sda
SUBSTR=""
CRYPT=crypt
echo "cryptdevice=UUID=$(blkid -s UUID -o value $DISK${SUBSTR}2):${CRYPT}:allow-discards root=/dev/mapper/${CRYPT} resume=/dev/mapper/${CRYPT} resume_offset=$(filefrag -v /swapfile | awk '$1=="0:" {print substr($4, 1, length($4)-2)}') hibernate.compressor=lz4 rw loglevel=3 nowatchdog modprobe.blacklist=sp5100_tco/iTCO_wdt" > /etc/kernel/cmdline
```

安装必备工具，构建 UKI，*注意修改设备名，应该同 `$DISK` 相同*：
```sh
DISK=/dev/sda
mkdir -p /boot/efi/EFI/Linux/
pacman -S cryptsetup efibootmgr egummiboot sbctl
sbctl status # 确认 Setup Mode 开启
sbctl create-keys
sbctl enroll-keys -m # 注意看 archlinux wiki 相关介绍，有些设备需要加上 -f 选项
mkinitcpio -P
efibootmgr -c -d $DISK -p 1 -L "Artix Linux" -l "EFI/Linux/arch-linux-zen.efi"
```

== 基本环境配置
```sh
USER=user
DEVICE=artix

# 时间
ln -sf /usr/share/zoneinfo/Asia/Shanghai /etc/localtime
hwclock --systohc
sed -i 's/^# *\(en_US.UTF-8 UTF-8\)/\1/; s/^# *\(zh_CN.UTF-8 UTF-8\)/\1/' /etc/locale.gen
locale-gen

# 密码和普通用户
passwd
useradd -mG wheel seat video audio $USER
passwd $USER

# 设备名
echo $DEVICE > /etc/hostname
echo "127.0.1.1        $DEVICE.localdomain  $DEVICE" >> /etc/hosts

# 网络
pacman -S dhcpcd-runit iwd-runit
ln -s /etc/runit/sv/{elogind,iwd,dhcpcd} /etc/runit/runsvdir/default/

# 全局变量
helix /etc/pacman.conf
echo "EDITOR=helix" >> /etc/environment
```

后续卸载硬盘重启。

== 重启后环境配置
=== 安装 Arch 官方源和社区源
```sh
sed -i -e 's/^#Color$/Color/' \
       -e 's/^#UseSyslog$/UseSyslog/' \
       -e 's/^ParallelDownloads = 5$/ParallelDownloads = 8/' \
       -e '/^#\[lib32\][[:space:]]*$/,/^#Include = \/etc\/pacman.d\/mirrorlist[[:space:]]*$/s/^#//' \
    /etc/pacman.conf

cat >> /etc/pacman.conf <<'EOF'

[archlinuxcn]
Server = https://mirrors.ustc.edu.cn/archlinuxcn/$arch
Server = https://mirrors.tuna.tsinghua.edu.cn/archlinuxcn/$arch
EOF
pacman-key --init
pacman-key --populate artix
pacman -Sy --noconfirm artix-archlinux-support
pacman -S --noconfirm archlinuxcn-keyring
pacman -S --noconfirm paru
cat >> /etc/pacman.conf <<'EOF'

[extra]
Include = /etc/pacman.d/mirrorlist-arch
EOF
pacman -Sy
```

=== 使用 opendoas
```sh
USER=user
pacman -S opendoas
chown -c root:root /etc/doas.conf
chmod -c 0400 /etc/doas.conf
cat > /etc/doas.conf <<EOF
# wheel group members can do all things with their password
permit persist :wheel
EOF
sed -i 's/^# *\(%wheel ALL=(ALL:ALL) NOPASSWD: ALL\)/\1/' /etc/sudoers
su - $USER

paru -S doas-sudo-shim-git # 注意移除 sudo 默认选项是 N
exit

rm /etc/sudoers.pacsave
```

=== 安装驱动和基础软件
```sh
# nvidia
pacman -S nvidia-open-dkms nvidia-utils lib32-nvidia-utils
# amd vulkan
pacman -S mesa lib32-mesa xf86-video-amdgpu vulkan-radeon lib32-vulkan-radeon
# nvidia 视频硬解码
pacman -S libva-nvidia-driver
# 重启看看效果
reboot
pacman -S libva-utils
vainfo
# 多显卡可以指定先看查看情况
LIBVA_DRIVER_NAME=nvidia vainfo
# 添加 nvidia 显卡管理
cat > /etc/runit/sv/nvidia-powerd/run <<EOF
#!/bin/sh
exec nvidia-powerd 2>&1
EOF
chmod -c 0755 /etc/runit/sv/nvidia-powerd/run
# 安装音频。会携带一个 artix-pipewire-launcher 脚本，已经包含正确启动 pipewire 的方式了，可以用来参考
pacman -S --needed sof-firmware alsa-ucm-conf alsa-firmware pipewire pipewire-pulse wireplumber pipewire-alsa pipewire-jack
# 安装软件
pacman -S openssh-runit chrony-runit tlp-runit nftables-runit fcron-runit bluez-runit socklog plocate firejail dash
ln -s /etc/runit/sv/{sshd, chrony, tlp, nftables, fcron, bluetoothd, klog, socklog, nvidia-powerd} /etc/runit/runsvdir/default/
```

== 软件设置
=== fcron
使用 `fcrontab -e` 添加 cron 任务：
```tab
# 每累计运行 1 周做一次 TRIM
@nice(19) 1w /usr/bin/fstrim /

# 每累计运行 1 月整理所有已挂载的 XFS 块设备
@nice(19),lavg5(2) 1m findmnt -t xfs -n -o SOURCE | xargs -r /usr/sbin/xfs_fsr

# 每累计运行 1 天更新一次 locate 数据库
@nice(19) 1d /usr/bin/updatedb
```

=== acpid
如果不像我这样安装 elogind，而是用 acpid，可以参考一下我以前在 thinkpad t480s 上为 voidlinux 写的配置：
```sh
#!/bin/sh

step_backlight() {
    for backlight in /sys/class/backlight/*/; do
        [ -d "$backlight" ] || continue
        step=$(( $(cat "$backlight/max_brightness") / 20 ))
        [ "$step" -gt "1" ] || step=1 #fallback if gradation is too low
        printf '%s' "$(( $(cat "$backlight/brightness") $1 step ))" >"$backlight/brightness"
    done
}

is_charge() {
    if [ "$(cat /sys/class/power_supply/AC/online 2>/dev/null)" = "1" ]; then
        return 1
    else
        return 0
    fi
}

minspeed="/sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_min_freq"
maxspeed="/sys/devices/system/cpu/cpu0/cpufreq/cpuinfo_max_freq"
setspeed="/sys/devices/system/cpu/cpu0/cpufreq/scaling_setspeed"


case "$1" in
    button/power)
        case "$2" in
            PBTN|PWRF)
                logger "PowerButton pressed: $2, shutting down..."
                ZZZ
                ;;
            *)  logger "ACPI action undefined: $2" ;;
        esac
        ;;
    button/sleep)
        case "$2" in
            SBTN|SLPB)
                # suspend-to-ram
                logger "Sleep Button pressed: $2, suspending..."
                zzz
                ;;
            *)  logger "ACPI action undefined: $2" ;;
        esac
        ;;
    ac_adapter)
        case "$2" in
            AC|ACAD|ADP0)
                case "$4" in
                    00000000)
                        cat "$minspeed" >"$setspeed"
                        #/etc/laptop-mode/laptop-mode start
                    ;;
                    00000001)
                        cat "$maxspeed" >"$setspeed"
                        #/etc/laptop-mode/laptop-mode stop
                    ;;
                esac
                ;;
            *)  logger "ACPI action undefined: $2" ;;
        esac
        ;;
    battery)
        case "$2" in
            BAT0)
                case "$4" in
                    00000000)   #echo "offline" >/dev/tty5
                    ;;
                    00000001)   #echo "online"  >/dev/tty5
                    ;;
                esac
                ;;
            CPU0)
                ;;
            *)  logger "ACPI action undefined: $2" ;;
        esac
        ;;
    button/lid)
        case "$3" in
            close)
                # suspend-to-ram
                logger "LID closed, suspending..."
                if is_charge; then
                    zzz
                fi
                ;;
            open)
                logger "LID opened"
                ;;
            *)  logger "ACPI action undefined (LID): $2";;
        esac
        ;;
    video/brightnessdown)
        step_backlight -
        ;;
    video/brightnessup)
        step_backlight +
        ;;
    *)
        logger "ACPI group/action undefined: $1 / $2"
        ;;
esac
```

=== tlp
```conf
TLP_PROFILE_AC=PRF
TLP_PROFILE_BAT=SAV

# CPU frequency scaling governor
CPU_SCALING_GOVERNOR_ON_AC=performance
CPU_SCALING_GOVERNOR_ON_SAV=powersave

# CPU energy/performance policies EPP and EPB, amd is EPP
CPU_ENERGY_PERF_POLICY_ON_AC=performance
CPU_ENERGY_PERF_POLICY_ON_SAV=power

# the CPU "turbo boost" (Intel) or "core performance boost" (AMD) feature
CPU_BOOST_ON_AC=1
CPU_BOOST_ON_SAV=1

# CPU dynamic boost feature
CPU_HWP_DYN_BOOST_ON_AC=1
CPU_HWP_DYN_BOOST_ON_SAV=1

# Dynamic power management method (DPM)
RADEON_DPM_STATE_ON_AC=performance
RADEON_DPM_STATE_ON_SAV=battery

# battery charge limit
START_CHARGE_THRESH_BAT0=80
STOP_CHARGE_THRESH_BAT0=85
```

=== firejail

使用 `firecfg` 为系统各个软件创建软链接

=== 字体
使用 sarasa 系列，参考：https://zhuanlan.zhihu.com/p/627059922

sans: Sarasa Fixed

serif: 思源黑体

mono: Sarasa Term Nerd

fontconfig:
```xml
<?xml version="1.0"?>
<!DOCTYPE fontconfig SYSTEM "fonts.dtd">
<fontconfig>
<!-- See https://www.lbqaq.top/p/linux-font -->

  <!--rendering options-->
  <!--
    autohint：优先使用内嵌微调
    hinting：开启微调
    hintstyle：微调的程度，轻微
    antialias：开启抗锯齿功能
    lcdfilter：LCD filter 的风格，默认
    rgba：LCD 子像素的排列顺序，rgb
  -->
  <match target="font">
    <edit name="autohint" mode="assign"><bool>false</bool></edit>
    <edit name="hinting" mode="assign"><bool>true</bool></edit>
    <edit name="hintstyle" mode="assign"><const>hintslight</const></edit>
    <edit name="antialias" mode="assign"><bool>true</bool></edit>
    <edit name="lcdfilter" mode="assign"><const>lcddefault</const></edit>
    <edit name="rgba" mode="assign"><const>rgb</const></edit>
  </match>

  <!-- default font settings -->
  <!-- default system-ui fonts -->
  <match target="pattern">
    <test name="family"><string>system-ui</string></test>
    <edit name="family" mode="prepend" binding="strong">
      <string>sans-serif</string>
    </edit>
  </match>

  <!-- default sans-serif fonts-->
  <match target="pattern">
    <test name="family"><string>sans-serif</string></test>
    <edit name="family" mode="prepend" binding="strong">
      <string>Sarasa Gothic SC</string>
      <string>Symbols Nerd Font</string>
      <string>Noto Color Emoji</string>
    </edit>
  </match>

  <!-- default serif fonts-->
  <match target="pattern">
    <test name="family"><string>serif</string></test>
    <edit name="family" mode="prepend" binding="strong">
      <string>Source Han Serif CN VF</string>
      <string>Symbols Nerd Font</string>
      <string>Noto Color Emoji</string>
    </edit>
  </match>

  <!-- default monospace fonts-->
  <match target="pattern">
    <test name="family"><string>monospace</string></test>
    <edit name="family" mode="prepend" binding="strong">
      <string>Sarasa Fixed SC</string>
      <string>Symbols Nerd Font Mono</string>
      <string>Noto Color Emoji</string>
    </edit>
  </match>

  <!-- other region -->
  <!-- taiwan -->
  <match target="pattern">
    <test qual="first" name="lang" compare="contains"><string>zh-tw</string></test>
    <test name="family"><string>Sarasa Gothic SC</string></test>
    <edit name="family" mode="assign" binding="same"><string>Sarasa Gothic TC</string></edit>
  </match>
  <match target="pattern">
    <test qual="first" name="lang" compare="contains"><string>zh-tw</string></test>
    <test name="family"><string>Sarasa Fixed SC</string></test>
    <edit name="family" mode="assign" binding="same"><string>Sarasa Fixed TC</string></edit>
  </match>
  <match target="pattern">
    <test qual="first" name="lang" compare="contains"><string>zh-tw</string></test>
    <test name="family"><string>Source Han Serif CN VF</string></test>
    <edit name="family" mode="assign" binding="same"><string>Source Han Serif TW VF</string></edit>
  </match>

  <!-- hongkong -->
  <match target="pattern">
    <test qual="first" name="lang" compare="contains"><string>zh-hk</string></test>
    <test name="family"><string>Sarasa Gothic SC</string></test>
    <edit name="family" mode="assign" binding="same"><string>Sarasa Gothic HC</string></edit>
  </match>
  <match target="pattern">
    <test qual="first" name="lang" compare="contains"><string>zh-hk</string></test>
    <test name="family"><string>Sarasa Fixed SC</string></test>
    <edit name="family" mode="assign" binding="same"><string>Sarasa Fixed HC</string></edit>
  </match>
  <match target="pattern">
    <test qual="first" name="lang" compare="contains"><string>zh-hk</string></test>
    <test name="family"><string>Source Han Serif CN VF</string></test>
    <edit name="family" mode="assign" binding="same"><string>Source Han Serif HK VF</string></edit>
  </match>

  <!-- jp -->
  <match target="pattern">
    <test qual="first" name="lang" compare="contains"><string>ja</string></test>
    <test name="family"><string>Sarasa Gothic SC</string></test>
    <edit name="family" mode="assign" binding="same"><string>Sarasa Gothic J</string></edit>
  </match>
  <match target="pattern">
    <test qual="first" name="lang" compare="contains"><string>ja</string></test>
    <test name="family"><string>Sarasa Fixed SC</string></test>
    <edit name="family" mode="assign" binding="same"><string>Sarasa Fixed J</string></edit>
  </match>
  <match target="pattern">
    <test qual="first" name="lang" compare="contains"><string>ja</string></test>
    <test name="family"><string>Source Han Serif CN VF</string></test>
    <edit name="family" mode="assign" binding="same"><string>Source Han Serif JP VF</string></edit>
  </match>

  <!-- ko -->
  <match target="pattern">
    <test qual="first" name="lang" compare="contains"><string>ko</string></test>
    <test name="family"><string>Sarasa Gothic SC</string></test>
    <edit name="family" mode="assign" binding="same"><string>Sarasa Gothic K</string></edit>
  </match>
  <match target="pattern">
    <test qual="first" name="lang" compare="contains"><string>ko</string></test>
    <test name="family"><string>Sarasa Fixed SC</string></test>
    <edit name="family" mode="assign" binding="same"><string>Sarasa Fixed K</string></edit>
  </match>
  <match target="pattern">
    <test qual="first" name="lang" compare="contains"><string>ko</string></test>
    <test name="family"><string>Source Han Serif CN VF</string></test>
    <edit name="family" mode="assign" binding="same"><string>Source Han Serif KR VF</string></edit>
  </match>

  <!-- lzh -->
  <match target="pattern">
    <test qual="first" name="lang" compare="contains"><string>lzh</string></test>
    <test name="family"><string>Sarasa Gothic SC</string></test>
    <edit name="family" mode="assign" binding="same"><string>Sarasa Gothic CL</string></edit>
  </match>
  <match target="pattern">
    <test qual="first" name="lang" compare="contains"><string>lzh</string></test>
    <test name="family"><string>Sarasa Fixed SC</string></test>
    <edit name="family" mode="assign" binding="same"><string>Sarasa Fixed CL</string></edit>
  </match>

  <!-- quotes -->
  <!-- only can solve that en quote is full width, but can't solve mixed lang -->
  <match target="pattern">
    <test qual="first" name="lang" compare="contains"><string>en</string></test>
    <test name="family"><string>Sarasa Gothic SC</string></test>
    <edit name="family" mode="assign" binding="same"><string>Sarasa UI SC</string></edit>
  </match>
  <match target="pattern">
    <test qual="first" name="lang" compare="contains"><string>en</string></test>
    <test name="prgname" compare="not_eq"><string>msedge</string></test>
    <test name="family" compare="contains"><string>Source Han Serif CN VF</string></test>
    <edit name="family" mode="prepend" binding="strong"><string>Source Serif 4</string></edit>
  </match>

</fontconfig>
```

=== /bin/sh

```sh
ln -sf /usr/bin/dash /bin/sh
```

== 其余资料

剩下的就是慢慢配置了，相关资料贴在下面，以备后用。

玩游戏：https://github.com/SHORiN-KiWATA/Shorin-ArchLinux-Guide/blob/main/wiki/archlinux/%E7%8E%A9%E6%B8%B8%E6%88%8F.md

kvm：https://github.com/SHORiN-KiWATA/Shorin-ArchLinux-Guide/blob/main/wiki/archlinux/KVM%E8%99%9A%E6%8B%9F%E6%9C%BA.md

加速 aur 包：https://github.com/SHORiN-KiWATA/Shorin-ArchLinux-Guide/blob/main/wiki/archlinux/%E4%BB%A3%E7%90%86.md

软件推荐：
#tablem[
|    软件功能    |                           软件                            |
| :------------: | :-------------------------------------------------------: |
|    配色管理    |                         wallust                           |
|   窗口合成器   |                       river-classic                       |
|   窗口管理器   |          river-classic river-shift-tags riverdeck         |
|     状态栏     |                        damblock dam                       |
|   终端模拟器   |                           foot                            |
|   终端分离器   |                          abduco                           |
| 脚本默认 Shell |                           dash                            |
|   登录 Shell   |                           bash                            |
|   显示器输出   |   kanshi wlr-randr wl-mirror-git brightnessctl gammastep  |
|      背景      |                          swaybg                           |
|      锁屏      |      swayidle swaylock wayland-pipewire-idle-inhibit      |
|    按键映射    |                            wev                            |
|   应用启动器   |                          bemenu                           |
|     粘贴板     |                   cliphist wl-clipboard                   |
|      截图      |                        grim slurp                         |
|   消息监听器   |                      libnotify mako                       |
|   文本编辑器   |                          helix                            |
|   密码管理器   |          pass pass-{import,otp,update} passmenu           |
|     输入法     |                     fcitx5 rime 万象                      |
|    光标主题    |                        ani2xcursor                        |
|   文件管理器   |                           yazi                            |
|     浏览器     |                         helium w3m                        |
|    办公套件    |                         libreoffce                        |
|   终端复用器   |                           dvtm                            |
| 本地媒体播放器 |                            mpv                            |
|  电子书阅读器  |                           待定                            |
|      邮箱      |                           待定                            |
|   Rss 浏览器   |                         newsboat                          |
|     下载器     |                  wegt curl ariac2 yt-dlp                  |
|    文件分享    |          rsync samba android-file-transfer qrtool         |
|    终端软件    | tealdeer zoxide fzf bat jq fd lazygit lazydocker fastfetch btop hex |
]

TODO:
+ 从表格中“终端复用器”开始的后面的所有软件的学习和配置
+ 日历和任务：rememberthemilk kabmat calcurse
+ https://codeberg.org/NRK/mpv-toolbox/src/branch/master/mdmenu
