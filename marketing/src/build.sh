#!/bin/bash
# Build a MasterSpeak promo video: HTML animation -> frames (Playwright) -> audio -> mp4s.
# Usage: ./build.sh [v2-en]   (run from this folder; needs NODE_PATH with playwright-core)
#
# Audio: if voiceover/<name>.txt exists ("start_seconds|line" per row), each line is
# spoken with Kokoro TTS (set TTS_PY to a python with kokoro-onnx + soundfile and
# KOKORO to the folder with kokoro-v1.0.onnx / voices-v1.0.bin) and placed at its
# start time. Otherwise a soft synthesized music bed is used.
set -e
NAME=${1:-v2-en}; VOICE=${VOICE:-af_heart}; SPEED=${SPEED:-1.0}
cd "$(dirname "$0")"
O=..; W=${TMPDIR:-/tmp}/masterspeak-$NAME; rm -rf "$W"; mkdir -p "$W"
node render.js $NAME.html "$W/fr" 30
D=$(node -e "const s=require('fs').readFileSync('$NAME.html','utf8');console.log(s.match(/DURATION=([\d.]+)/)[1])")

if [ -f voiceover/$NAME.txt ]; then
  ins=(); fl=""; mix=""; i=0
  while IFS='|' read -r st txt; do
    [ -z "$txt" ] && continue
    echo "$txt" | "$TTS_PY" -I voiceover/say.py "$KOKORO" "$VOICE" "$SPEED" "$W/l$i.wav" 2>/dev/null
    ms=$(python3 -c "print(int($st*1000))")
    ins+=(-i "$W/l$i.wav"); fl+="[$i]aresample=44100,adelay=$ms|$ms,apad[v$i];"; mix+="[v$i]"; i=$((i+1))
  done < voiceover/$NAME.txt
  ffmpeg -y -loglevel error "${ins[@]}" -filter_complex "${fl}${mix}amix=inputs=$i:normalize=0,atrim=0:$D,pan=stereo|c0=c0|c1=c0,loudnorm=I=-14:TP=-1.5[o]" \
    -map "[o]" -ar 44100 "$W/audio.wav"
else
  # Music bed: warm C-major pad + a soft plucked pulse at 112 bpm, fades in/out.
  B=$(python3 -c "print(60/112)")
  ffmpeg -y -loglevel error \
    -f lavfi -i "sine=f=130.81:d=$D" -f lavfi -i "sine=f=196.00:d=$D" -f lavfi -i "sine=f=261.63:d=$D" -f lavfi -i "sine=f=329.63:d=$D" \
    -f lavfi -i "aevalsrc='0.5*sin(2*PI*523.25*t)*exp(-9*mod(t,$B))+0.35*sin(2*PI*659.25*t)*exp(-9*mod(t+$B/2,2*$B))*gte(t,4)':d=$D:s=44100" \
    -f lavfi -i "aevalsrc='0.9*sin(2*PI*(60+90*exp(-30*mod(t,2*$B)))*t)*exp(-14*mod(t,2*$B))*gte(t,7.4)*lt(t,$D-1.5)':d=$D:s=44100" \
    -filter_complex "[0][1][2][3]amix=inputs=4,tremolo=f=0.2:d=0.4,lowpass=f=900,volume=0.9[pad];[4]volume=0.35[pl];[5]volume=0.55[kk];[pad][pl][kk]amix=inputs=3:normalize=0,afade=t=in:d=1.5,afade=t=out:st=$(python3 -c "print($D-2.5)"):d=2.5,pan=stereo|c0=c0|c1=c0,loudnorm=I=-16:TP=-1.5[o]" \
    -map "[o]" -ar 44100 "$W/audio.wav"
fi

ffmpeg -y -loglevel error -framerate 30 -i "$W/fr/f%05d.jpg" -i "$W/audio.wav" -c:v libx264 -pix_fmt yuv420p -crf 19 -preset slow \
  -c:a aac -b:a 192k -shortest -movflags +faststart "$O/masterspeak-$NAME-tiktok-reels-9x16.mp4"
# Silent version — add your own sound inside TikTok/Instagram instead.
ffmpeg -y -loglevel error -i "$O/masterspeak-$NAME-tiktok-reels-9x16.mp4" -c:v copy -an "$O/masterspeak-$NAME-no-sound-9x16.mp4"
# Facebook/Instagram feed 4:5 — center crop of the vertical video.
ffmpeg -y -loglevel error -i "$O/masterspeak-$NAME-tiktok-reels-9x16.mp4" -vf "crop=1080:1350:0:300" -c:v libx264 -pix_fmt yuv420p -crf 19 \
  -c:a copy -movflags +faststart "$O/masterspeak-$NAME-facebook-feed-4x5.mp4"
ls -lh $O/masterspeak-$NAME-*.mp4
