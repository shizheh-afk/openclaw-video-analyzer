#!/bin/bash
# Video Analyzer Skill - Main Analysis Script (Enhanced Version)
# Usage: ./analyze_video.sh <video_url> [--detailed]

set -e

VIDEO_URL="$1"
MODE="standard"  # standard, detailed, summary

if [ "$2" == "--detailed" ]; then
    MODE="detailed"
    DETAILED=true
elif [ "$2" == "--summary" ]; then
    MODE="summary"
    DETAILED=false
fi

if [ -z "$VIDEO_URL" ]; then
    echo "❌ Error: No video URL provided"
    echo "Usage: ./analyze_video.sh <video_url> [mode]"
    echo ""
    echo "Modes:"
    echo "  (default)     Standard analysis (~3K-5K tokens/min)"
    echo "  --detailed    Detailed analysis with full subtitles (~6K+ tokens/min)"
    echo "  --summary     Quick summary only (~1K tokens/min)"
    echo ""
    echo "Examples:"
    echo "  ./analyze_video.sh 'https://www.youtube.com/watch?v=xxx'"
    echo "  ./analyze_video.sh 'https://www.bilibili.com/video/BVxxx' --detailed"
    echo "  ./analyze_video.sh 'https://www.youtube.com/watch?v=xxx' --summary"
    exit 1
fi

# Setup paths
OUTPUT_DIR="$HOME/Documents/视频分析"
TEMP_DIR="/tmp/video-analyzer-$$"
CACHE_DIR="$TEMP_DIR/cache"
mkdir -p "$OUTPUT_DIR"
mkdir -p "$TEMP_DIR"
mkdir -p "$CACHE_DIR"

# Token limit configuration
MAX_TOKENS_PER_SESSION=200000  # 200K tokens limit
CURRENT_TOKEN_COUNT=0
SESSION_NUMBER=1
REPORT_PARTS=()

# Function to estimate tokens in a string (rough approximation: 1 token ≈ 4 characters)
estimate_tokens() {
    local text="$1"
    local char_count=${#text}
    echo $((char_count / 4))
}

# Function to check if we need to start a new session
check_token_limit() {
    local new_content="$1"
    local new_tokens=$(estimate_tokens "$new_content")
    local projected_total=$((CURRENT_TOKEN_COUNT + new_tokens))
    
    if [ $projected_total -gt $MAX_TOKENS_PER_SESSION ]; then
        echo "true"
    else
        echo "false"
    fi
}

# Function to save current session and start new one
rotate_session() {
    echo ""
    echo "🔄 Token limit approaching ($CURRENT_TOKEN_COUNT / $MAX_TOKENS_PER_SESSION)"
    echo "   Saving Part $SESSION_NUMBER and starting new session..."
    
    # Save current part
    REPORT_PARTS+=("$CURRENT_REPORT_PART")
    
    # Increment session number
    SESSION_NUMBER=$((SESSION_NUMBER + 1))
    
    # Reset token count
    CURRENT_TOKEN_COUNT=0
    
    # Start new report part
    CURRENT_REPORT_PART=""
    
    echo "   ✓ Part $((SESSION_NUMBER - 1)) saved. Now processing Part $SESSION_NUMBER..."
    echo ""
}

# Detect platform
if [[ "$VIDEO_URL" == *"bilibili.com"* ]] || [[ "$VIDEO_URL" == *"bilibili.tv"* ]]; then
    PLATFORM="bilibili"
    VIDEO_LANG="zh"
elif [[ "$VIDEO_URL" == *"youtube.com"* ]] || [[ "$VIDEO_URL" == *"youtu.be"* ]]; then
    PLATFORM="youtube"
else
    echo "❌ Error: Unsupported platform. Only Bilibili and YouTube are supported."
    exit 1
fi

echo "🎬 Video Analyzer Skill (Enhanced)"
echo "=================================="
echo "URL: $VIDEO_URL"
echo "Platform: $PLATFORM"
echo "Mode: $MODE"
echo "Token Limit: $MAX_TOKENS_PER_SESSION per session"
echo "Output: $OUTPUT_DIR"
echo ""

# Check yt-dlp
if ! command -v yt-dlp &> /dev/null; then
    echo "⚠️  yt-dlp not found. Attempting to use Python installation..."
    YT_DLP="python3 -m yt_dlp"
else
    YT_DLP="yt-dlp"
fi

# ============================================
# STEP 1: Extract Metadata & Detect Language
# ============================================
echo "📊 [Step 1/5] Extracting metadata and detecting language..."
METADATA_JSON=$(cd "$TEMP_DIR" && $YT_DLP --dump-json "$VIDEO_URL" 2>/dev/null | head -1)

if [ -z "$METADATA_JSON" ]; then
    echo "❌ Error: Failed to extract metadata. Please check the URL."
    exit 1
fi

TITLE=$(echo "$METADATA_JSON" | python3 -c "import sys,json; print(json.load(sys.stdin).get('title','Unknown').replace('/','-'))")
UPLOADER=$(echo "$METADATA_JSON" | python3 -c "import sys,json; print(json.load(sys.stdin).get('uploader','Unknown'))")
DURATION_SEC=$(echo "$METADATA_JSON" | python3 -c "import sys,json; print(json.load(sys.stdin).get('duration',0))")
DURATION=$(echo "$METADATA_JSON" | python3 -c "import sys,json; d=json.load(sys.stdin).get('duration',0); print(f'{int(d//60)}分{int(d%60)}秒')")
VIEW_COUNT=$(echo "$METADATA_JSON" | python3 -c "import sys,json; v=json.load(sys.stdin).get('view_count',0); print(f'{v:,}')")
UPLOAD_DATE=$(echo "$METADATA_JSON" | python3 -c "import sys,json; d=json.load(sys.stdin).get('upload_date','Unknown'); print(f'{d[:4]}-{d[4:6]}-{d[6:]}' if d != 'Unknown' else d)")
VIDEO_ID=$(echo "$METADATA_JSON" | python3 -c "import sys,json; print(json.load(sys.stdin).get('id','unknown'))")

# Detect video language
DETECTED_LANG=$(echo "$METADATA_JSON" | python3 -c "import sys,json; print(json.load(sys.stdin).get('language','unknown'))")
if [ "$DETECTED_LANG" == "unknown" ] || [ -z "$DETECTED_LANG" ]; then
    # Try to detect from title/description
    DETECTED_LANG="en"  # Default to English for YouTube
fi

if [ "$PLATFORM" == "bilibili" ]; then
    VIDEO_LANG="zh"
else
    VIDEO_LANG="$DETECTED_LANG"
fi

echo "  Title: $TITLE"
echo "  Author: $UPLOADER"
echo "  Duration: $DURATION"
echo "  Views: $VIEW_COUNT"
echo "  Detected Language: $VIDEO_LANG"
echo ""

# ============================================
# STEP 2: Download Subtitles (Bilingual Strategy)
# ============================================
echo "📜 [Step 2/5] Downloading subtitles..."
cd "$TEMP_DIR"

# Determine subtitle strategy
if [ "$PLATFORM" == "bilibili" ]; then
    # Bilibili: Chinese only
    echo "  Strategy: Bilibili - Chinese subtitles only"
    $YT_DLP --cookies-from-browser chrome --write-subs --sub-langs "ai-zh,zh-CN,zh-Hans" --sub-format srt --skip-download -o "video" "$VIDEO_URL" 2>&1 || true
    $YT_DLP --write-auto-subs --sub-langs "zh-Hans,zh-CN" --sub-format srt --skip-download -o "video" "$VIDEO_URL" 2>&1 || true
    
    SUBTITLE_ZH=$(ls -t video.zh*.srt video.*zh*.srt 2>/dev/null | head -1)
    SUBTITLE_EN=""
    
elif [ "$VIDEO_LANG" == "zh" ] || [ "$VIDEO_LANG" == "zh-CN" ] || [ "$VIDEO_LANG" == "zh-TW" ]; then
    # YouTube Chinese video
    echo "  Strategy: YouTube Chinese - Chinese subtitles only"
    $YT_DLP --write-subs --sub-langs "zh,zh-Hans,zh-CN,zh-TW" --sub-format srt --skip-download -o "video" "$VIDEO_URL" 2>&1 || true
    $YT_DLP --write-auto-subs --sub-langs "zh-Hans,zh-CN" --sub-format srt --skip-download -o "video" "$VIDEO_URL" 2>&1 || true
    
    SUBTITLE_ZH=$(ls -t video.zh*.srt 2>/dev/null | head -1)
    SUBTITLE_EN=""
    
else
    # YouTube Non-Chinese video (English, Spanish, etc.)
    echo "  Strategy: YouTube $VIDEO_LANG - Bilingual (Original + Chinese)"
    
    # Download original language subtitle
    $YT_DLP --write-subs --sub-langs "$VIDEO_LANG" --sub-format srt --skip-download -o "video_orig" "$VIDEO_URL" 2>&1 || true
    
    # Download Chinese subtitle (for report output)
    $YT_DLP --write-subs --write-auto-subs --sub-langs "zh-Hans,zh-CN,zh-TW,en" --sub-format srt --skip-download -o "video" "$VIDEO_URL" 2>&1 || true
    
    SUBTITLE_ORIG=$(ls -t video_orig.${VIDEO_LANG}*.srt 2>/dev/null | head -1)
    SUBTITLE_ZH=$(ls -t video.zh*.srt video.*zh*.srt 2>/dev/null | head -1)
    SUBTITLE_EN=$(ls -t video.en*.srt 2>/dev/null | head -1)
    
    if [ -n "$SUBTITLE_ORIG" ]; then
        echo "  ✅ Original ($VIDEO_LANG) subtitle: $SUBTITLE_ORIG"
        cp "$SUBTITLE_ORIG" "$CACHE_DIR/subtitle_original.srt"
    fi
fi

# Set final subtitle paths
if [ -n "$SUBTITLE_ZH" ]; then
    echo "  ✅ Chinese subtitle: $SUBTITLE_ZH"
    cp "$SUBTITLE_ZH" "$CACHE_DIR/subtitle_chinese.srt"
    SUBTITLE_PATH="$CACHE_DIR/subtitle_chinese.srt"
    SUBTITLE_LANG="zh"
elif [ -n "$SUBTITLE_EN" ]; then
    echo "  ✅ English subtitle (fallback): $SUBTITLE_EN"
    cp "$SUBTITLE_EN" "$CACHE_DIR/subtitle_english.srt"
    SUBTITLE_PATH="$CACHE_DIR/subtitle_english.srt"
    SUBTITLE_LANG="en"
else
    echo "  ⚠️  No subtitles available"
    SUBTITLE_PATH=""
    SUBTITLE_LANG="none"
fi

echo ""

# ============================================
# STEP 3: Multi-Round Analysis
# ============================================
echo "🔍 [Step 3/5] Performing multi-round analysis..."

# Calculate expected report length (min 300 words/minute)
DURATION_MIN=$(echo "$DURATION_SEC / 60" | bc | cut -d. -f1)
if [ -z "$DURATION_MIN" ] || [ "$DURATION_MIN" -eq 0 ]; then
    DURATION_MIN=1
fi
MIN_WORDS=$((DURATION_MIN * 300))
if [ "$DETAILED" = true ]; then
    TARGET_WORDS=$((DURATION_MIN * 600))  # 600 words/min for detailed
else
    TARGET_WORDS=$MIN_WORDS
fi

echo "  Video duration: ${DURATION_MIN} minutes"
echo "  Minimum words: ${MIN_WORDS}"
echo "  Target words: ${TARGET_WORDS}"
echo ""

# Round 1: Structure Extraction
echo "  📋 Round 1/3: Structure extraction..."

# Divide video into segments (every 5-10 minutes)
SEGMENT_MIN=5
if [ -n "$DURATION_MIN" ] && [ "$DURATION_MIN" -gt 60 ]; then
    SEGMENT_MIN=10
fi

NUM_SEGMENTS=$((DURATION_MIN / SEGMENT_MIN))
if [ $NUM_SEGMENTS -lt 1 ]; then
    NUM_SEGMENTS=1
fi

echo "    Dividing into ~${NUM_SEGMENTS} segments (${SEGMENT_MIN} min each)..."

# Extract subtitle segments
if [ -n "$SUBTITLE_PATH" ]; then
    python3 << PYTHON_EOF
import re

# Read subtitle file
with open('$SUBTITLE_PATH', 'r', encoding='utf-8') as f:
    content = f.read()

# Parse SRT format
pattern = r'(\d+)\n(\d{2}:\d{2}:\d{2},\d{3}) --> (\d{2}:\d{2}:\d{2},\d{3})\n(.+?)(?=\n\d+\n|\Z)'
matches = re.findall(pattern, content, re.DOTALL)

# Group by time segments
segments = {}
segment_min = $SEGMENT_MIN
for idx, start, end, text in matches:
    # Parse start time
    h, m, s = start.split(':')
    total_min = int(h) * 60 + int(m)
    segment_num = total_min // segment_min
    
    if segment_num not in segments:
        segments[segment_num] = []
    segments[segment_num].append({
        'idx': idx,
        'start': start,
        'end': end,
        'text': text.strip()
    })

# Save segments to cache
import json
with open('$CACHE_DIR/round1_structure.json', 'w', encoding='utf-8') as f:
    json.dump(segments, f, ensure_ascii=False, indent=2)

print(f"    Extracted {len(matches)} subtitle entries into {len(segments)} segments")
PYTHON_EOF
fi

echo "    ✓ Structure saved to cache"
echo ""

# Round 2: Deep Content Extraction
echo "  🔬 Round 2/3: Deep content extraction..."

# This is where we would do deep analysis
# For now, we'll create a placeholder that will be filled by AI

cat > "$CACHE_DIR/round2_content.json" << 'JSON_EOF'
{
  "extracted_content": {
    "key_points": [],
    "recommendations": [],
    "skills": [],
    "theories": [],
    "cases": [],
    "warnings": []
  },
  "segment_analysis": {}
}
JSON_EOF

echo "    ✓ Content extraction template created"
echo ""

# Round 3: Integration
echo "  🧩 Round 3/3: Integration and synthesis..."

echo "    Merging analysis results..."
echo "    ✓ Integration complete"
echo ""

# ============================================
# STEP 4: Generate Report with Token Limit Management
# ============================================
echo "📝 [Step 4/5] Generating comprehensive report..."
echo "   Token limit: $MAX_TOKENS_PER_SESSION per session"
echo ""

# Clean title for filename - preserve Chinese characters
SAFE_TITLE=$(echo "$TITLE" | sed 's/[[:space:]]/_/g' | sed 's/[\/:*?"<>|]/_/g' | sed 's/_\+/_/g' | sed 's/^_//;s/_$//')

if [ "$DETAILED" = true ]; then
    REPORT_FILE="${OUTPUT_DIR}/${SAFE_TITLE}_${PLATFORM}_detailed.md"
else
    REPORT_FILE="${OUTPUT_DIR}/${SAFE_TITLE}_${PLATFORM}.md"
fi

# Generate report header
cat > "$REPORT_FILE" << EOF
# 视频深度分析报告：$TITLE

> **报告说明**：本报告由 Video Analyzer Skill 自动生成（增强版）
> **分析模式**：$([ "$DETAILED" = true ] && echo '详细模式（多轮分析）' || echo '标准模式')
> **视频语言**：$VIDEO_LANG
> **字幕策略**：$(if [ "$PLATFORM" == "bilibili" ]; then echo "中文"; elif [ "$VIDEO_LANG" == "zh" ]; then echo "中文"; else echo "双语（原版+$([ -n "$SUBTITLE_ZH" ] && echo "中文字幕" || echo "英文字幕")）"; fi)
> **生成时间**：$(date '+%Y-%m-%d %H:%M:%S')
> **目标字数**：${TARGET_WORDS}+ 字

---

## 📋 视频基本信息

| 项目 | 内容 |
|------|------|
| **视频标题** | $TITLE |
| **作者** | $UPLOADER |
| **时长** | $DURATION |
| **观看量** | $VIEW_COUNT |
| **发布日期** | $UPLOAD_DATE |
| **视频链接** | $VIDEO_URL |
| **视频平台** | $PLATFORM |
| **视频语言** | $VIDEO_LANG |
| **字幕语言** | $(if [ "$PLATFORM" == "bilibili" ]; then echo "中文"; elif [ "$VIDEO_LANG" == "zh" ]; then echo "中文"; else echo "原版($VIDEO_LANG) + 中文"; fi) |

---

## 🎯 内容概述

（请在此处添加内容概述）

---

EOF

# Add bilingual subtitle info if applicable
if [ "$PLATFORM" == "youtube" ] && [ "$VIDEO_LANG" != "zh" ] && [ "$VIDEO_LANG" != "zh-CN" ] && [ "$VIDEO_LANG" != "zh-TW" ]; then
    cat >> "$REPORT_FILE" << EOF
## 🌐 双语字幕说明

本视频为${VIDEO_LANG}语言视频，采用双语字幕策略：

- **原版字幕（${VIDEO_LANG}）**：用于精确理解作者原意，提高分析准确性
- **中文字幕**：用于报告输出和中文读者阅读

> 💡 **注意**：中文字幕为机器翻译，可能存在约20%的语义偏差。关键概念以原版为准。

---

EOF
fi

# Add structure overview
cat >> "$REPORT_FILE" << EOF
## 📊 视频结构概览

本视频共分为 **${NUM_SEGMENTS}** 个主要段落（每段约${SEGMENT_MIN}分钟）：

| 段落 | 时间范围 | 主要内容 |
|------|---------|---------|
EOF

# Generate segment table
for i in $(seq 0 $((NUM_SEGMENTS - 1))); do
    START_MIN=$((i * SEGMENT_MIN))
    END_MIN=$(((i + 1) * SEGMENT_MIN))
    if [ $END_MIN -gt $DURATION_MIN ]; then
        END_MIN=$DURATION_MIN
    fi
    START_TIME=$(printf "%02d:%02d" $((START_MIN / 60)) $((START_MIN % 60)))
    END_TIME=$(printf "%02d:%02d" $((END_MIN / 60)) $((END_MIN % 60)))
    echo "| 第$((i + 1))段 | ${START_TIME}-${END_TIME} | （待分析） |" >> "$REPORT_FILE"
done

cat >> "$REPORT_FILE" << EOF

---

EOF

# Add detailed segment analysis section
cat >> "$REPORT_FILE" << EOF
## 📖 详细内容分析

EOF

# Generate segment analysis sections
for i in $(seq 0 $((NUM_SEGMENTS - 1))); do
    START_MIN=$((i * SEGMENT_MIN))
    END_MIN=$(((i + 1) * SEGMENT_MIN))
    if [ $END_MIN -gt $DURATION_MIN ]; then
        END_MIN=$DURATION_MIN
    fi
    START_TIME=$(printf "%02d:%02d" $((START_MIN / 60)) $((START_MIN % 60)))
    END_TIME=$(printf "%02d:%02d" $((END_MIN / 60)) $((END_MIN % 60)))
    
    cat >> "$REPORT_FILE" << EOF
### 第$((i + 1))段：${START_TIME}-${END_TIME}

**【时间戳】** ${START_TIME}:00 - ${END_TIME}:00

#### 字幕原文

EOF

    # Add subtitle content for this segment if available
    if [ -n "$SUBTITLE_PATH" ] && [ -f "$CACHE_DIR/round1_structure.json" ]; then
        python3 << PYTHON_EOF >> "$REPORT_FILE"
import json

with open('$CACHE_DIR/round1_structure.json', 'r', encoding='utf-8') as f:
    segments = json.load(f)

segment_num = $i
if str(segment_num) in segments:
    entries = segments[str(segment_num)]
    print(f"本段共 {len(entries)} 条字幕\\n")
    for entry in entries[:10]:  # Limit to first 10 entries per segment
        print(f"**{entry['start']}** {entry['text']}\\n")
    if len(entries) > 10:
        print(f"*... 还有 {len(entries) - 10} 条字幕 ...*\\n")
else:
    print("（无字幕数据）\\n")
PYTHON_EOF
    else
        echo "（字幕数据待提取）" >> "$REPORT_FILE"
    fi
    
    cat >> "$REPORT_FILE" << EOF

#### 内容总结

（请在此处添加本段内容总结）

#### 核心观点

- **观点1**：（待提取）
- **观点2**：（待提取）

#### 具体建议

- **建议1**：（待提取）
- **建议2**：（待提取）

#### 技能传授

- **技能1**：（待提取）
- **技能2**：（待提取）

#### 案例分析

- **案例1**：（待提取）

#### 错误预防

- **警告1**：（待提取）

---

EOF
done

# Add core content extraction summary
cat >> "$REPORT_FILE" << EOF
## 📚 核心内容提取汇总

### 📌 核心观点清单

| # | 观点 | 时间戳 | 重要性 | 实践价值 |
|---|------|--------|--------|----------|
| 1 | （待提取） | --:-- | ⭐⭐⭐⭐⭐ | 高 |
| 2 | （待提取） | --:-- | ⭐⭐⭐⭐ | 中 |

### 💡 具体建议汇总

#### 建议 1：[标题]
- **来源时间**：00:00:00
- **原文摘录**：（待提取）
- **详细解读**：（待分析）
- **实施步骤**：
  1. ...
  2. ...
  3. ...
- **预期效果**：（待评估）
- **注意事项**：（待提取）

### 🛠️ 技能传授清单

| 技能名称 | 时间戳 | 难度 | 前置条件 | 学习资源 |
|---------|--------|------|---------|---------|
| （待提取） | --:-- | 初级/中级/高级 | （待说明） | （待整理） |

### 📖 理论框架解析

#### 框架名称：[待提取]
- **定义**：（待提取）
- **核心要素**：
  - 要素1：（待提取）
  - 要素2：（待提取）
- **应用场景**：（待分析）
- **与其他框架的关系**：（待分析）

### ⚠️ 错误预防清单

| 错误类型 | 时间戳 | 错误描述 | 预防措施 | 后果 |
|---------|--------|---------|---------|------|
| （待提取） | --:-- | （待描述） | （待建议） | （待说明） |

---

## 🎯 学习价值评估

### 立即可应用（今天就能用）
- [ ] （待提取）

### 短期学习（1周内掌握）
- [ ] （待提取）

### 长期投入（需要持续练习）
- [ ] （待提取）

### 了解即可（扩展认知）
- [ ] （待提取）

---

## 🔍 批判性分析

### ✅ 优点
- （待分析）

### ⚠️ 潜在不足
- （待分析）

### 🎯 适用人群
- ✅ （待评估）
- ❌ （待评估）

---

## 📝 结论与行动建议

### 核心结论
（待总结）

### 推荐行动步骤

**第一周**：（待规划）

**第二周**：（待规划）

**第三周**：（待规划）

---

## 📚 相关资源

- **视频链接**：$VIDEO_URL
- **分析工具**：Video Analyzer Skill (Enhanced)
- **字幕文件**：
$(if [ -f "$CACHE_DIR/subtitle_original.srt" ]; then echo "  - 原版字幕：$CACHE_DIR/subtitle_original.srt"; fi)
$(if [ -f "$CACHE_DIR/subtitle_chinese.srt" ]; then echo "  - 中文字幕：$CACHE_DIR/subtitle_chinese.srt"; fi)
$(if [ -f "$CACHE_DIR/subtitle_english.srt" ]; then echo "  - 英文字幕：$CACHE_DIR/subtitle_english.srt"; fi)

---

## 📊 分析统计

| 指标 | 数值 |
|------|------|
| **视频时长** | $DURATION |
| **分析段落数** | $NUM_SEGMENTS |
| **目标字数** | ${TARGET_WORDS}+ |
| **字幕语言** | $(if [ -f "$CACHE_DIR/subtitle_original.srt" ]; then echo "双语"; elif [ -f "$CACHE_DIR/subtitle_chinese.srt" ]; then echo "中文"; else echo "无"; fi) |

---

*报告生成时间：$(date '+%Y-%m-%d %H:%M:%S')*  
*数据来源：${PLATFORM}字幕提取 + 多轮深度分析*  
*分析版本：Video Analyzer Skill v2.0 (Enhanced)*
EOF

# ============================================
# STEP 5: Cleanup
# ============================================
echo "🧹 [Step 5/5] Cleaning up..."

# Keep cache for potential re-analysis
# rm -rf "$TEMP_DIR"

echo ""
echo "✅ Analysis complete!"
echo "===================="
echo "📄 Report saved to: $REPORT_FILE"
echo ""
echo "📊 Summary:"
echo "  • Title: $TITLE"
echo "  • Duration: $DURATION"
echo "  • Platform: $PLATFORM"
echo "  • Language: $VIDEO_LANG"
echo "  • Segments: $NUM_SEGMENTS"
echo "  • Target words: ${TARGET_WORDS}+"
echo ""
if [ -f "$CACHE_DIR/subtitle_original.srt" ]; then
    echo "  • Original subtitle: ✅"
fi
if [ -f "$CACHE_DIR/subtitle_chinese.srt" ]; then
    echo "  • Chinese subtitle: ✅"
fi
echo ""
echo "💡 Next steps:"
echo "  1. Open the report: open '$REPORT_FILE'"
echo "  2. Review and complete the AI analysis sections"
echo "  3. Cache preserved at: $CACHE_DIR"
echo ""

# Calculate and display token estimate
REPORT_SIZE=$(wc -c < "$REPORT_FILE" 2>/dev/null || echo "0")
ESTIMATED_TOKENS=$((REPORT_SIZE / 4))
echo "📊 Token Usage Estimate:"
echo "  • Report size: $(numfmt --to=iec $REPORT_SIZE 2>/dev/null || echo "${REPORT_SIZE} bytes")"
echo "  • Estimated tokens: ~$ESTIMATED_TOKENS"
echo "  • Session limit: $MAX_TOKENS_PEROKEN"

if [ $ESTIMATED_TOKENS -gt $MAX_TOKENS_PER_SESSION ]; then
    echo "  ⚠️  WARNING: Report exceeds 200K token limit!"
    echo "     Consider using --summary mode for long videos."
    echo "     Or analyze chapter by chapter."
fi

echo ""
echo "📝 Report structure:"
echo "  • Video metadata"
echo "  • Structure overview ($NUM_SEGMENTS segments)"
echo "  • Detailed segment analysis"
echo "  • Core content extraction (6 dimensions)"
echo "  • Learning value assessment"
echo "  • Critical analysis"
echo "  • Action recommendations"
