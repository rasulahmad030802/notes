# Convert WebM to MP4 - FFmpeg

> Convert a `.webm` video into a widely compatible H.264 MP4 file.

## Command

```bash
ffmpeg -i "Your_video.webm" \
  -c:v libx264 -pix_fmt yuv420p \
  -c:a aac -b:a 128k -movflags +faststart \
  "renew_version.mp4"
```

## Options

- `-i "Your_video.webm"` - Input video file.
- `-c:v libx264` - Encode video using H.264.
- `-pix_fmt yuv420p` - Ensure broad device and player compatibility.
- `-c:a aac -b:a 128k` - Encode audio as AAC at 128 kbps.
- `-movflags +faststart` - Move metadata to the start for faster web playback.