import sys, soundfile as sf
from kokoro_onnx import Kokoro
k=Kokoro(sys.argv[1]+'/kokoro-v1.0.onnx', sys.argv[1]+'/voices-v1.0.bin')
voice, speed, out = sys.argv[2], float(sys.argv[3]), sys.argv[4]
text=sys.stdin.read().strip()
a,sr=k.create(text, voice=voice, speed=speed, lang='en-us' if voice[0]=='a' else 'en-gb')
sf.write(out,a,sr)
