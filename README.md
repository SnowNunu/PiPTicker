# 📈 PiPTicker

<p align="center">
  <img src="https://img.shields.io/badge/Platform-iOS%2015.0+%20%7C%20macOS%2013.0+-blue?style=flat-square&logo=apple" alt="Platform" />
  <img src="https://img.shields.io/badge/Swift-5.9+-orange?style=flat-square&logo=swift" alt="Swift" />
  <img src="https://img.shields.io/badge/UI-SwiftUI%20%7C%20UIKit%20%7C%20AppKit-purple?style=flat-square" alt="UI" />
  <img src="https://img.shields.io/badge/License-MIT-green?style=flat-square" alt="License" />
</p>

<p align="center">
  <b>极简 · 跨桌面 · 实时自选盯盘悬浮看板</b><br>
  iOS 16:9 画中画 (PiP) 沉浸式多股盯盘 & macOS 全局置顶贴边自动收起独立悬浮窗
</p>

---

## 🌟 项目简介

**PiPTicker** 是一款专为 A 股投资者打造的轻量、高效、全天候盯盘工具。无论是在 iOS 上刷其他应用、游戏，还是在 macOS 上全屏写代码、剪辑视频，PiPTicker 都能以悬浮窗的形式在屏幕一隅实时呈现你关注的自选股行情。

### 为什么选择 PiPTicker？
- **iOS 16:9 极宽画中画 (Picture-in-Picture)**：突破传统画中画只能单只股票/单视频限制，采用自研几何自适应排版，支持 **1 ~ 8 只股票** 智能等比平铺满屏，解锁 iOS 画中画最大屏幕全宽，彻底告别黑边与截断。
- **macOS 全局置顶跨桌面悬浮窗**：基于 `NSPanel` 深度定制，跨所有 Space 桌面始终可见；支持全屏应用上方置顶（`fullScreenAuxiliary`），并具备**靠近屏幕边缘自动收起隐藏、鼠标划过即时滑出**的贴心体验。
- **低延迟实时行情**：直连低延迟行情接口，毫秒级解析沪深北（`sh`/`sz`/`bj`）全市场行情，支持自定义刷新频率与非交易时段模拟撮合模式。

---

## ✨ 核心特性

### 📱 iOS 深度定制画中画
- **16:9 宽屏无黑边渲染**：通过 `AVPictureInPictureVideoCallViewController` 搭载自适应 UI 组件，实现完美 16:9 宽高比挂载源。
- **智能自适应排版网格**：
  - 1 只：超大 Hero 横卡
  - 2 只：1 行 2 列满宽左右双卡
  - 3 只：1 行 3 列横向三连卡
  - 4 只：2 行 2 列经典宽屏网格
  - 5~6 只：3×2 紧凑网格
  - 7~8 只：4×4 极宽大屏看板
- **微型尺寸智能降级**：用户捏合缩小画中画时，动态调整字体尺寸并智能隐藏次要代码/跌额，确保股票名称与当前价格绝对清晰完整。
- **后台长效保活**：配合系统级音频会话（`AudioSessionManager`）与画中画生命周期管理，锁屏/切 App 也能稳定运行。

### 💻 macOS 桌面端全局悬浮
- **跨桌面穿梭**：支持 `.canJoinAllSpaces`，在不同桌面 Space 切换时悬浮窗保持停留在原位。
- **全屏沉浸置顶**：在全屏 IDE、终端、浏览器等全屏 App 视图之上始终置顶浮动。
- **贴边吸附与自动收起**：
  - 拖动至屏幕左/右边缘即自动吸附。
  - 离开鼠标后定时收起漂出屏幕，仅保留微型把手。
  - 鼠标悬停把手即刻平滑展开。
- **透明度调节与穿透**：支持调整悬浮窗透明度（0.2 ~ 1.0），工作盯盘两不误。

### 📊 行情与自选管理
- **全市场快速检索添加**：支持输入 6 位代码（如 `600519`、`300750`、`000001`）自动识别上交所、深交所、北交所并拉取最新标的信息。
- **流畅手势交互**：
  - **长按拖拽排序**：自选股支持列表项拖拽即时重排，画中画展示顺序实时联动更新。
  - **左滑删除**：原生顺滑的左滑删除体验，点击空白区域自动回弹复位。
- **盘前 / 盘中 / 盘后智能识别**：自动判断交易时段（早盘、午盘、午间休市、收盘、周末休市）。
- **模拟行情撮合模式**：非交易时段可开启模拟数据引擎，方便调试与演示。

---

## 🏗️ 架构设计与目录结构

项目采用现代 Swift / SwiftUI + Combine + 原生平台适配层（UIKit / AppKit）架构：

```
PiPTicker/
├── App/
│   ├── PiPTickerApp.swift              // App 入口点，全局音频通道配置与主窗口生命周期
│   └── Info.plist                      // 后台模式与画中画权限声明
├── Models/
│   └── TickerData.swift                // StockSymbol、StockQuote 数据模型与预设列表
├── Services/
│   ├── StockDataManager.swift          // 行情拉取、GBK解析、自选持久化、模拟引擎与时段检测
│   ├── PiPManager.swift                // iOS 16:9 画中画控制器生命周期与代理事件
│   ├── MacFloatingWindowManager.swift  // macOS 跨桌面置顶 NSPanel、贴边收起滑出动画管理
│   └── AudioSessionManager.swift       // 音频通道后台保活
└── Views/
    ├── ContentView.swift               // 主界面（Mac 优雅双栏 / iOS 原生列表与画中画预览）
    ├── PiPTickerViewController.swift   // iOS 画中画浮窗内部精确 16:9 渲染视图控制器
    └── MacFloatingStockView.swift      // macOS 独立悬浮看板视图（磨砂玻璃质感、透明度调节）
```

---

## 🚀 快速上手与运行

### 系统要求
- **Xcode 15.0+**
- **iOS 15.0+** / **iPadOS 15.0+** / **macOS 13.0 (Ventura)+**
- **Swift 5.9+**

### 运行步骤
1. 克隆代码到本地：
   ```bash
   git clone https://github.com/SnowNunu/PiPTicker.git
   cd PiPTicker
   ```
2. 双击打开 `PiPTicker.xcodeproj`。
3. 选择目标设备：
   - **iOS 真机 / 模拟器**：选择 `My Mac (Mac Catalyst)` 或任何 iOS 模拟器/真机。
   - **macOS**：选择 macOS Destination 直接编译运行。
4. 按下 `Cmd + R` 即可编译并启动应用。

---

## 🛠️ 使用指南

### iOS 画中画模式
1. 启动 App 后，在首页自选列表中添加或调整你关注的股票（排名前 N 只将投射到画中画）。
2. 在设置中选择希望画中画展示的股票数量（支持 1 ~ 8 只）。
3. 点击 **「开启 16:9 极宽悬浮窗」** 按钮，或直接向上滑动返回桌面，即可自动进入画中画模式。
4. 可以双击画中画放大至全宽，或捏合缩小至合适大小。

### macOS 悬浮窗模式
1. 点击主界面上的 **「开启 Mac 跨桌面置顶悬浮窗」**。
2. 屏幕上将出现独立的磨砂玻璃金融悬浮窗。
3. 拖动悬浮窗至屏幕任意边缘，悬浮窗将在 1 秒后自动收起至边缘侧边栏。
4. 将鼠标移至边缘把手处，悬浮窗立即滑出展开；鼠标移开后自动缩回。

---

## 📄 开源许可证

本项目基于 [MIT License](LICENSE) 开源。欢迎提 Issue 与 PR！
