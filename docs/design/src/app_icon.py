"""앱 아이콘을 그려 아이폰과 안드로이드의 자리에 넣는다. 맥과 크롬이 필요하다.

두 기기가 같은 그림을 쓴다. 안드로이드는 가장자리를 기기마다 다르게 자르므로
보이는 가운데 72dp에 같은 그림을 맞춘다.
"""

import json
import subprocess
import tempfile
from pathlib import Path

ROOT = Path(__file__).resolve().parents[3]
CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
IOS = ROOT / 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
ANDROID = ROOT / 'android/app/src/main/res'
SIZE = 1024

# lib/design/tokens/colors.dart의 pin과 warning
BLUE, YELLOW, WHITE = '#2B63F0', '#FFC107', '#FFFFFF'

# (굵기, 길). 둥근 부분이 자전거 바퀴인 P와 체크다.
LETTER = (92, 'M308,420a212,212 0 1,1 424,0a212,212 0 1,1 -424,0M308,420V816')
CHECK = (70, 'M428,426l64,64l122,-134')


def picture(letter, check, ground=None):
    strokes = ''.join(
        f'<path d="{path}" fill="none" stroke="{color}" stroke-width="{width}"'
        ' stroke-linecap="round" stroke-linejoin="round"/>'
        for (width, path), color in ((LETTER, letter), (CHECK, check))
    )
    back = f'<rect width="{SIZE}" height="{SIZE}" fill="{ground}"/>' if ground else ''
    return (
        f'<svg xmlns="http://www.w3.org/2000/svg" width="{SIZE}"'
        f' height="{SIZE}" style="display:block">{back}{strokes}</svg>'
    )


def png(svg, out):
    with tempfile.TemporaryDirectory() as work:
        page = Path(work, 'page.html')
        page.write_text(f'<body style="margin:0">{svg}')
        subprocess.run([
            CHROME, '--headless', '--disable-gpu', '--hide-scrollbars',
            f'--user-data-dir={work}/profile', '--force-device-scale-factor=1',
            '--default-background-color=00000000',
            f'--window-size={SIZE},{SIZE}', f'--screenshot={out}',
            page.as_uri(),
        ], check=True, stderr=subprocess.DEVNULL)


def ios():
    # 어두운 아이콘의 바탕과 물들인 아이콘의 색은 아이폰이 정한다.
    looks = [
        ('AppIcon.png', None, picture(WHITE, YELLOW, BLUE)),
        ('AppIcon-dark.png', 'dark', picture(WHITE, YELLOW)),
        ('AppIcon-tinted.png', 'tinted', picture(WHITE, '#B8B8B8', '#000000')),
    ]
    images = []
    for name, look, svg in looks:
        png(svg, IOS / name)
        image = {
            'filename': name, 'idiom': 'universal', 'platform': 'ios',
            'size': f'{SIZE}x{SIZE}',
        }
        if look:
            image['appearances'] = [{'appearance': 'luminosity', 'value': look}]
        images.append(image)
    contents = {'images': images, 'info': {'author': 'xcode', 'version': 1}}
    (IOS / 'Contents.json').write_text(json.dumps(contents, indent=2) + '\n')


def android():
    strokes = ''.join(f'''
        <path
            android:pathData="{path}"
            android:strokeColor="{color}"
            android:strokeWidth="{width}"
            android:strokeLineCap="round"
            android:strokeLineJoin="round" />'''
        for (width, path), color in ((LETTER, WHITE), (CHECK, YELLOW))
    )
    head = '<?xml version="1.0" encoding="utf-8"?>\n<!-- docs/design/src/app_icon.py가 만든다. -->\n'
    space = 'xmlns:android="http://schemas.android.com/apk/res/android"'
    (ANDROID / 'drawable/ic_launcher_foreground.xml').write_text(f'''{head}<vector {space}
    android:width="108dp"
    android:height="108dp"
    android:viewportWidth="108"
    android:viewportHeight="108">
    <group
        android:scaleX="{72 / SIZE}"
        android:scaleY="{72 / SIZE}"
        android:translateX="18"
        android:translateY="18">{strokes}
    </group>
</vector>
''')
    (ANDROID / 'values/ic_launcher_background.xml').write_text(f'''{head}<resources>
    <color name="ic_launcher_background">{BLUE}</color>
</resources>
''')
    folder = ANDROID / 'mipmap-anydpi'
    folder.mkdir(exist_ok=True)
    (folder / 'ic_launcher.xml').write_text(f'''{head}<adaptive-icon {space}>
    <background android:drawable="@color/ic_launcher_background" />
    <foreground android:drawable="@drawable/ic_launcher_foreground" />
    <monochrome android:drawable="@drawable/ic_launcher_foreground" />
</adaptive-icon>
''')


ios()
android()
