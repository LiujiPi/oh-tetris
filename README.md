# Block Stack · 俄罗斯方块

一个用 **HarmonyOS ArkTS / ArkUI** 从零实现的俄罗斯方块小游戏（包名 `com.logee.blockstack`）。
纯 Canvas 自绘棋盘 + 自研音效系统，无任何第三方依赖。

<p align="center">
  <b>标准模式</b>：7 种经典方块 &nbsp;|&nbsp; <b>高难度模式</b>：额外加入 U 形与 + 字形方块
</p>

---

## 功能特性

### 玩法
- **标准模式**：I / O / T / S / Z / J / L 七种经典方块。
- **高难度模式**：在七种方块基础上加入 **U 形**（粉色）与 **+ 字形**（黄绿色）两种 5 格方块，
  每轮 7-bag 有 55% 概率额外插入 1 个特殊块（U / + 各半），出现频率约为 1/13，
  既提高难度又不至于无法存活。
- **难度开关**：右侧信息栏「最高」下方的左右滑动开关，实时显示当前模式（标准 / 高难度）；
  仅在**未开始 / 已结束**时可切换，游戏中与暂停时自动置灰；切换后立即回到「准备开始」。
- **7-bag 随机**：每 7 个方块为一轮洗牌，避免长时间不出某种方块。

### 操作与手感
- 左右移动支持**长按连发**（按住 260ms 后每 80ms 移动一次）。
- 旋转带简易踢墙（`0, -1, +1, -2, +2` 依次尝试）。
- **硬降**带逐格下落动画，落地瞬间播放落地音效。
- **落点预览（Ghost）**：用描边实时显示当前方块将要落下的位置。
- 暂停 / 继续 / 重开，随时开关音效。

### 视觉与音效
- 棋盘、下一块预览均为 ArkUI `Canvas` 自绘，格子带高光与底部阴影，呈立体块感。
- 消行时触发**碎片飞散 + 白屏闪烁**特效（`ShatterEffect`）。
- 破纪录时播放烟花粒子动画（`Fireworks`）+ 掌声音效。
- 音效系统（`AudioManager`）：短音效走 `media.SoundPool`（低延迟、可叠加），
  长音频与 BGM 走 `media.AVPlayer`；移动作动做了节流避免连发时音效糊在一起。
- 3D 立体圆形按键（`ThreeDCircleButton`），带渐变、投影与按压回弹。

### 数据持久化
- 最高分按模式**分开记录**：标准 `tetris_best_score`、高难度 `tetris_best_score_hard`，
  通过 `PersistentStorage` + `@StorageLink` 持久化，杀进程重进不丢失。

---

## 计分规则

| 项目 | 分值 |
| --- | --- |
| 消 1 行 | 100 × 当前等级 |
| 消 2 行 | 300 × 当前等级 |
| 消 3 行 | 500 × 当前等级 |
| 消 4 行 | 800 × 当前等级 |
| 硬降 | 下落格数 × 2 |

- 每消 10 行升 1 级。
- 自动下落间隔：`850 - (等级 - 1) × 70` 毫秒，下限 150ms；界面速度倍率 = `850 / 间隔`。
- 最高难度下速度曲线与标准模式一致（仅方块种类不同）。

---

## 界面结构

```
┌─────────────────────────────────────────┐
│ 俄罗斯方块  BLOCK STACK    ×1.0  [🔊]   │  状态栏：速度倍率 + 音效开关
├───────────────────────┬─────────────────┤
│                       │  下一个         │
│                       │  ┌───────────┐  │
│        游戏棋盘        │  │  预览 Canvas│  │
│      10 × 20 格        │  └───────────┘  │
│   （Canvas + 遮罩层）   │   分数 / 行数    │
│                       │   等级 / 最高    │
│                       │   [开关] 高难度  │  难度切换
├───────────────────────┴─────────────────┤
│  [←][→]  [重开][开始/暂停]   [旋转][硬降] │  3D 圆形按键
└─────────────────────────────────────────┘
```

---

## 项目结构

```
MyFirstApp/
├── AppScope/
│   ├── app.json5                       # 应用信息：bundleName / 版本号
│   └── resources/                      # 应用图标、应用名
├── entry/
│   └── src/main/
│       ├── ets/
│       │   ├── pages/Index.ets         # 唯一页面：布局、渲染调度、输入、状态同步
│       │   ├── game/
│       │   │   ├── TetrisModel.ets     # 游戏内核：形状表、7-bag、碰撞、消行、计分
│       │   │   ├── ShatterEffect.ets   # 消行碎片粒子
│       │   │   └── Fireworks.ets       # 破纪录烟花粒子
│       │   ├── audio/AudioManager.ets  # SoundPool / AVPlayer 音效与 BGM
│       │   ├── components/
│       │   │   └── ThreeDCircleButton.ets # 3D 立体圆形按键（支持长按连发）
│       │   ├── entryability/EntryAbility.ets
│       │   └── entrybackupability/EntryBackupAbility.ets
│       ├── resources/
│       │   ├── base/                   # 图片、颜色、字符串
│       │   └── rawfile/                # bgm.wav / sfx_*.wav 音频资源
│       └── module.json5
├── build-profile.json5                 # 构建配置（签名需自行配置，见下）
├── oh-package.json5
└── hvigorfile.ts
```

### 核心类速览

| 类 / 文件 | 职责 |
| --- | --- |
| `TetrisGame`（`TetrisModel.ets`） | 棋盘状态、形状数据（按方块种类变长的 `KIND_CELLS` 索引）、7-bag 随机、`canPlace` 碰撞检测、旋转踢墙、锁定与消行计分、`hardMode` 特殊方块池 |
| `Index`（`pages/Index.ets`） | 定时器调度（自动下落 / 硬降动画 / 特效循环）、Canvas 绘制、输入分发、HUD 与难度开关、最高分落库 |
| `AudioManager` | 9 种短音效 + BGM，支持整体静音、暂停/恢复 BGM、资源释放 |
| `ShatterSystem` / `FireworksSystem` | 纯数学粒子系统，与渲染解耦，`update()` 推进一帧 |
| `ThreeDCircleButton` | 可复用的 3D 按键组件，按住可触发 `onAction` + 周期性 `onRepeat` |

---

## 环境要求

- **DevEco Studio**（支持 HarmonyOS API 20+ 的版本）
- HarmonyOS SDK：`compatibleSdkVersion 6.1.1(24)`，`targetSdkVersion 26.0.1`
- 运行时：HarmonyOS 手机（Stage 模型）

## 构建与运行

```bash
# 1. 安装依赖（可选，本项目无三方依赖）
ohpm install

# 2. 构建
devecocli build

# 3. 安装并启动到设备
devecocli run --skip-build --device <设备序列号或名称>
```

> **签名**：仓库中的 `build-profile.json5` 已移除个人证书路径与口令，直接构建会提示签名缺失。
> 请在 DevEco Studio 中通过 **Project Structure → Signing Configs** 勾选 *Automatically generate signature*
> 生成本机调试签名，或填入自己的 `.p12 / .cer / .p7b`。
> 若是命令行构建，也可在 `.sign/sign-config.json5`（已在 `.gitignore` 中）配置签名。

### 权限

应用**不申请任何系统权限**，仅使用应用内 `rawfile` 音频资源播放音效与 BGM。

---

## 说明

- `entry/src/main/resources/rawfile/bgm.wav` 体积约 6.7MB（未压缩 WAV），如需发布可转码为
  较低码率的音频以减小包体。
- 当前只适配 `phone` 设备类型，未做平板 / 折叠屏的多列布局适配。

## 版本历史

| 版本 | 内容 |
| --- | --- |
| 1.0.0 | 基础玩法：7 种方块、消行计分、最高分持久化、音效与 BGM |
| 1.0.1 | 性能与手感优化；硬降落地音效改为方块落到位时触发 |
| 1.0.2 | 新增高难度模式（U 形 / + 字形方块）、难度切换开关、最高分按模式分开记录 |
