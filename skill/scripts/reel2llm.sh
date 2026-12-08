#!/usr/bin/env bash
set -e
: "${HOME:=$(eval echo ~$(id -un))}"; export HOME
export PATH="/usr/local/bin:/opt/homebrew/bin:$HOME/Library/Python/3.13/bin:/usr/bin:/bin:/usr/sbin:/sbin:$PATH"

URL="$1"
if [ -z "$URL" ]; then
  echo "Usage: ~/reel2llm.sh <instagram_url>"
  exit 1
fi

WORKDIR="/tmp/reel2llm_work"
ARCHIVE_DIR="$HOME/reels_archive"
rm -rf "$WORKDIR"
mkdir -p "$WORKDIR/frames" "$WORKDIR/media" "$ARCHIVE_DIR"

"$(ls "$HOME"/Library/Python/*/bin/yt-dlp | tail -1)" --cookies-from-browser chrome \
  --write-description \
  --write-info-json \
  -o "$WORKDIR/media/item_%(autonumber)s.%(ext)s" \
  "$URL" >/dev/null 2>&1

> "$WORKDIR/transcript.txt"
for vid in "$WORKDIR/media"/*.{mp4,mov,mkv,webm}; do
  [ -e "$vid" ] || continue
  base=$(basename "$vid")
  ffmpeg -y -i "$vid" -ar 16000 -ac 1 -c:a pcm_s16le "$WORKDIR/$base.wav" >/dev/null 2>&1
  whisper-cli -m "$HOME/ggml-base.en.bin" -f "$WORKDIR/$base.wav" -otxt >/dev/null 2>&1
  cat "$WORKDIR/$base.wav.txt" >> "$WORKDIR/transcript.txt"
done

idx=1
for vid in "$WORKDIR/media"/*.{mp4,mov,mkv,webm}; do
  [ -e "$vid" ] || continue
  ffmpeg -y -i "$vid" -vf "fps=1" -q:v 2 "$WORKDIR/frames/vid_${idx}_%03d.jpg" >/dev/null 2>&1
  idx=$((idx + 1))
done
for img in "$WORKDIR/media"/*.{jpg,jpeg,png,webp}; do
  [ -e "$img" ] || continue
  cp "$img" "$WORKDIR/frames/"
done

OCR_TEXT=$(swift - "$WORKDIR/frames" << 'SWIFT'
import Foundation
import Vision
import AppKit

func normalize(_ s: String) -> String {
    return s.lowercased().components(separatedBy: CharacterSet.alphanumerics.inverted).joined()
}

let dir = CommandLine.arguments[1]
let fm = FileManager.default
let files = (try? fm.contentsOfDirectory(atPath: dir).sorted()) ?? []
var seenNorm = Set<String>()
var results: [String] = []

for file in files where file.hasSuffix(".jpg") || file.hasSuffix(".png") || file.hasSuffix(".webp") {
    let path = (dir as NSString).appendingPathComponent(file)
    guard let img = NSImage(contentsOfFile: path),
          let cgImg = img.cgImage(forProposedRect: nil, context: nil, hints: nil) else { continue }
    let req = VNRecognizeTextRequest()
    req.recognitionLevel = .accurate
    req.usesLanguageCorrection = true
    let handler = VNImageRequestHandler(cgImage: cgImg, options: [:])
    try? handler.perform([req])
    for obs in req.results ?? [] {
        if let line = obs.topCandidates(1).first?.string.trimmingCharacters(in: .whitespacesAndNewlines),
           line.count > 1 {
            let norm = normalize(line)
            if !norm.isEmpty && !seenNorm.contains(norm) {
                seenNorm.insert(norm)
                results.append("- " + line)
            }
        }
    }
}
print(results.joined(separator: "\n"))
SWIFT
)

POST_ID=$(python3 -c 'import glob,json; f=sorted(glob.glob("/tmp/reel2llm_work/media/*.info.json")); print(json.load(open(f[0])).get("id","reel") if f else "reel")')
MD_FILE="$ARCHIVE_DIR/${POST_ID}.md"
SHEET_FILE="$ARCHIVE_DIR/${POST_ID}_sheet.jpg"

ffmpeg -y -pattern_type glob -i "$WORKDIR/frames/*.jpg" \
  -vf "scale=480:-1,tile=4x8" -frames:v 1 "$SHEET_FILE" >/dev/null 2>&1 || true

export OCR_TEXT URL SHEET_FILE
python3 - << 'PY' > "$MD_FILE"
import glob, json, os, datetime

files = sorted(glob.glob("/tmp/reel2llm_work/media/*.info.json"))
d = json.load(open(files[0])) if files else {}
creator = d.get("uploader") or d.get("channel") or "unknown"
handle = d.get("uploader_id") or "unknown"
duration = d.get("duration") or 0
likes = d.get("like_count") or 0
comments = d.get("comment_count") or 0
date_str = datetime.date.today().isoformat()

desc_files = sorted(glob.glob("/tmp/reel2llm_work/media/*.description"))
caption = "\n".join(open(f).read().strip() for f in desc_files).strip() or "_No caption_"

transcript = open("/tmp/reel2llm_work/transcript.txt").read().strip() or "_No spoken transcript_"
ocr = os.environ.get("OCR_TEXT", "").strip() or "_No on-screen text detected_"
url = os.environ.get("URL", "")
sheet = os.environ.get("SHEET_FILE", "")

print(f"""---
url: "{url}"
creator: "{creator}"
handle: "@{handle}"
duration_sec: {duration}
likes: {likes}
comments: {comments}
extracted_on: "{date_str}"
contact_sheet: "{sheet}"
---

# Instagram Post by {creator} (@{handle})

## Caption
{caption}

## On-Screen Text (OCR @ 1fps)
{ocr}

## Audio Transcript
{transcript}

## Visual Contact Sheet
![Contact Sheet]({sheet})
""")
PY

cat "$MD_FILE"
echo "Saved to: $MD_FILE"
