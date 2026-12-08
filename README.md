# Reel2LLM

Turns an Instagram Reel or post into Markdown, locally and at no cost: caption, on-screen text (1 frame per second, Apple Vision OCR), an audio transcript (whisper.cpp), and a contact sheet. macOS only.

- Chrome extension: repo root (`manifest.json`, `popup.*`, `native_host.py`)
- Agent skill and scripts: `skill/` (link it to `~/.agents/skills/reel2llm`)
- Native messaging host: copy `com.k.reel2llm.json` to `~/Library/Application Support/Google/Chrome/NativeMessagingHosts/` and set `allowed_origins` to your extension ID.

Needs yt-dlp (`pip install --user yt-dlp`), ffmpeg, whisper-cli and `~/ggml-base.en.bin`. Paths assume user `k`; edit them for your Mac.
Output goes to `~/reels_archive/` and the clipboard.
