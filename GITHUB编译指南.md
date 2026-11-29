# 用 GitHub 免费编译插件（不用 Mac）

这份指南专门给「没有 Mac，但有 git 账号」的情况。全程在网页上点几下，编译由 GitHub 的苹果电脑完成，免费。

## 一句话原理

你把代码传到 GitHub 仓库 → GitHub 发现仓库里有个「自动编译说明」（`.github/workflows/build.yml`）→ 它自动用一台 Mac 编译 → 把编好的插件包放到网上让你下载。

## 第 1 步：在 GitHub 建一个空仓库

1. 打开 https://github.com 并登录
2. 点右上角 `+` → `New repository`
3. 填写：
   - Repository name：填 `NoIconHighlight`（名字随意，记住即可）
   - 选 **Private**（私有，别人看不到）
   - **不要**勾选 "Add a README file"（重要，否则后面会冲突）
4. 点 `Create repository`
5. 建好后页面会显示一段地址，类似：
   `https://github.com/你的用户名/NoIconHighlight.git`
   把这串地址复制下来。

## 第 2 步：把代码推上去

代码已经在本机准备好并提交了。打开 Git Bash（或任意终端），按顺序执行：

```bash
cd "C:/Users/Roxy/WorkBuddy/2026-11-29-02-06-57/NoIconHighlight"
git remote add origin 粘贴刚才复制的地址
git push -u origin main
```

第一次 push 会弹出 GitHub 登录窗口，用浏览器登录即可（现在 GitHub 不用密码，用浏览器授权）。

如果你的 git 版本太老不弹浏览器，需要先建一个 Personal Access Token：
- GitHub 右上角头像 → Settings → Developer settings → Personal access tokens → Tokens (classic) → Generate new token
- 只勾 `repo` 权限，生成后复制那串字符
- push 时用户名填你的 GitHub 用户名，密码填那串字符

## 第 3 步：等它自动编译

> **当前状态：第 #44 次编译已成功（绿色对勾）。这一版修复了根本性的架构错误——此前写死 `ARCHS = arm64` 编出纯 arm64 dylib，被 iPhone 12 mini（A14/arm64e）的 SpringBoard 静默拒载，导致 hook 从未生效。现改为 `ARCHS = arm64 arm64e` 编出 fat dylib（已验证两个 slice 都在）。同时保留红色横幅作为注入成功的可见确认。可直接跳到第 4 步下载。**
> 最新成功版本提交：`4b3c823`，run 地址：
> https://github.com/Roxy99999/NoIconHighlight/actions/runs/46240860131
> 下面的步骤是以后改代码重新编译时备用。

1. push 成功后，刷新仓库页面
2. 点顶部的 `Actions` 标签
3. 左边会看到一次正在运行的任务 `Build NoIconHighlight`，点进去
4. 等 1～3 分钟，状态变成绿色对勾就成功了
   - 如果是红色叉号，点进去看 `Build tweak` 那一步的红色报错，把报错内容发给我，我来修

## 第 4 步：下载编好的插件包

1. 在编译成功的页面往下拉，找到 `Artifacts` 区域
2. 点 `NoIconHighlight-rootless` 下载（是一个 zip）
3. 解压，里面有个 `.deb` 文件，这就是编好的插件安装包

> 注：如果没看到 Artifacts，刷新页面；GitHub 有时延迟几十秒才显示。

## 第 5 步：装到手机

把 deb 文件弄到 iPhone 上（任选一种）：

**方式 A：用 Sileo / Zebra（最简单）**
1. 把 deb 文件通过微信/QQ/邮件发到手机，用「用其他应用打开」存到文件 App
2. 打开 Sileo → 右上角设置 → Import Local Package / 本地文件 → 选 deb → 安装

**方式 B：用 SSH（需要电脑和手机同 WiFi）**
```bash
scp 下载的.deb root@手机IP:/var/jb/root/
ssh root@手机IP
cd /var/jb/root
dpkg -i 下载的.deb
killall -9 SpringBoard
```

装完手机会自动重启桌面（黑屏几秒是正常的），回来后点图标试试，应该不再变黑。

打开「设置」App，列表里会出现 **NoIconHighlight**：
- **启用插件** 开关：默认开，关掉就恢复原生变黑效果，实时生效不用重启。
- **关注插件作者**：点一下跳到你的酷安主页 `http://www.coolapk.com/u/3537755`，装了酷安进 App，没装进浏览器。

## 出问题了怎么办

| 现象 | 原因 | 处理 |
|---|---|---|
| Actions 页面没有任务 | workflow 文件没传上去 | 确认 `.github/workflows/build.yml` 在仓库里（隐藏文件夹，push 时要包含） |
| 编译红色报错 | 代码或环境问题 | 把报错日志发给我 |
| 设置里看不到 NoIconHighlight | 装的是旧 deb，里面没有 PreferenceLoader 入口和设置面板 bundle | 下载第 #25 次编译的新 deb 重装；装完等设置 App 完全退出再打开 |
| 装上没效果 | hook 的选择器不对 | 手机装 Frida，抓一下 `SBIconView` 实际调用的方法，发给我 |
| 想卸载 | —— | Sileo 里卸载，或 SSH 执行 `dpkg -r com.roxy.noiconhighlight` |
