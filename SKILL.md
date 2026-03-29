---
name: video-analyzer
version: 1.0.3
description: 智能视频分析工具 - 优先提取字幕，支持Bilibili AI字幕，提供标准化报告模板，无字幕时使用 Faster-Whisper 语音转录
homepage: https://github.com/openclaw/workspace
author: CEOTony
metadata:
  {
    "openclaw":
      {
        "emoji": "🎬",
        "requires": { "bins": ["yt-dlp", "python3"] },
        "install":
          [
            {
              "id": "pip",
              "kind": "pip",
              "packages": ["yt-dlp", "faster-whisper"],
              "label": "Install video-analyzer dependencies",
            },
          ],
      },
  }
---

# Video Analyzer - 智能视频分析工具

一个智能的视频分析工具，Bilibili视频优先提取官方字幕，其他平台优先使用原生字幕，仅当所有方法都失败时才使用 Faster-Whisper 进行语音转录。

## 核心特性

- 🎯 **智能字幕策略**: Bilibili优先提取官方字幕，其他平台优先原生字幕，最后才用Faster-Whisper
- 📜 **字幕完整性保证**: 报告包含 90%+ 视频原声字幕内容，确保信息不丢失
- 🥇 **Bilibili AI字幕**: 支持 B站 AI生成字幕 (`ai-zh`, `ai-en` 等)，自动使用浏览器Cookie获取
- 🍪 **浏览器Cookie支持**: 自动检测 Chrome/Safari/Edge Cookie，无需手动导出
- 🔄 **智能降级**: yt-dlp + Cookie → MCP浏览器自动化 → Faster-Whisper 三级降级策略
- ⚡ **本地转录**: 使用 Faster-Whisper，速度快、隐私性好、无需 API 费用
- 🌍 **多语言支持**: 支持 100+ 种语言的自动检测和转录
- 📊 **完整分析**: 自动生成视频内容摘要、关键词提取、商业洞察
- 🔒 **隐私优先**: 音频本地处理，不上传至第三方服务

## 工作流程

```
视频链接
    ↓
Step 1: 识别平台
    ├── Bilibili → 直接提取官方字幕 (优先)
    ├── YouTube → 检查原生字幕
    └── 其他平台 → 检查原生字幕
    
Step 2: 检查原生字幕
    ├── 有字幕 → 直接提取文本
    └── 无字幕 → Step 3
    
Step 3: 下载音频 (yt-dlp)
    ↓
Step 4: Faster-Whisper 转录 (最后手段)
    ↓
Step 5: 完整性检查 (确保字幕覆盖率 ≥90%)
    ↓
Step 6: 生成分析报告
```

### 字幕提取策略

**优先级顺序** (从上到下，尽可能避免使用转录):

1. **Bilibili 官方/AI字幕** (最高优先级)
   - **方式A**: 使用 yt-dlp + 浏览器Cookie 获取 AI生成字幕 (`ai-zh`, `ai-en` 等)
   - **方式B**: 使用 MCP浏览器自动化 获取字幕 (Cookie方式失败时自动降级)
   - B站 AI字幕准确率 85-95%，支持6种语言自动翻译
   - 需要登录状态，自动尝试从 Chrome/Safari/Edge 获取Cookie

2. **YouTube 原生字幕**
   - 提取上传者提供的字幕
   - 支持 YouTube 自动生成的字幕

3. **其他平台原生字幕**
   - 检查并提取平台提供的字幕

4. **Faster-Whisper 本地转录** (最后手段)
   - 仅当所有平台字幕都无法获取时使用
   - 使用 medium/large-v3 模型确保高准确率
   - 自动检测转录完整性，低于 90% 时发出警告

### Bilibili 字幕获取流程

```
Bilibili 视频链接
    ↓
尝试 yt-dlp + 浏览器Cookie
    ├── 成功 → 下载 AI字幕 (ai-zh/ai-en/ai-ja/...)
    └── 失败 → 降级到 MCP浏览器自动化
                    ↓
            使用 agent-browser 打开页面
                    ↓
            从页面API获取字幕URL
                    ↓
            下载并解析字幕内容
                    ↓
            失败 → 使用 Faster-Whisper 转录
```

### 字幕覆盖率保证

本工具承诺生成的报告中包含 **90% 以上** 的视频原声字幕内容：

- **Bilibili 官方字幕**: 直接提取，100% 完整，100% 准确
- **其他原生字幕**: 直接提取，100% 完整
- **Faster-Whisper 转录**: 仅作为最后手段，使用 medium/large-v3 模型确保高准确率
- **质量验证**: 自动检测转录完整性，低于 90% 时发出警告
- **多语言优化**: 针对中文、英文优化，确保专业术语准确

## 使用方法

### 基础用法

```bash
# 分析 Bilibili 视频
analyze-video "https://www.bilibili.com/video/BV1RxPQzcEQj/"
# 输出: ~/Documents/视频分析/OpenClaw养虾指南_Bilibili.md

# 分析 YouTube 视频
analyze-video "https://www.youtube.com/watch?v=VIDEO_ID"
# 输出: ~/Documents/视频分析/视频标题_Youtube.md

# 指定输出格式
analyze-video "URL" --format markdown
analyze-video "URL" --format json
```

### 输出示例

```
/Users/jruth/Documents/视频分析/
├── OpenClaw养虾指南_Bilibili.md       # B站视频报告
├── GPT-5发布会_Youtube.md              # YouTube视频报告
├── AI教程合集_Bilibili.json            # JSON格式报告
└── 产品评测_Douyin.md                  # 抖音视频报告
```

### Python API

```python
from video_analyzer import analyze_video

# 分析视频
result = analyze_video(
    url="https://www.youtube.com/watch?v=VIDEO_ID",
    model="base",  # tiny/base/small/medium/large-v3
    language="auto",  # 自动检测语言
    output_format="markdown"
)

print(result.transcript)
print(result.summary)
print(result.analysis)
```

## 模型选择

| 模型 | 参数 | 速度 | 内存 | 适用场景 |
|------|------|------|------|----------|
| `tiny` | 39M | 最快 | ~150MB | 快速测试 |
| `base` | 74M | 快 | ~250MB | 日常使用 ✅ |
| `small` | 244M | 中等 | ~750MB | 更高准确率 |
| `medium` | 769M | 慢 | ~1.5GB | 专业场景 |
| `large-v3` | 1550M | 最慢 | ~3GB | 最高质量 |

## 配置

### 输出规范

**视频存放位置**: `/Users/jruth/Documents/视频分析/`

**文件命名规则**: `视频名称+来源网站`
- Bilibili 视频: `视频标题_Bilibili.md`
- YouTube 视频: `视频标题_Youtube.md`

**示例**:
```
/Users/jruth/Documents/视频分析/
├── OpenClaw养虾指南_Bilibili.md
├── GPT-5发布会_Youtube.md
└── AI教程合集_Bilibili.json
```

### 环境变量

```bash
# 默认转录模型
export VIDEO_ANALYZER_MODEL=base

# 输出目录 (默认: ~/Documents/视频分析)
export VIDEO_ANALYZER_OUTPUT_DIR="/Users/jruth/Documents/视频分析"

# Faster-Whisper 计算类型 (int8/float16)
export WHISPER_COMPUTE_TYPE=int8
```

### 配置文件

`~/.config/video-analyzer/config.json`:

```json
{
  "default_model": "base",
  "compute_type": "int8",
  "beam_size": 5,
  "output_format": "markdown",
  "hotwords": ["OpenClaw", "GitHub", "AI Agent"],
  "post_process": {
    "correct_proper_nouns": true,
    "use_llm_correction": true
  }
}
```

## 与 summarize skill 对比

| 特性 | video-analyzer | summarize skill |
|------|----------------|-----------------|
| **转录方式** | 本地 Faster-Whisper | 外部 API (Gemini/GPT) |
| **成本** | 免费 | 按 API 调用付费 |
| **隐私** | 本地处理 ✅ | 上传至第三方 |
| **离线使用** | ✅ 支持 | ❌ 需网络 |
| **准确性** | 良好 (可升级模型) | 通常更高 |
| **使用门槛** | 需安装配置 | 即开即用 |

## 最佳实践

### 1. 隐私敏感内容

对于敏感视频，使用本地转录：

```bash
analyze-video "URL" --local-only --model small
```

### 2. 批量处理

```bash
# 批量分析视频列表
analyze-batch videos.txt --model base --parallel 3
```

### 3. 后处理优化

转录完成后使用 LLM 校正专有名词：

```bash
analyze-video "URL" --correct-names --llm-model gemini-3-flash
```

## 依赖安装

### macOS

```bash
# 安装 Python 依赖
python3 -m venv ~/.openclaw/venv
source ~/.openclaw/venv/bin/activate
pip install yt-dlp faster-whisper

# 安装 FFmpeg (音频处理)
brew install ffmpeg
```

### Linux

```bash
pip install yt-dlp faster-whisper
sudo apt install ffmpeg
```

## 故障排除

### 问题: Bilibili AI字幕无法下载 ("Subtitles are only available when logged in")

**原因**: B站 AI字幕需要登录状态才能获取

**解决方案1 - 使用浏览器Cookie (推荐)**:
```bash
# 自动检测 Chrome Cookie
yt-dlp --cookies-from-browser chrome --list-subs "B站视频URL"

# 或指定其他浏览器
yt-dlp --cookies-from-browser safari --list-subs "B站视频URL"
yt-dlp --cookies-from-browser edge --list-subs "B站视频URL"
```

**解决方案2 - 导出Cookie文件**:
1. 安装浏览器扩展 "Get cookies.txt LOCALLY"
2. 登录 Bilibili 后导出 cookies.txt
3. 使用 `--cookies cookies.txt` 参数

**解决方案3 - MCP浏览器自动化 (备选)**:
当 yt-dlp + Cookie 失败时，自动使用 agent-browser 通过浏览器自动化获取字幕

### Bilibili AI字幕语言代码

| 代码 | 语言 | 说明 |
|------|------|------|
| `ai-zh` | 中文 | AI生成中文字幕 |
| `ai-en` | 英文 | AI生成英文字幕 |
| `ai-ja` | 日文 | AI生成日文字幕 |
| `ai-es` | 西班牙文 | AI生成西班牙文字幕 |
| `ai-ar` | 阿拉伯文 | AI生成阿拉伯文字幕 |
| `ai-pt` | 葡萄牙文 | AI生成葡萄牙文字幕 |

### 问题: 模型下载慢

**解决**: 设置 Hugging Face 镜像

```bash
export HF_ENDPOINT=https://hf-mirror.com
```

### 问题: 转录内存不足

**解决**: 使用更小的模型或 INT8 量化

```bash
analyze-video "URL" --model tiny --compute-type int8
```

### 问题: 专有名词识别错误

**解决**: 添加热词词典

```json
{
  "hotwords": ["OpenClaw", "GitHub", "Faster-Whisper"]
}
```

## 报告模板

video-analyzer 提供标准化的视频分析报告模板，帮助生成高质量、结构化的分析报告。

### 模板位置

`templates/report_template.md`

### 模板特点

- **标准化结构**：包含综合评价、核心亮点、详细分析、改进建议、使用建议、总结展望
- **评分体系**：技术深度(30%)、用户体验(25%)、应用价值(25%)、生态贡献(20%)
- **多维度分析**：技术架构、用户体验、应用案例、竞品对比
- **可扩展性**：支持根据视频类型调整分析重点

### 评分标准

| 维度 | 权重 | 9-10分标准 | 7-8分标准 |
|------|------|-----------|-----------|
| 技术深度 | 30% | 原理透彻，架构清晰，有创新 | 讲解完整，深度一般 |
| 用户体验 | 25% | 零门槛，自然交互，全程流畅 | 有良好引导，部分需学习 |
| 应用价值 | 25% | 解决核心痛点，效果显著 | 有价值，效果一般 |
| 生态贡献 | 20% | 官方认可，社区活跃 | 有一定社区基础 |

### 使用示例

```bash
# 分析视频并生成报告
analyze-video "视频URL" --template full

# 输出报告到指定目录
analyze-video "视频URL" --output-dir ~/Documents/视频分析报告
```

## 更新日志

### v1.0.3 (2026-03-27) - 报告模板系统

- ✅ **标准化报告模板**: 提供高质量视频分析报告模板
- ✅ **多维度评分体系**: 技术/体验/应用/生态四维评分
- ✅ **最佳实践参考**: 基于高分报告提取的模板结构
- ✅ **可扩展框架**: 支持不同视频类型的定制化分析

### v1.0.2 (2026-03-27) - Bilibili AI字幕支持增强

- ✅ **Bilibili AI字幕完整支持**: 通过 `--cookies-from-browser` 获取 B站 AI生成字幕
- ✅ **新增 B站字幕语言代码**: 支持 `ai-zh`(中文), `ai-en`(英文), `ai-ja`(日文) 等
- ✅ **浏览器 Cookie 自动检测**: 自动尝试 Chrome/Safari/Edge 等浏览器 Cookie
- ✅ **智能降级策略**: yt-dlp + Cookie → MCP浏览器自动化 → Faster-Whisper 转录
- ✅ **用户友好错误提示**: 清晰的登录提示和解决方案指引

### v1.0.1 (2026-03-26)

- ✅ **Bilibili 优先策略**: Bilibili 视频直接提取官方字幕，无需转录
- ✅ **字幕提取优先级**: Bilibili官方 > 其他原生字幕 > Faster-Whisper (最后手段)
- ✅ 规范输出目录: `~/Documents/视频分析/`
- ✅ 规范文件命名: `视频名称+来源网站` (如 `OpenClaw养虾指南_Bilibili.md`)
- ✅ 支持平台自动识别: Bilibili、YouTube、Douyin、Tiktok
- ✅ 报告头部增加视频元信息（标题、UP主、平台、时长）
- ✅ **字幕覆盖率保证**: 报告包含 90%+ 视频原声字幕内容
- ✅ 自动模型升级: 无字幕时自动使用 medium 模型确保转录质量
- ✅ 覆盖率检测与警告: 低于 90% 时自动提示

### v1.0.0 (2026-03-25)

- ✅ 初始版本发布
- ✅ 集成 yt-dlp 音频下载
- ✅ 集成 Faster-Whisper 本地转录
- ✅ 智能字幕策略（优先原生字幕）
- ✅ 多语言自动检测
- ✅ Markdown/JSON 报告生成

## 相关资源

- [Faster-Whisper GitHub](https://github.com/SYSTRAN/faster-whisper)
- [yt-dlp 文档](https://github.com/yt-dlp/yt-dlp)
- [OpenAI Whisper](https://github.com/openai/whisper)

---

**维护者**: CEOTony 👑  
**许可证**: MIT
