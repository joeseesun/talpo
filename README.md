# Voco

极简 macOS 语音听写、AI 改写与朗读工具，使用 **Blood**（`v0.0.30`）原生 GUI + 轻量 Objective-C/C FFI 桥接重写。

## 核心特性

- **菜单栏常驻**：关闭窗口自动收起到菜单栏，不退出进程；支持全局热键（右 ⌥ / 右 ⌘ / Fn，双击锁定）、左键长按（0.5s / 0.8s / 1.5s）、鼠标侧键/中键与四向轻扫手势（↑ 润色 · → 翻译 · ← 保持粘贴 · ↓ 取消）。
- **本机与云端双轨 ASR**：默认 Apple 实时听写 + SherpaONNX SenseVoiceSmall 本机精校；也支持豆包、DeepSeek、通义实时、硅基流动、Groq、OpenAI、智谱 GLM-ASR、阶跃星辰等云端服务。
- **Sip 体系模型与 Agent 配置**：支持 24 款本机 CLI Agent 自动探测、自定义路径选择、并发上限调节（1–6），以及 21 个云端/本地 LLM 预设。
- **Sip 体系 TTS 朗读**：支持系统语音、Edge、豆包、DeepSeek、通义 TTS、OpenAI、小米 MiMo、硅基流动、MiniMax、ElevenLabs 与自定义接口，点击音色即试听。
- **安全与极简**：所有 API Key 仅存 macOS 钥匙串（`ai.qiaomu.voco`），配置文件不含任何密钥。
- **可换解锁图标**：默认使用经典金属 V 图标；听写满 3 次（或点击关于页「已赞赏 · 解锁漫画 V」、连点关于页图标 5 次）即可切换漫画 V 图标。

## 构建与测试

依赖：[Blood `v0.0.30`](https://blood-lang.org/)（默认安装于 `~/.local/blood`）与 macOS Apple Silicon。

```sh
bash test.sh      # blood check && blood test && blood lint
bash build.sh     # 构建并签名 build/Voco.app
open build/Voco.app
```

## 目录结构

- `package.blood` — Blood 包清单（依赖 `ui`、`ui.app`，macOS 原生框架与 SherpaONNX 静态库）
- `src/` — Blood 核心逻辑与极简原生 UI（`core`, `presets`, `config`, `agents`, `services`, `bridge`, `types`, `ui_views`, `main`）
- `native/` — 轻量 macOS 原生桥接（`voco_bridge.h`, `voco_asr.c`, `voco_mac.m`）
- `assets/` — 默认金属 V 图标、可解锁漫画 V 图标、公众号与咖啡赞赏二维码
- `Native/` — SherpaONNX 头文件、资源准备脚本与第三方声明
