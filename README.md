# 隔空桥 iOS 版（原生，自动存相册）

这是一个很小的原生 iOS App：绑定电脑上的隔空桥后，**电脑投送给这台手机的视频/图片会自动保存进系统相册**，不经过「文件」App。

- 原画质保存（服务器不转码）
- 循环检查（每 3 秒），新视频到达后自动下载并写入相册
- 可保持屏幕常亮，适合把手机放在桌上持续接收
- 只连局域网，不走互联网

> 网页版（Safari / 主屏幕图标）没有写相册的权限，所以必须做成原生 App。苹果不允许 Windows 编译 iOS App，下面是两条可行的打包路线。

---

## 方式 A：GitHub Actions 打包（没有 Mac 也行，免费）

1. 注册 / 登录 [github.com](https://github.com)。
2. 右上角 **+ → New repository**：名字填 `AirBridge`，选 **Private**，点 **Create repository**。
3. 在这个仓库页面点 **Add file → Upload files**，把 `ios` 文件夹里的**内容**（不是 `ios` 文件夹本身）拖进去，仓库根目录最后应该是：
   - `project.yml`
   - `Sources/` 文件夹
   - `.github/` 文件夹
   - `README.md`、`build.sh`

   > `.github` 是隐藏文件夹，网页拖拽有时不认。可以在 GitHub 里手动 **Add file → Create new file**，文件名填 `.github/workflows/build-ipa.yml`，把本文件夹里同名文件的内容粘进去。
4. 点 **Commit changes**。
5. 仓库顶部 **Actions** → 左侧 **Build IPA** → **Run workflow** → 再点绿色 **Run workflow**。
6. 等 3–5 分钟，点进这次运行，页面底部 **Artifacts** 下载 `AirBridge-ipa.zip`，解压得到 **`AirBridge.ipa`**。

## 方式 B：Mac 本地打包

在 Mac 上装好 Xcode 后，进入本文件夹执行：

```bash
chmod +x build.sh
./build.sh
```

会生成 `AirBridge.ipa`。

---

## 安装到 iPhone（不用上架 App Store）

### 用 Sideloadly（Windows，推荐）

1. 电脑装好 [Sideloadly](https://sideloadly.io/)；如果没装过苹果驱动，再装一下 Apple Devices 或 iTunes。
2. 数据线连接 iPhone，手机上点 **信任**。
3. 打开 Sideloadly，选中你的 iPhone，把 `AirBridge.ipa` 拖进去。
4. **Apple ID** 填你自己的 Apple ID（免费账号就行），点 **Start**。
5. 手机上：**设置 → 通用 → VPN 与设备管理 → 开发者 App**，点你的 Apple ID，选 **信任**。
6. 回到桌面打开 **隔空桥**。

### 用爱思助手

工具箱 → **IPA 签名** → 添加 `AirBridge.ipa` → 用 Apple ID 签名 → 安装到设备。

> **免费 Apple ID 签名的 App 7 天后会过期**，重新用 Sideloadly 签一次即可；AltStore 可以在同一 Wi-Fi 下自动续签；付费开发者账号（99 美元/年）签一次有效 1 年。

---

## 使用

1. 电脑上的隔空桥保持运行，手机和电脑连同一个 Wi-Fi。
2. 打开 App，填入电脑地址（隔空桥窗口右上角，如 `http://192.168.31.139:8899`）和 6 位配对码，点 **绑定**。
3. 第一次会申请相册权限，选 **允许**（只申请“添加照片”，不读取你的相册）。
4. 保持 **收到视频自动存相册** 打开；需要长时间接收时可打开 **保持屏幕常亮**。
5. 在电脑上把视频投送给这台 iPhone（或「所有设备」），几秒后视频就会出现在系统「照片」里。

### 注意

- iOS 会在 App 进入后台或锁屏后暂停它；回到前台会继续同步。想让它一直收，就保持 App 打开、屏幕常亮。
- 只自动保存**投送给这台设备**（或“所有设备”）的视频/图片；手机自己上传的文件不会重复保存。
- 同一个文件重复投送（文件名和时间都没变）不会重复保存。
- App 卸载重装后需要重新配对；签名过期后 App 打不开，重新签一次即可，数据一般保留。

---

## 隐私

- App 只访问你填的局域网地址，不连接任何第三方服务器。
- Apple ID 只用于本机签名（Sideloadly / 爱思助手 向苹果申请免费开发证书），不会经过隔空桥。
- 相册权限只申请“添加”，不读取已有照片。
