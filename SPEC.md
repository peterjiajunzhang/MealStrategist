# MealStrategist / 饭点军师 — 产品规格

## 产品定位

| 维度 | 定义 |
|------|------|
| 名称 | MealStrategist / 饭点军师 |
| 类型 | 极简本地工具 App（无账号、无网络、无 Analytics） |
| 目标用户 | 有冰箱库存 + 饭点决策焦虑的个人用户 |
| 核心价值 | 减少食材浪费（肉疼可见）+ 降低外卖/就餐选择疲劳 |

## 产品分层（免费 MVP / 付费军师对话）

| 层级 | 名称 | 收费 | 技术栈 | 职责边界 |
|------|------|------|--------|----------|
| **免费** | 饭点军师 MVP | 否 | SwiftData + `DecisionEngine` + SwiftUI | 库存、决策、记一笔、肉疼统计；**所有「吃啥」结论由规则引擎产出** |
| **付费** | 军师对话（Pro） | 是（IAP / 订阅，待定） | [Apple Foundation Models](https://developer.apple.com/documentation/FoundationModels) | **仅输入理解 + 情绪价值文案**；不替代引擎、不云端推理 |

**原则**

- 免费版完整可用，不阉割核心决策能力。
- 付费版是「更好输入、更好读」的体验层，不是第二个大脑。
- 推理 **100% 在 iPhone 本机**（Foundation Models / Apple Intelligence），无自建服务器、无第三方 LLM API。

### 免费 MVP 范围（不变）

- 食材资产管理（`FoodItem`）
- 饮食记录（`MealLog`）
- 饭点一键决策（`DecisionEngine` 三路线）
- 表单录入：名称、位置、种类、日期、星级、标签等
- （后续）临期高亮、肉疼 Dashboard、本地通知

**明确不做（免费版）**

- 自然语言对话界面
- 依赖网络的 AI

### 付费「军师对话」范围

**只做输入理解（NLU）**，把用户口语映射为 App 已有能力可消费的参数，并生成有温度的展示文案。

| 用户可能说 | 模型理解后 | 实际执行 |
|------------|------------|----------|
| 「今晚想吃酸辣的外卖」 | `mood = "酸辣"` + 外卖意向 | `DecisionEngine.tonightDecision(..., mood:)` |
| 「青菜快坏了怎么办」 | 识别库存/临期关切 | 展示路线1结果 + 军师口吻的 `detail` 润色 |
| 「记一下昨天吃了老乡鸡，四星，偏咸」 | 结构化 `MealLog` 草稿 | 用户确认后 **写入 SwiftData**（非模型直接改库） |
| 「冰箱里还有五花肉吗」 | 查询意图 | 读本地 `FoodItem` 列表，用模型组织回答（数据仍来自 SwiftData） |

**情绪价值（允许、鼓励）**

- 对决策结果做简短、幽默、安慰向的复述（如临期清库存时的「再不吃就真肉疼了」）。
- 饭点焦虑时的共情开场/收尾（一两句，不冗长）。
- 不推荐虚假菜品、不编造用户未记录的店名；推荐店名 **必须来自** `MealLog` 或引擎输出。

**明确不做（付费对话）**

- 用模型重新决定「今晚吃啥」（决策权始终在 `DecisionEngine`）。
- 云端大模型、账号登录、聊天历史上云。
- 通用百科式闲聊（非饭点/饮食 topic 礼貌引导回主题）。
- 自动静默写入数据库（须经用户确认或明确的结构化动作）。

### 付费功能前置条件

| 项 | 要求 |
|----|------|
| 系统 | iOS 26+（Foundation Models 可用版本，随工程升级） |
| 设备 | 支持 Apple Intelligence 的设备 |
| 用户 | 系统设置中已开启 Apple Intelligence |
| 离线 | 支持；不依赖网络即可完成对话与理解 |
| 不可用时的 UX | 展示说明 + 引导使用免费 MVP 表单/按钮，**不崩溃、不阻塞免费功能** |

### 架构关系

```mermaid
flowchart TB
  subgraph free [免费 MVP]
    UI[SwiftUI 表单与列表]
    SD[(SwiftData)]
    DE[DecisionEngine]
    UI --> SD
    UI --> DE
    DE --> SD
  end
  subgraph pro [付费 军师对话]
    Chat[对话 UI]
    FM[Foundation Models 本机]
    Parser[结构化意图 / Generable]
    Copy[情绪文案生成]
    Chat --> FM
    FM --> Parser
    FM --> Copy
    Parser --> DE
    Parser --> SD
    DE --> Copy
    Copy --> Chat
  end
```

**数据流（付费）**

1. 用户输入自然语言。
2. Foundation Models 输出 **结构化意图**（如 `TonightIntent`、`MealLogDraft`），使用 `@Generable` 或 Tool Calling 读取/建议本地数据。
3. App 调用既有 `DecisionEngine` 或 SwiftData API。
4. 可选：模型对引擎返回的 `MealDecision` 做 **口吻润色**（不改动 `action` / `suggestedName` 等事实字段）。
5. 写入类操作 → 确认 sheet → `ModelContext.save()`。

### 商业化（待产品细化）

- 形态：一次性解锁或订阅（StoreKit 2），**待定**。
- 免费试用：可选「首周对话」或按次数，**待定**。
- 审核表述：强调 on-device、饮食助手、非医疗建议、决策由用户本地数据与规则引擎产生。

## 真实痛点

1. 冰箱冷藏蔬菜放烂、冷冻肉/主食放几个月忘记吃。
2. 饭点打开外卖软件反复选同几家，决策疲劳。

## 非功能需求

- **100% 本地**：SwiftData `ModelContainer` 持久化；付费 AI 亦不走自建服务器。
- **隐私**：无第三方 LLM SDK、无饮食数据上云；无账号体系（MVP）。
- **平台**：
  - 免费 MVP：iOS **17.0+**（SwiftData）
  - 付费军师对话：iOS **26.0+** + Apple Intelligence（Foundation Models）
- **网络**：核心功能与付费对话均 **无需联网**；仅 IAP 校验可能需要网络（系统行为）。

## 用户故事（路线图）

| 阶段 | 层级 | 能力 |
|------|------|------|
| 第一步（已完成） | 免费 | 数据模型、决策引擎、Mock 数据 |
| 第二步 | 免费 | 库存列表、饭点决策卡片、记一笔表单 |
| 第三步 | 免费 | `isDiscarded` 肉疼统计 Dashboard |
| 第四步 | 免费 | 本地临期通知、Widget |
| 第五步 | 付费 | Foundation Models 对话 UI、意图解析、决策文案润色 |
| 第六步 | 付费 | StoreKit 解锁、Apple Intelligence 不可用降级 |

## 数据模型

### StorageLocation（存储位置）

- `refrigerated` — 冷藏
- `frozen` — 冷冻
- `pantry` — 常温储物

### FoodKind（食材种类）

- `vegetable` / `meat` / `staple` / `other`

### MealType（就餐方式）

- `homeCooked` — 自己做
- `delivery` — 点外卖
- `dineOut` — 出去吃

### FoodItem

| 字段 | 类型 | 说明 |
|------|------|------|
| id | UUID | 主键 |
| name | String | 食材名称 |
| location | StorageLocation | 存放位置 |
| kind | FoodKind | 种类（路线1区分蔬菜） |
| purchaseDate | Date | 购买日期 |
| expiryDate | Date | 过期日期 |
| isDiscarded | Bool | 已浪费，默认 false |
| isConsumed | Bool | 已消耗，默认 false |

**计算属性**

- `remainingDays` — 距过期天数（过期为负）
- `daysInStorage` — 已存放天数（purchaseDate 起算）
- `isUrgentRefrigeratedVegetable` — 冷藏蔬菜且 remainingDays ≤ 2
- `isUrgentFrozen` — 冷冻且 daysInStorage > 30
- `isInventoryUrgent` — 以上任一

### MealLog

| 字段 | 类型 | 说明 |
|------|------|------|
| id | UUID | 主键 |
| name | String | 菜名或店名 |
| type | MealType | 就餐方式 |
| date | Date | 就餐时间 |
| rating | Int | 1–5 星 |
| tags | [String] | 口味标签 |
| consumedIngredients | [FoodItem]? | 自制时关联消耗的食材 |

## 决策引擎（DecisionEngine）

### 有效库存

`isConsumed == false && isDiscarded == false`

### 路线 1 — 清库存优先

扫描紧急冷藏蔬菜（remainingDays ≤ 2）或冷冻过久（daysInStorage > 30）→ 强力推荐 **自己做**，附中文提示。

### 路线 2 — 外卖反疲劳

- 疲劳集：近 3 天所有外卖/外出记录的 name + tags
- 候选：15 天前～3 天前、rating ≥ 4、不在疲劳集 → 随机推荐
- 降级：15 天内高评分但 name 不在近 3 天 name 列表

### 路线 3 — 口味意向

传入 mood（如「酸辣」）：
- 含「外卖」「外送」→ 跳过路线1，走外卖候选 + tag 过滤
- 否则路线1优先；无紧急库存则按 mood 过滤路线2候选
- tag/name 子串匹配（不区分大小写）

### 主入口

`DecisionEngine.tonightDecision(items:logs:mood:)`

## 目录结构

```
MealStrategist/
├── SPEC.md
├── MealStrategist.xcodeproj
└── MealStrategist/
    ├── MealStrategistApp.swift
    ├── ContentView.swift
    ├── Models/DataModel.swift
    ├── Engine/DecisionEngine.swift
    ├── Mock/MockData.swift
    ├── Pro/                          # 第五步起（付费）
    │   ├── AdvisorChatView.swift
    │   ├── AdvisorIntent.swift       # @Generable 结构化意图
    │   └── FoundationModelsService.swift
    └── Store/                        # 第六步起
        └── ProUnlockManager.swift    # StoreKit 2
```

## 付费模块接口约定（实现时遵循）

```swift
// 意图解析：只产出参数，不产出最终决策
struct TonightIntent: Codable {
    var mood: String?
    var prefersDelivery: Bool
}

// 服务边界示例
enum FoundationModelsService {
  /// 解析用户输入 → 调引擎 → 返回事实决策 + 可选润色文案
  static func advise(
    userMessage: String,
    items: [FoodItem],
    logs: [MealLog]
  ) async throws -> AdvisorResponse
}

struct AdvisorResponse {
  let decision: MealDecision      // 来自 DecisionEngine，不可被模型改写 action
  let friendlyMessage: String     // 情绪价值展示层
}
```

---

*文档版本：含免费 MVP + 付费 Foundation Models 军师对话分层（2026-05）。*
