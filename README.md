# 🎬 Video Analyzer

<p align="center">
  <img src="https://img.shields.io/badge/OpenClaw-Skill-blue" alt="OpenClaw Skill">
  <img src="https://img.shields.io/badge/version-2.0.0-green" alt="Version">
  <img src="https://img.shields.io/badge/license-MIT-yellow" alt="License">
</p>

智能视频分析工具 - 优先提取字幕，支持 Bilibili AI 字幕，提供标准化报告模板。

## ✨ 核心特性

- 🎯 **智能字幕策略**: Bilibili 优先提取官方字幕，其他平台优先原生字幕
- 🥇 **Bilibili AI 字幕**: 支持 B站 AI 生成字幕 (`ai-zh`, `ai-en` 等)
- 🍪 **浏览器 Cookie 支持**: 自动检测 Chrome/Safari/Edge Cookie
- 🔄 **智能降级**: yt-dlp + Cookie → MCP 浏览器自动化 → Faster-Whisper 转录
- ⚡ **本地转录**: 使用 Faster-Whisper，速度快、隐私性好
- 🌍 **多语言支持**: 支持 100+ 种语言的自动检测和转录
- 📊 **完整分析**: 自动生成视频内容摘要、关键词提取、商业洞察
- 🔒 **隐私优先**: 音频本地处理，不上传至第三方服务

## 🚀 快速开始

### 安装

```bash
# 克隆仓库
git clone https://github.com/shizheh-afk/openclaw-video-analyzer.git
cd openclaw-video-analyzer

# 添加到 PATH
export PATH="$PATH:$(pwd)"
```

### 基础用法

```bash
# 分析 Bilibili 视频
video-analyzer analyze "https://www.bilibili.com/video/BV1RxPQzcEQj/"

# 分析 YouTube 视频（详细模式）
video-analyzer analyze "https://www.youtube.com/watch?v=VIDEO_ID" --detailed

# 快速摘要模式（推荐长视频）
video-analyzer analyze "https://www.youtube.com/watch?v=VIDEO_ID" --summary
```

## 📋 命令说明

| 命令 | 描述 | Token 使用 |
|------|------|-----------|
| `analyze <url>` | 标准模式分析 | ~3K-5K tokens/min |
| `analyze <url> --detailed` | 详细模式（含完整字幕） | ~6K+ tokens/min |
| `analyze <url> --summary` | 快速摘要 | ~1K tokens/min |
| `subtitles <url>` | 检查可用字幕 | - |
| `metadata <url>` | 提取视频元数据 | - |

## 📊 报告输出

所有报告保存到: `~/Documents/视频分析/`

**文件命名规则**: `{视频标题}_{platform}.md`

**报告包含**:
1. 视频基本信息
2. 内容概述
3. 视频结构概览（分段）
4. 详细分段分析
5. 核心内容提取摘要
6. 学习价值评估
7. 批判性分析
8. 结论与行动计划

## 🛠️ 依赖安装

### macOS

```bash
# 安装 Python 依赖
pip3 install yt-dlp faster-whisper

# 安装 FFmpeg
brew install ffmpeg
```

### Linux

```bash
pip3 install yt-dlp faster-whisper
sudo apt install ffmpeg
```

## 🔧 故障排除

### Bilibili AI 字幕无法下载

```bash
# 使用浏览器 Cookie
yt-dlp --cookies-from-browser chrome --list-subs "B站视频URL"
```

### 模型下载慢

```bash
export HF_ENDPOINT=https://hf-mirror.com
```

## 📖 工作流程

```
视频链接
    ↓
Step 1: 识别平台
    ├── Bilibili → 直接提取官方字幕
    ├── YouTube → 检查原生字幕
    └── 其他平台 → 检查原生字幕
    ↓
Step 2: 智能字幕提取
    ↓
Step 3: 多轮深度分析
    ↓
Step 4: 生成结构化报告
```

## 🤝 贡献

欢迎提交 Issue 和 Pull Request！

## 📄 许可证

本项目采用 [MIT License](LICENSE) 开源许可证。

## 🙏 致谢

- [yt-dlp](https://github.com/yt-dlp/yt-dlp) - 视频下载工具
- [Faster-Whisper](https://github.com/SYSTRAN/faster-whisper) - 本地语音转录
- [OpenAI Whisper](https://github.com/openai/whisper) - 语音识别模型

---

<p align="center">
  Made with ❤️ for OpenClaw
</p>
