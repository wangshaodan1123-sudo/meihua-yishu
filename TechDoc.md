# 梅花易数 App 技术设计文档

## 1. 技术概览

### 1.1 开发环境
- 语言：Swift 5.9+
- UI 框架：SwiftUI
- 最低支持版本：iOS 16.0
- 开发工具：Xcode 15+
- 架构模式：MVVM（轻量级，ObservableObject + @Published）

### 1.2 项目目录结构

```
my  app/
├── my__appApp.swift              # 应用入口
├── ContentView.swift             # 根视图（TabView）
├── Divination/                   # 起卦模块
│   ├── BaGuaModel.swift          # 八卦、爻、卦象结果等核心模型
│   ├── HexagramNames.swift       # 六十四卦卦名对照表
│   ├── TimeDivination.swift      # 起卦算法（时间/数字）
│   └── TimeDivinationView.swift  # 起卦主页面 + 输入组件 + 卦象展示
├── AIService/                    # AI 服务层
│   ├── AIProvider.swift          # 协议定义 + 消息模型
│   ├── AIServiceConfig.swift     # API 配置（Key、URL、模型）
│   ├── AIServiceError.swift      # 错误类型定义
│   ├── AIServiceManager.swift    # 统一管理器（fallback 调度）
│   ├── GeminiProvider.swift      # Gemini API 实现
│   └── SiliconFlowProvider.swift # 硅基流动 API 实现
├── Models/                       # 数据模型层
│   ├── DataStore.swift           # 本地数据持久化管理
│   ├── DivinationRecord.swift    # 卦象记录模型
│   └── UserProfile.swift         # 用户资料模型
└── Profile/                      # 个人中心模块
    ├── ProfileView.swift         # 我的页面 + 编辑资料 + 左滑删除
    └── RecordDetailView.swift    # 卦象详情页
```

---

## 2. 核心数据模型

### 2.1 八卦枚举（BaGua）

```swift
enum BaGua: Int, CaseIterable {
    case qian = 1  // 乾 ☰
    case dui  = 2  // 兑 ☱
    case li   = 3  // 离 ☲
    case zhen = 4  // 震 ☳
    case xun  = 5  // 巽 ☴
    case kan  = 6  // 坎 ☵
    case gen  = 7  // 艮 ☶
    case kun  = 8  // 坤 ☷
}
```

关键属性与方法：
- `name: String` — 卦名（乾、兑、离...）
- `symbol: String` — Unicode 符号（☰、☱、☲...）
- `wuXing: String` — 五行属性（金、木、水、火、土）
- `nature: String` — 自然象征（天、泽、火...）
- `yaoLines: [Int]` — 三爻数组，从下到上，1=阳，0=阴
- `fromRemainder(_:)` — 余数取卦，0 当 8（坤）
- `fromLines(_:)` — 三爻数组还原八卦

### 2.2 爻类型（YaoType）

```swift
enum YaoType {
    case laoYin    // 老阴 ✕ → 动爻，阴变阳
    case shaoYang  // 少阳 — → 不变，阳
    case shaoYin   // 少阴 -- → 不变，阴
    case laoYang   // 老阳 ○ → 动爻，阳变阴
}
```

关键属性：
- `isYang: Bool` — 当前是否为阳爻
- `isChanging: Bool` — 是否为动爻（老阴/老阳）
- `changedIsYang: Bool` — 变化后的阴阳状态

### 2.3 卦象结果（HexagramResult）

```swift
struct HexagramResult {
    let upperGua: BaGua       // 上卦（外卦）
    let lowerGua: BaGua       // 下卦（内卦）
    let changingYao: Int       // 动爻位置 (1-6)
    let yaoTypes: [YaoType]    // 六爻详情（从下到上）
}
```

计算属性：
- `hexagramName` — 本卦名，查六十四卦对照表
- `mutualHexagram` — 互卦（2,3,4 爻为下卦；3,4,5 爻为上卦）
- `changedHexagram` — 变卦（所有动爻翻转阴阳）
- `mutualHexagramName` / `changedHexagramName` — 互卦名 / 变卦名

### 2.4 卦象记录（DivinationRecord）

```swift
struct DivinationRecord: Identifiable, Codable {
    let id: UUID
    let date: Date
    let type: DivinationType        // .time / .number / .coin
    let source: String              // 来源描述
    let upperGuaRaw: Int            // 上卦 rawValue
    let lowerGuaRaw: Int            // 下卦 rawValue
    let changingYao: Int            // 动爻位置
    let yaoTypeRaws: [Int]          // 六爻类型（0=老阴,1=少阳,2=少阴,3=老阳）
    let hexagramName: String        // 本卦名
    let mutualName: String          // 互卦名
    let changedName: String         // 变卦名
    let mutualUpperRaw: Int
    let mutualLowerRaw: Int
    let changedUpperRaw: Int
    let changedLowerRaw: Int
    var chatHistory: [AIChatRecord] // AI 对话历史
}
```

设计要点：
- BaGua 枚举不直接 Codable，存储 rawValue（Int），通过计算属性还原
- YaoType 枚举映射为 Int（0-3）存储
- chatHistory 为 var，支持追加对话后更新持久化

### 2.5 用户资料（UserProfile）

```swift
struct UserProfile: Codable {
    var nickname: String       // 默认 "易学爱好者"
    var avatarData: Data?      // 头像图片二进制数据
}
```

---

## 3. 起卦算法

### 3.1 时间起卦 / 数字起卦（TimeDivination）

```
输入：upperSum（上卦数字之和）、lowerSum（下卦数字之和）

上卦 = BaGua.fromRemainder(upperSum % 8)
下卦 = BaGua.fromRemainder(lowerSum % 8)
动爻 = (upperSum + lowerSum) % 6，余 0 当 6

六爻生成：
  for i in 0..<6:
    if i+1 == 动爻位置:
      阳爻 → 老阳（动爻）
      阴爻 → 老阴（动爻）
    else:
      阳爻 → 少阳（不变）
      阴爻 → 少阴（不变）
```

时间起卦：`upperSum = 小时十位 + 小时个位`，`lowerSum = 分钟十位 + 分钟个位`

数字起卦：`upperSum = 第1位 + 第2位`，`lowerSum = 第3位 + 第4位`

### 3.2 硬币起卦

用户逐爻选择硬币结果（从初爻到六爻），每爻对应一个 YaoType：

| 硬币结果 | 数值 | YaoType | 阴阳 | 是否动爻 |
|----------|------|---------|------|----------|
| 全花 🌸🌸🌸 | 6 | 老阴 | 阴 | 是（变阳） |
| 一花两字 🌸📝📝 | 7 | 少阳 | 阳 | 否 |
| 两花一字 🌸🌸📝 | 8 | 少阴 | 阴 | 否 |
| 全字 📝📝📝 | 9 | 老阳 | 阳 | 是（变阴） |

六爻确定后：
- 下卦 = 第 1-3 爻还原八卦
- 上卦 = 第 4-6 爻还原八卦
- 动爻位置 = 第一个变爻的位置（用于显示）

### 3.3 互卦计算

```
本卦六爻：[1爻, 2爻, 3爻, 4爻, 5爻, 6爻]

互卦下卦（内卦）= [2爻, 3爻, 4爻] → BaGua.fromLines()
互卦上卦（外卦）= [3爻, 4爻, 5爻] → BaGua.fromLines()
```

### 3.4 变卦计算

```
对每一爻：
  老阳 → 变阴
  老阴 → 变阳
  少阳 → 保持阳
  少阴 → 保持阴

变卦下卦 = 变化后第 1-3 爻 → BaGua.fromLines()
变卦上卦 = 变化后第 4-6 爻 → BaGua.fromLines()
```

### 3.5 六十四卦查询

```swift
struct HexagramNames {
    private static let names: [[String]]  // 8×8 矩阵
    
    static func getName(upper: BaGua, lower: BaGua) -> String {
        names[upper.rawValue - 1][lower.rawValue - 1]
    }
}
```

行索引 = 上卦 rawValue - 1，列索引 = 下卦 rawValue - 1。

---

## 4. AI 服务层

### 4.1 架构设计

```
AIServiceManager（单例，@MainActor）
    ├── AIProvider 协议
    │   ├── SiliconFlowProvider（硅基流动，OpenAI 兼容格式）
    │   └── GeminiProvider（Google Gemini 原生格式）
    ├── AIServiceConfig（静态配置）
    └── AIServiceError（错误枚举）
```

### 4.2 AIProvider 协议

```swift
protocol AIProvider {
    var providerType: AIProviderType { get }
    func sendMessage(messages: [ChatMessage], model: String?) async throws -> String
    func streamMessage(messages: [ChatMessage], model: String?) -> AsyncThrowingStream<String, Error>
}
```

### 4.3 消息模型

```swift
struct ChatMessage: Identifiable, Codable {
    let id: UUID
    let role: MessageRole    // .system / .user / .assistant
    let content: String
}
```

### 4.4 Fallback 机制

```
调用流程：
1. 尝试 SiliconFlowProvider.sendMessage()
2. 若失败 → 打印日志，尝试 GeminiProvider.sendMessage()
3. 若全部失败 → 抛出最后一个错误

fallbackOrder = [.siliconFlow, .gemini]
```

流式调用同理，逐个尝试，首个成功产出数据的 provider 即为最终使用者。

### 4.5 硅基流动实现（SiliconFlowProvider）

- API 格式：OpenAI Chat Completions 兼容
- 端点：`POST /v1/chat/completions`
- 认证：`Authorization: Bearer {apiKey}`
- 默认模型：`Qwen/Qwen2.5-7B-Instruct`
- 流式：SSE 格式，`data: [DONE]` 表示结束

### 4.6 Gemini 实现（GeminiProvider）

- API 格式：Gemini 原生格式
- 非流式端点：`POST /v1beta/models/{model}:generateContent?key={apiKey}`
- 流式端点：`POST /v1beta/models/{model}:streamGenerateContent?alt=sse&key={apiKey}`
- 默认模型：`gemini-2.0-flash`
- system 消息通过 `systemInstruction` 字段传递（非 contents 数组）
- assistant 角色映射为 `model`

### 4.7 AI 解卦 Prompt 构建

首次提问时自动构建的 prompt 结构：

```
System: 你是一位精通梅花易数的易学大师...

User:
我用梅花易数起卦，结果如下：
本卦：{卦名}（上卦{卦名}{自然象征}，下卦{卦名}{自然象征}）
互卦：{卦名}（上卦...，下卦...）
变卦：{卦名}（上卦...，下卦...）
动爻：第{N}爻

我要问的问题是：{用户输入的问题}

请根据梅花易数的体用关系、五行生克、卦象含义，为我详细解卦。
```

---

## 5. 数据持久化层

### 5.1 DataStore 设计

```swift
class DataStore: ObservableObject {
    static let shared = DataStore()
    
    @Published var records: [DivinationRecord] = []
    @Published var profile: UserProfile = .defaultProfile
}
```

单例模式，应用启动时从 UserDefaults 加载数据。

### 5.2 存储策略

| 数据 | Key | 编码方式 |
|------|-----|----------|
| 卦象记录列表 | `divination_records` | JSONEncoder → Data → UserDefaults |
| 用户资料 | `user_profile` | JSONEncoder → Data → UserDefaults |

### 5.3 CRUD 操作

```swift
saveRecord(_:)    // 插入到 records[0]，持久化
updateRecord(_:)  // 按 id 匹配替换，持久化（用于追加 AI 对话）
deleteRecord(_:)  // 按 id 移除，持久化
filterRecords(by:) // 按 DivinationType 过滤，nil 返回全部
updateProfile(_:)  // 更新资料，持久化
```

---

## 6. 视图层架构

### 6.1 页面导航结构

```
WindowGroup
└── ContentView（TabView）
    ├── Tab 0: NavigationStack → DivinationMainView
    │   ├── TimeInputSection
    │   ├── NumberInputSection
    │   ├── CoinInputSection
    │   └── tripleHexagramView（卦象结果 + AI 解卦）
    └── Tab 1: NavigationStack → ProfileView
        ├── profileCard（头像昵称）
        ├── filterBar（筛选栏）
        ├── historyList → recordCard（记录卡片）
        │   └── NavigationLink → RecordDetailView
        └── Sheet → EditProfileView
```

### 6.2 起卦页面状态管理

每个起卦 Tab 维护独立状态，通过字典管理：

```swift
@State private var tabStates: [DivinationTab: TabState]

struct TabState {
    var result: HexagramResult?
    var showResult: Bool
    var divinationSource: String
    var isSaved: Bool
    var questionText: String
    var aiLoading: Bool
    var aiError: String?
    var chatMessages: [ChatMessage]    // AI 运行时上下文
    var chatHistory: [(role, content)] // 显示用对话历史
    var followUpText: String
    var showChat: Bool
}
```

通过 `binding(_:)` 辅助方法生成对应 Tab 状态的 Binding。

### 6.3 卦象详情页状态管理

```swift
struct RecordDetailView: View {
    @State var record: DivinationRecord          // 当前记录（可变，追加对话）
    @ObservedObject var store = DataStore.shared  // 持久化
    @State private var chatMessages: [ChatMessage] // 运行时 AI 上下文
}
```

进入详情页时通过 `rebuildChatContext()` 从 `record.chatHistory` 重建完整的 AI 对话上下文（含 system prompt）。

### 6.4 自定义组件

| 组件 | 文件 | 用途 |
|------|------|------|
| `HexagramLinesView` | TimeDivinationView.swift | 完整六爻图（带序号和动爻标记） |
| `YaoLineView` | TimeDivinationView.swift | 单行爻线（阳/阴，动爻高亮） |
| `MiniHexagramLinesView` | TimeDivinationView.swift | 迷你六爻图（无序号） |
| `SwipeToDeleteWrapper` | ProfileView.swift | 左滑删除手势包装器 |
| `EditProfileView` | ProfileView.swift | 编辑资料 Sheet |

### 6.5 左滑删除实现

```swift
struct SwipeToDeleteWrapper<Content: View>: View {
    // DragGesture 控制偏移量
    // 左滑超过 40pt → 锁定在 -80pt（显示删除按钮）
    // 右滑或未超过阈值 → 回弹到 0
    // ZStack 底层放删除按钮，上层放内容
}
```

---

## 7. 配色系统

```swift
extension Color {
    static let bgBeige    = Color(red: 0.96, green: 0.94, blue: 0.90)  // 页面背景
    static let cardWhite  = Color(red: 1.0,  green: 0.99, blue: 0.97)  // 卡片背景
    static let accentBrown = Color(red: 0.45, green: 0.35, blue: 0.25) // 主色调
    static let accentGold  = Color(red: 0.78, green: 0.65, blue: 0.40) // 强调色
    static let subtleGray  = Color(red: 0.70, green: 0.67, blue: 0.63) // 辅助灰
}
```

TabBar 外观通过 `UITabBarAppearance` 在 ContentView init 中全局配置。

---

## 8. 关键技术点

### 8.1 Tab 状态隔离
- 三个起卦 Tab 各自维护独立的 `TabState`
- 切换 Tab 不清空状态，用户可在不同 Tab 间自由切换
- 通过 `tabStates[selectedTab]` 字典访问当前 Tab 状态

### 8.2 未保存卦象保护
- `isSaved` 标记追踪当前卦象是否已保存
- 起新卦时检测未保存状态，弹出 Alert 确认
- 三个选项：保存并继续、不保存继续、取消

### 8.3 AI 对话上下文管理
- 起卦页面：`chatMessages` 维护完整上下文（含 system prompt），`chatHistory` 维护显示用历史
- 详情页面：进入时从 `record.chatHistory` 重建 `chatMessages`
- 追问时追加到两个数组，并通过 `store.updateRecord()` 持久化

### 8.4 异步与并发
- AI 调用使用 `async/await`
- 流式响应使用 `AsyncThrowingStream`
- UI 更新通过 `@MainActor` 保证主线程安全
- `URLSession.shared.bytes(for:)` 用于流式 HTTP 响应

### 8.5 键盘适配
- `scrollDismissesKeyboard(.interactively)` — 滚动时交互式收起
- 监听 `UIResponder.keyboardWillShowNotification` — 键盘弹出时滚动到底部
- `UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), ...)` — 手动收起键盘

---

## 9. 依赖与第三方

| 依赖 | 用途 | 来源 |
|------|------|------|
| SwiftUI | UI 框架 | 系统框架 |
| PhotosUI | 相册图片选择 | 系统框架 |
| Foundation | 网络请求、JSON 编解码 | 系统框架 |

无第三方依赖，全部使用系统原生框架。

---

## 10. 已知限制与后续优化方向

### 10.1 当前限制
- 数据存储使用 UserDefaults，大量记录时性能可能下降
- 头像以 Data 形式存储在 UserDefaults，占用空间较大
- API Key 硬编码在源码中
- 无网络状态检测，AI 调用失败仅显示错误信息
- 无数据导出/备份功能

### 10.2 优化方向
- 迁移到 SwiftData 或 Core Data 进行结构化存储
- API Key 迁移到 Keychain 或远程配置
- 增加网络状态检测和离线模式
- 增加数据导出（JSON/PDF）
- 增加 Widget 支持（每日一卦）
- 增加更多起卦方式（报数起卦、方位起卦等）
- 增加卦象分享功能（图片/文字）
