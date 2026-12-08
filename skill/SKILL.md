---
name: reel2llm
description: Extract full context (caption, 1fps macOS Vision OCR on-screen text, Whisper audio transcript, metadata, and visual contact sheet) from any Instagram Reel or post URL into structured Markdown at zero cost. Use whenever the user shares an instagram.com URL or asks to summarize, transcribe, or inspect an Instagram post/Reel.
---

# Instagram Reel & Post Extractor (`reel2llm`)

When the user provides an Instagram URL (`https://instagram.com...` or `https://instagram.com...`):

1. Run the local zero-cost extraction script via shell:
   ```bash
   ~/.agents/skills/reel2llm/scripts/reel2llm.sh "<INSTAGRAM_URL>"
   ```
2. Read the saved Markdown archive file printed at the end (`~/reels_archive/<POST_ID>.md`) and inspect its companion visual grid (`~/reels_archive/<POST_ID>_sheet.jpg`).
3. Synthesize the caption, on-screen OCR text, audio transcript, and visual frames to answer the user's request completely without missing any links, tools, or visual details.
