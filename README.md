# NoIconHighlight

去除 iOS 15.4.1 桌面图标点按瞬间的「变黑」高亮效果，适配 Dopamine 无根（rootless）越狱。纯自用，带一个设置面板。

## 原理

SpringBoard 里每个桌面 / Dock / 文件夹图标都是 `SBIconView`。手指按下时，SpringBoard 通过 `-[SBIconView setHighlighted:]` 把图标切到 highlighted 状态，该状态会降低图标图片亮度，视觉上就是「变黑」。插件把这个 setter 的参数强制改为 `NO`，同时保留原方法调用链，因此只去掉视觉反馈，不影响图标点击、长按、拖动、3D Touch 等正常逻辑。

## 环境要求

- macOS + Theos（需安装 iOS 15.4 SDK）
- iPhone 已用 Dopamine 越狱（1.x 用 Substitute，2.x 用 ElleKit，两者都兼容本插件）
- 电脑与手机在同一网络，Dopamine 里已启用 SSH

## 编译

```bash
cd NoIconHighlight
make clean
make THEOS_PACKAGE_SCHEME=rootless
bash assemble.sh
```

产物在根目录 `NoIconHighlight.deb`。

> Theos 的自动 `make package` 在这个工程里不会把设置面板文件可靠地打进 deb，所以实际打包改用 `assemble.sh` 手工组装，脚本末尾会校验 6 个关键文件是否齐全。Makefile 里已写死 `THEOS_PACKAGE_SCHEME = rootless`。

## 安装

**现成安装包：直接到仓库「发行版」页面下载最新版 deb：**
https://github.com/Roxy99999/NoIconHighlight/releases/latest

自己编译时使用下面的命令：

```bash
scp packages/*.deb root@<手机IP>:~/
ssh root@<手机IP>
dpkg -i ~/com.roxy.noiconhighlight_1.1.2_iphoneos-arm64.deb
killall -9 SpringBoard
```

也可以把 deb 拖进 Sileo / Zebra 安装，装完 respring。

安装后 dylib 实际位置：`/var/jb/Library/MobileSubstrate/DynamicLibraries/NoIconHighlight.dylib`

## 设置面板

安装后打开「设置」App，列表里会出现 **NoIconHighlight** 一项，点进去有：

- **启用插件** 开关：默认开。关掉即恢复系统原生变黑效果，实时生效，无需 respring。
- **关注插件作者**：点一下跳转酷安个人主页 —— 装了酷安会直接进 App（scheme 或 Universal Link），没装则用 Safari 打开网页链接。

设置相关文件位置（rootless）：
- 设置入口：`/var/jb/Library/PreferenceLoader/Preferences/NoIconHighlight.plist`
- 设置面板：`/var/jb/Library/PreferenceBundles/NoIconHighlightPrefs.bundle`
- 偏好存储：`/var/jb/var/mobile/Library/Preferences/com.roxy.noiconhighlight.plist`

> 如果装完设置里没出现条目，确认 Sileo/Zebra 已安装 `PreferenceLoader`（Dopamine 默认带），然后 respring 一次。

## 验证

点按任意桌面图标：按下瞬间图标应保持原色，不再变黑；松手正常打开 App。Dock 和文件夹内图标同样生效（它们也是 SBIconView）。

## 如果没生效

不同 iOS 小版本里 SpringBoard 内部实现可能有差异。用 Frida 确认到底哪个 selector 在控制高亮：

先装 frida-server（Sileo / Zebra 搜 `frida`，添加 `https://build.frida.re` 源），然后：

```bash
frida -U -f com.apple.springboard -l script.js
```

`script.js`：

```js
if (ObjC.available) {
  var names = ['setHighlighted:', 'setHighlighted:delayUnhighlight:', '_setHighlighted:'];
  names.forEach(function (name) {
    var m = ObjC.classes.SBIconView['-' + name];
    if (m) {
      Interceptor.attach(m.implementation, {
        onEnter: function (args) {
          console.log('[SBIconView] ' + name + ' arg=' + args[2]);
        }
      });
    }
  });
}
```

按下图标，看终端打印出哪个 selector，就把 `Tweak.x` 里对应的方法补上（参数强制为 `NO`），重新编译安装。

> iOS 15 的系统库在 dyld shared cache 里，直接对 SpringBoard 二进制 class-dump 拿不到头文件，所以用 Frida 动态抓更可靠。

## 卸载

```bash
dpkg -r com.roxy.noiconhighlight
killall -9 SpringBoard
```

## 说明

- 只作用于 SpringBoard（filter plist 限定了 Bundle ID），不会注入其他 App。
- 不影响 Taptic Engine 触感反馈；如果只是想去掉振动，那是另一套机制，需要另行 hook。
- 设置面板注入「设置」App（通过 PreferenceLoader），与去黑主功能相互独立。
