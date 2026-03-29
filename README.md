# Video Analyzer CLI v2.0

Command-line interface for the Video Analyzer Skill (Enhanced Version).

## ⚠️ Token Usage Warning

**Important**: This tool generates detailed reports that consume significant tokens:

| Video Length | Standard Mode | Detailed Mode | Summary Mode |
|-------------|---------------|---------------|--------------|
| 10 minutes | ~15K tokens | ~30K tokens | ~5K tokens |
| 30 minutes | ~45K tokens | ~90K tokens | ~15K tokens |
| 60 minutes | ~90K tokens | ~180K tokens | ~30K tokens |
| 60+ minutes | ~90K+ tokens | ⚠️ May exceed 200K limit | ~30K+ tokens |

**Recommendation**: 
- Use **summary mode** for long videos (60+ min)
- Use **standard mode** for medium videos (30-60 min)
- Use **detailed mode** only for short videos (<30 min) or important content

The tool automatically estimates token usage and warns when approaching the 200K limit.

## Installation

```bash
# Add to PATH
export PATH="$PATH:$HOME/.openclaw/workspace/skills/video-analyzer"

# Or create symlink
ln -s ~/.openclaw/workspace/skills/video-analyzer/video-analyzer.sh /usr/local/bin/video-analyzer
```

## Commands

### `video-analyzer analyze <url>` (Standard Mode)
Analyze a video and generate a standard report (~3000-5000 words per 10min, ~15K tokens).

```bash
video-analyzer analyze "https://www.youtube.com/watch?v=st534T7-mdE"
```

### `video-analyzer analyze <url> --detailed` (Detailed Mode)
Generate a detailed report with full subtitles and 6-dimension extraction (~6000+ words per 10min, ~30K+ tokens).

⚠️ **Warning**: Long videos (60+ min) may exceed 200K token limit in this mode.

```bash
video-analyzer analyze "https://www.youtube.com/watch?v=st534T7-mdE" --detailed
```

### `video-analyzer analyze <url> --summary` (Summary Mode)
Generate a quick summary only (~1000 words per 10min, ~5K tokens). Recommended for long videos.

```bash
video-analyzer analyze "https://www.youtube.com/watch?v=st534T7-mdE" --summary
```

### `video-analyzer subtitles <url>`
Check available subtitles without downloading.

```bash
video-analyzer subtitles "https://www.youtube.com/watch?v=st534T7-mdE"
```

### `video-analyzer metadata <url>`
Extract and display video metadata only.

```bash
video-analyzer metadata "https://www.youtube.com/watch?v=st534T7-mdE"
```

### `video-analyzer help`
Show help message.

```bash
video-analyzer help
```

## Options

| Option | Description | Token Usage |
|--------|-------------|-------------|
| (default) | Standard mode | ~3K-5K tokens/min |
| `--detailed` | Detailed mode with full subtitles | ~6K+ tokens/min |
| `--summary` | Quick summary only | ~1K tokens/min |
| `--lang <code>` | Specify subtitle language priority | - |
| `--output <dir>` | Custom output directory | - |

**Token Limit**: 200K tokens per session. The tool warns when approaching this limit.

## Language Handling

### Automatic Language Detection
The tool automatically detects video language and applies appropriate subtitle strategy:

- **Chinese videos** (Bilibili/YouTube): Download Chinese subtitles only
- **English videos** (YouTube): Download English + Chinese subtitles
- **Other languages** (YouTube): Download Original + Chinese subtitles

### Why Bilingual?
1. **Original subtitle**: Captures author's exact meaning for accurate analysis
2. **Chinese subtitle**: Used for report output and reader comprehension
3. **Cross-reference**: Improves translation accuracy

## Report Length Standards

| Video Length | Standard Mode | Detailed Mode |
|-------------|--------------|---------------|
| 10 minutes | 3,000-5,000 words | 6,000-8,000 words |
| 30 minutes | 9,000-15,000 words | 18,000-24,000 words |
| 60 minutes | 18,000-30,000 words | 36,000-48,000 words |

**Minimum**: 300 words/minute  
**Detailed**: 600+ words/minute

## Six-Dimension Extraction

Detailed reports extract content across 6 dimensions:

1. **Viewpoints**: Author's core arguments and positions
2. **Recommendations**: Specific actionable advice
3. **Skills**: Tools, methods, workflows taught
4. **Theories**: Conceptual models and frameworks
5. **Cases**: Real-world examples and scenarios
6. **Warnings**: Common mistakes and pitfalls

## Output Location

All reports saved to: `~/Documents/视频分析/`

Naming convention:
- Standard: `{视频标题}_{platform}.md`
- Detailed: `{视频标题}_{platform}_detailed.md`

## Examples

### Example 1: Quick Analysis
```bash
video-analyzer analyze "https://www.youtube.com/watch?v=OXf6TpiDwnY"
```

### Example 2: Detailed Report (Recommended)
```bash
video-analyzer analyze "https://www.youtube.com/watch?v=st534T7-mdE" --detailed
```

### Example 3: Bilibili Video
```bash
video-analyzer analyze "https://www.bilibili.com/video/BV1xx411c7mD"
```

### Example 4: Check Available Subtitles
```bash
video-analyzer subtitles "https://www.youtube.com/watch?v=st534T7-mdE"
```

## Troubleshooting

### yt-dlp not found
```bash
pip3 install yt-dlp --user
# or
brew install yt-dlp
```

### No subtitles available
- Check if the video has captions enabled
- Try using `--lang en` for English subtitles
- Some videos may not have any subtitles

### Permission denied
```bash
mkdir -p ~/Documents/视频分析/
chmod 755 ~/Documents/视频分析/
```

### Language detection failed
The tool will default to English for YouTube videos if language cannot be detected.

## Report Structure

Generated reports include:

1. Video Basic Information
2. Content Overview
3. Video Structure Overview (segmented)
4. Detailed Segment Analysis
   - Subtitle excerpts
   - Content summary
   - Core viewpoints
   - Recommendations
   - Skills
   - Cases
   - Warnings
5. Core Content Extraction Summary
6. Learning Value Assessment
7. Critical Analysis
8. Conclusions & Action Plan

## Multi-Round Analysis

The tool performs 3 rounds of analysis:

1. **Structure Extraction**: Divides video into time segments
2. **Deep Content Extraction**: Extracts 6 dimensions of content
3. **Integration & Synthesis**: Connects concepts and evaluates value

## Cache

Analysis cache is preserved at `/tmp/video-analyzer-{pid}/cache/` for potential re-analysis.

## Version

Video Analyzer Skill v2.0 (Enhanced)

- Bilingual subtitle support
- Multi-round analysis
- Six-dimension extraction
- Flexible report length
