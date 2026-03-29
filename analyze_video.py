#!/usr/bin/env python3
"""
Video Analyzer - 智能视频分析工具
优先提取原生字幕，无字幕时使用 Faster-Whisper 转录
"""

import os
import sys
import json
import tempfile
import subprocess
from pathlib import Path
from typing import Optional, Dict, Any

# 配置
DEFAULT_MODEL = os.getenv("VIDEO_ANALYZER_MODEL", "base")
COMPUTE_TYPE = os.getenv("WHISPER_COMPUTE_TYPE", "int8")
# 默认输出目录: ~/Documents/视频分析
OUTPUT_DIR = os.getenv("VIDEO_ANALYZER_OUTPUT_DIR", "/Users/jruth/Documents/视频分析")

class VideoAnalyzer:
    def __init__(self, model: str = DEFAULT_MODEL, compute_type: str = COMPUTE_TYPE):
        self.model = model
        self.compute_type = compute_type
        self.temp_dir = tempfile.mkdtemp(prefix="video-analyzer-")
        
    def check_subtitles(self, url: str) -> Dict[str, Any]:
        """检查视频是否有原生字幕"""
        print(f"🔍 检查视频字幕: {url}")
        
        result = subprocess.run(
            ["yt-dlp", "--list-subs", url],
            capture_output=True,
            text=True
        )
        
        has_auto_captions = "has automatic captions" in result.stdout.lower()
        has_subtitles = "has subtitles" in result.stdout.lower()
        
        return {
            "has_subtitles": has_subtitles,
            "has_auto_captions": has_auto_captions,
            "raw_output": result.stdout
        }
    
    def download_subtitles(self, url: str, lang: str = "zh") -> Optional[str]:
        """下载原生字幕"""
        print(f"📥 下载字幕 (语言: {lang})...")
        
        output_path = os.path.join(self.temp_dir, "subtitles")
        
        result = subprocess.run(
            [
                "yt-dlp",
                "--write-subs",
                "--write-auto-subs",
                "--sub-langs", lang,
                "--sub-format", "vtt",
                "--skip-download",
                "-o", output_path,
                url
            ],
            capture_output=True,
            text=True
        )
        
        # 查找下载的字幕文件
        for file in os.listdir(self.temp_dir):
            if file.endswith((".vtt", ".srt")):
                return os.path.join(self.temp_dir, file)
        
        return None
    
    def download_audio(self, url: str) -> str:
        """下载音频"""
        print("📥 下载音频...")
        
        audio_path = os.path.join(self.temp_dir, "audio.m4a")
        
        subprocess.run(
            [
                "yt-dlp",
                "-f", "bestaudio[ext=m4a]/bestaudio",
                "--output", audio_path,
                url
            ],
            check=True
        )
        
        return audio_path
    
    def transcribe_audio(self, audio_path: str) -> Dict[str, Any]:
        """使用 Faster-Whisper 转录音频"""
        print(f"🎯 使用 Faster-Whisper ({self.model} 模型) 转录...")
        
        try:
            from faster_whisper import WhisperModel
            
            model = WhisperModel(
                self.model,
                device="cpu",
                compute_type=self.compute_type
            )
            
            segments, info = model.transcribe(audio_path, beam_size=5)
            
            transcript_lines = []
            for segment in segments:
                transcript_lines.append({
                    "start": segment.start,
                    "end": segment.end,
                    "text": segment.text.strip()
                })
            
            return {
                "language": info.language,
                "language_probability": info.language_probability,
                "duration": info.duration,
                "segments": transcript_lines,
                "full_text": "\n".join([s["text"] for s in transcript_lines])
            }
            
        except Exception as e:
            print(f"❌ 转录失败: {e}")
            raise
    
    def clean_subtitles(self, subtitle_path: str) -> str:
        """清理字幕文件为纯文本"""
        with open(subtitle_path, "r", encoding="utf-8") as f:
            content = f.read()
        
        # 移除 VTT/SRT 标记
        import re
        # 移除时间戳行
        content = re.sub(r'\d{2}:\d{2}:\d{2}\.\d{3} --> \d{2}:\d{2}:\d{2}\.\d{3}', '', content)
        # 移除序号
        content = re.sub(r'^\d+$', '', content, flags=re.MULTILINE)
        # 移除 WEBVTT 等头部
        content = re.sub(r'^(WEBVTT|Kind:|Language:|Style:).*', '', content, flags=re.MULTILINE)
        # 清理空行
        content = re.sub(r'\n+', '\n', content)
        
        return content.strip()
    
    def get_video_info(self, url: str) -> Dict[str, str]:
        """获取视频信息（标题、平台）"""
        print("📋 获取视频信息...")
        
        result = subprocess.run(
            ["yt-dlp", "--dump-json", "--no-download", url],
            capture_output=True,
            text=True
        )
        
        try:
            info = json.loads(result.stdout.split('\n')[0])
            title = info.get("title", "未知标题")
            # 清理标题中的非法字符
            title = "".join(c for c in title if c.isalnum() or c in " _-").strip()
            return {
                "title": title,
                "uploader": info.get("uploader", "未知作者"),
                "duration": info.get("duration", 0)
            }
        except:
            return {"title": "未知标题", "uploader": "未知作者", "duration": 0}
    
    def get_platform_from_url(self, url: str) -> str:
        """从URL识别视频平台"""
        url_lower = url.lower()
        if "bilibili" in url_lower or "bv" in url_lower:
            return "Bilibili"
        elif "youtube" in url_lower or "youtu.be" in url_lower:
            return "Youtube"
        elif "douyin" in url_lower:
            return "Douyin"
        elif "tiktok" in url_lower:
            return "Tiktok"
        else:
            return "Other"
    
    def generate_filename(self, title: str, platform: str, format: str = "md") -> str:
        """生成规范的文件名: 视频名称+来源网站"""
        # 限制标题长度
        if len(title) > 50:
            title = title[:50] + "..."
        return f"{title}_{platform}.{format}"
    
    def calculate_coverage(self, transcript_text: str, video_duration: float) -> float:
        """估算字幕覆盖率（基于字符数与视频时长的比例）"""
        if video_duration <= 0:
            return 0.0
        
        # 假设平均语速：中文约 4-6 字符/秒，英文约 2-3 单词/秒
        # 这里使用保守估计：每分钟 200-300 字符
        expected_chars_per_minute = 250
        expected_total_chars = (video_duration / 60) * expected_chars_per_minute
        
        actual_chars = len(transcript_text.replace(" ", "").replace("\n", ""))
        
        if expected_total_chars <= 0:
            return 0.0
        
        coverage = min(100.0, (actual_chars / expected_total_chars) * 100)
        return coverage
    
    def extract_bilibili_subtitles(self, url: str) -> Optional[str]:
        """专门提取 Bilibili 视频字幕（优先使用官方字幕）"""
        print("🥇 检测到 Bilibili 视频，优先提取官方字幕...")
        
        # 尝试多种语言的字幕
        for lang in ["zh-CN", "zh", "en", "ja"]:
            subtitle_path = self.download_subtitles(url, lang=lang)
            if subtitle_path:
                print(f"✅ 成功提取 Bilibili {lang} 字幕")
                return subtitle_path
        
        return None
    
    def analyze(self, url: str, output_format: str = "markdown") -> Dict[str, Any]:
        """主分析流程 - 优先提取字幕，Faster-Whisper 仅作为最后手段"""
        print(f"\n🎬 开始分析视频: {url}\n")
        
        # 获取视频信息
        video_info = self.get_video_info(url)
        platform = self.get_platform_from_url(url)
        
        transcript_data = None
        transcript_source = None
        coverage_percent = 0.0
        
        # Step 1: Bilibili 视频优先提取官方字幕
        if platform == "Bilibili":
            subtitle_path = self.extract_bilibili_subtitles(url)
            if subtitle_path:
                transcript_text = self.clean_subtitles(subtitle_path)
                transcript_data = {
                    "full_text": transcript_text,
                    "source": "bilibili_official"
                }
                transcript_source = "Bilibili官方字幕"
                coverage_percent = 100.0
        
        # Step 2: 检查其他平台原生字幕
        if not transcript_data:
            subtitle_info = self.check_subtitles(url)
            
            if subtitle_info["has_subtitles"] or subtitle_info["has_auto_captions"]:
                # 有字幕，尝试下载
                subtitle_path = self.download_subtitles(url)
                if subtitle_path:
                    print("✅ 成功提取原生字幕")
                    transcript_text = self.clean_subtitles(subtitle_path)
                    transcript_data = {
                        "full_text": transcript_text,
                        "source": "native_subtitles"
                    }
                    transcript_source = "原生字幕"
                    coverage_percent = 100.0
        
        # Step 3: 最后手段 - 使用 Faster-Whisper 转录
        if not transcript_data:
            print("⚠️ 无法提取任何原生字幕，使用 Faster-Whisper 转录 (最后手段)")
            print("   提示: 转录耗时较长且可能不够准确，建议优先选择有字幕的视频")
            
            # 为达到 90%+ 覆盖率，使用更高精度的模型
            if self.model in ["tiny", "base"]:
                print("🔄 为保证字幕完整性(90%+)，升级使用 medium 模型...")
                self.model = "medium"
            
            audio_path = self.download_audio(url)
            transcript_data = self.transcribe_audio(audio_path)
            transcript_data["source"] = "faster_whisper"
            transcript_source = f"Faster-Whisper ({self.model})"
            
            # 计算覆盖率
            coverage_percent = self.calculate_coverage(
                transcript_data["full_text"], 
                video_info.get("duration", 0)
            )
        
        # 覆盖率检查与警告
        if coverage_percent < 90.0:
            print(f"⚠️ 警告: 字幕覆盖率仅 {coverage_percent:.1f}%，低于 90% 目标")
            print("   建议: 使用更高精度模型 (medium/large-v3) 或检查视频音频质量")
        else:
            print(f"✅ 字幕覆盖率: {coverage_percent:.1f}% (满足 90%+ 要求)")
        
        # 生成报告
        report = {
            "url": url,
            "title": video_info["title"],
            "uploader": video_info["uploader"],
            "platform": platform,
            "transcript_source": transcript_source,
            "transcript": transcript_data["full_text"],
            "metadata": {
                "model": self.model if transcript_source.startswith("Faster") else "N/A",
                "language": transcript_data.get("language", "unknown"),
                "duration": transcript_data.get("duration", video_info["duration"]),
                "coverage_percent": coverage_percent
            }
        }
        
        # 保存报告 - 使用规范的文件命名
        os.makedirs(OUTPUT_DIR, exist_ok=True)
        
        file_ext = "md" if output_format == "markdown" else "json"
        filename = self.generate_filename(video_info["title"], platform, file_ext)
        report_path = os.path.join(OUTPUT_DIR, filename)
        
        if output_format == "markdown":
            self._save_markdown_report(report, report_path)
        else:
            with open(report_path, "w", encoding="utf-8") as f:
                json.dump(report, f, ensure_ascii=False, indent=2)
        
        print(f"\n✅ 分析完成！")
        print(f"📁 报告保存位置: {report_path}")
        
        return report
    
    def _save_markdown_report(self, report: Dict, path: str):
        """保存 Markdown 格式报告"""
        with open(path, "w", encoding="utf-8") as f:
            f.write(f"# {report.get('title', '视频分析报告')}\n\n")
            f.write(f"**视频链接**: {report['url']}\n\n")
            f.write(f"**UP主/作者**: {report.get('uploader', '未知')}\n\n")
            f.write(f"**来源平台**: {report.get('platform', '未知')}\n\n")
            f.write(f"**转录来源**: {report['transcript_source']}\n\n")
            
            if report['metadata']['model'] != "N/A":
                f.write(f"**转录模型**: {report['metadata']['model']}\n")
                f.write(f"**语言**: {report['metadata']['language']}\n")
            
            duration = report['metadata'].get('duration', 0)
            if duration > 0:
                minutes = int(duration // 60)
                seconds = int(duration % 60)
                f.write(f"**视频时长**: {minutes}分{seconds}秒\n")
            
            # 字幕覆盖率
            coverage = report['metadata'].get('coverage_percent', 0)
            if coverage > 0:
                coverage_emoji = "✅" if coverage >= 90 else "⚠️"
                f.write(f"**字幕覆盖率**: {coverage_emoji} {coverage:.1f}%\n\n")
            
            f.write("---\n\n")
            f.write("## 转录内容\n\n")
            f.write(report['transcript'])

def main():
    if len(sys.argv) < 2:
        print("Usage: analyze-video <URL> [--model MODEL] [--format FORMAT]")
        print("Example: analyze-video 'https://youtube.com/watch?v=xxx' --model base")
        sys.exit(1)
    
    url = sys.argv[1]
    model = DEFAULT_MODEL
    output_format = "markdown"
    
    # 解析参数
    for i, arg in enumerate(sys.argv):
        if arg == "--model" and i + 1 < len(sys.argv):
            model = sys.argv[i + 1]
        elif arg == "--format" and i + 1 < len(sys.argv):
            output_format = sys.argv[i + 1]
    
    analyzer = VideoAnalyzer(model=model)
    analyzer.analyze(url, output_format=output_format)

if __name__ == "__main__":
    main()
