#!/bin/bash
# Video Analyzer CLI wrapper
# Usage: video-analyzer <command> [options] <url>

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ANALYZER_SCRIPT="$SCRIPT_DIR/analyze_video.sh"

show_help() {
    cat << EOF
Video Analyzer - Analyze video content and generate detailed reports

Usage:
  video-analyzer analyze <url> [mode]          Analyze video and generate report
  video-analyzer subtitles <url>               Check available subtitles
  video-analyzer metadata <url>                Extract video metadata
  video-analyzer help                          Show this help message

Analysis Modes:
  (default)     Standard analysis (~3K-5K tokens/min)
  --detailed    Detailed analysis with full subtitles (~6K+ tokens/min)
  --summary     Quick summary only (~1K tokens/min)

⚠️  Token Usage Warning:
  Long videos (60+ min) may exceed 200K token limit in detailed mode.
  Use --summary mode or standard mode for long videos.

Examples:
  video-analyzer analyze "https://www.youtube.com/watch?v=xxx"
  video-analyzer analyze "https://www.youtube.com/watch?v=xxx" --detailed
  video-analyzer analyze "https://www.youtube.com/watch?v=xxx" --summary
  video-analyzer subtitles "https://www.bilibili.com/video/BVxxx"

Report Location:
  ~/Documents/视频分析/

For more information, see:
  ~/.openclaw/workspace/skills/video-analyzer/README.md
EOF
}

case "$1" in
    analyze)
        shift
        "$ANALYZER_SCRIPT" "$@"
        ;;
    subtitles)
        shift
        URL="$1"
        if [ -z "$URL" ]; then
            echo "❌ Error: No URL provided"
            echo "Usage: video-analyzer subtitles <url>"
            exit 1
        fi
        echo "📜 Checking available subtitles for: $URL"
        if command -v yt-dlp &> /dev/null; then
            yt-dlp --list-subs "$URL"
        else
            python3 -m yt_dlp --list-subs "$URL"
        fi
        ;;
    metadata)
        shift
        URL="$1"
        if [ -z "$URL" ]; then
            echo "❌ Error: No URL provided"
            echo "Usage: video-analyzer metadata <url>"
            exit 1
        fi
        echo "📊 Extracting metadata for: $URL"
        if command -v yt-dlp &> /dev/null; then
            yt-dlp --dump-json "$URL" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f\"Title: {d.get('title', 'N/A')}\")
print(f\"Author: {d.get('uploader', 'N/A')}\")
print(f\"Duration: {d.get('duration', 0)//60}m {d.get('duration', 0)%60}s\")
print(f\"Views: {d.get('view_count', 0):,}\")
print(f\"Upload Date: {d.get('upload_date', 'N/A')}\")
"
        else
            python3 -m yt_dlp --dump-json "$URL" | python3 -c "
import sys, json
d = json.load(sys.stdin)
print(f\"Title: {d.get('title', 'N/A')}\")
print(f\"Author: {d.get('uploader', 'N/A')}\")
print(f\"Duration: {d.get('duration', 0)//60}m {d.get('duration', 0)%60}s\")
print(f\"Views: {d.get('view_count', 0):,}\")
print(f\"Upload Date: {d.get('upload_date', 'N/A')}\")
"
        fi
        ;;
    help|--help|-h)
        show_help
        ;;
    *)
        echo "❌ Unknown command: $1"
        show_help
        exit 1
        ;;
esac
