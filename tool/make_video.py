"""Builds the Badel walkthrough video from the frames made by video_test.dart.

  flutter test tool/video_test.dart
  python tool/make_video.py

Writes store/badel-demo.mp4 (1080x1920, 30 fps, H.264) and a small
store/badel-demo.gif for the GitHub README.
"""
import json
import os
import shutil
import subprocess
import sys

V = 'build/video'
TMP = os.path.join(V, 'clips')
FFMPEG = shutil.which('ffmpeg') or sys.exit('ffmpeg not found')
SCREEN = (160, 360, 760, 1520)  # x, y, w, h of the phone screen on the stage
FADE = 0.35


def run(args):
    subprocess.run([FFMPEG, '-y', '-loglevel', 'error', *args], check=True)


def still(png, seconds, out):
    run(['-loop', '1', '-framerate', '30', '-t', str(seconds), '-i', png,
         '-vf', f'fade=t=in:st=0:d={FADE},fade=t=out:st={seconds - FADE}:d={FADE},format=yuv420p',
         '-c:v', 'libx264', '-preset', 'slow', '-crf', '19', '-r', '30', out])


def section(name, out):
    frames = sorted(f for f in os.listdir(os.path.join(V, name)) if f.endswith('.png'))
    seconds = len(frames) / 30
    x, y, w, h = SCREEN
    graph = (f'[0:v]scale={w}:{h}:flags=lanczos,setsar=1[app];'
             f'[1:v][app]overlay={x}:{y}:shortest=1[t];'
             f'[t][2:v]overlay=0:0:shortest=1,'
             f'fade=t=in:st=0:d={FADE},fade=t=out:st={seconds - FADE:.2f}:d={FADE},format=yuv420p')
    run(['-framerate', '30', '-i', os.path.join(V, name, '%04d.png'),
         '-loop', '1', '-framerate', '30', '-i', os.path.join(V, f'{name}.bg.png'),
         '-loop', '1', '-framerate', '30', '-i', os.path.join(V, 'bezel.png'),
         '-filter_complex', graph, '-t', f'{seconds:.2f}',
         '-c:v', 'libx264', '-preset', 'slow', '-crf', '19', '-r', '30', out])
    return seconds


def main():
    os.makedirs(TMP, exist_ok=True)
    sections = json.load(open(os.path.join(V, 'sections.json'), encoding='utf8'))
    clips, total = [], 0.0
    still(os.path.join(V, 'intro.png'), 3.0, os.path.join(TMP, '00_intro.mp4'))
    clips.append('00_intro.mp4')
    total += 3
    for s in sections:
        out = f"{s['name']}.mp4"
        total += section(s['name'], os.path.join(TMP, out))
        clips.append(out)
        print('made', out)
    still(os.path.join(V, 'outro.png'), 4.0, os.path.join(TMP, '99_outro.mp4'))
    clips.append('99_outro.mp4')
    total += 4
    with open(os.path.join(TMP, 'list.txt'), 'w') as f:
        f.writelines(f"file '{c}'\n" for c in clips)
    os.makedirs('store', exist_ok=True)
    run(['-f', 'concat', '-safe', '0', '-i', os.path.join(TMP, 'list.txt'), '-c', 'copy',
         '-movflags', '+faststart', 'store/badel-demo.mp4'])
    # Short GIF for the README: categories, item page and chat.
    gif_parts = [c for c in clips if c.startswith(('03_', '05_', '06_'))]
    with open(os.path.join(TMP, 'gif.txt'), 'w') as f:
        f.writelines(f"file '{c}'\n" for c in gif_parts)
    run(['-f', 'concat', '-safe', '0', '-i', os.path.join(TMP, 'gif.txt'),
         '-vf', 'fps=12,scale=360:-1:flags=lanczos,split[a][b];[a]palettegen=max_colors=128[p];[b][p]paletteuse=dither=bayer',
         'store/badel-demo.gif'])
    print(f'store/badel-demo.mp4 ({total:.0f} s) and store/badel-demo.gif')


main()
