"""문서의 구조 그림을 그리는 도구. 그림마다 있는 스크립트가 함께 쓴다.

GitHub에서는 글꼴이 휴대폰과 컴퓨터마다 달라 글이 넘칠 수 있어, 맥의 크롬으로 PNG를 뽑는다.
"""
import subprocess
import tempfile
from html import escape
from pathlib import Path

CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
root = Path(__file__).resolve().parents[3]
INK,SOFT,LINE,BLUE,AMBER='#15171c','#565b66','#c9ccd4','#2450d6','#b45309'
o=[]
def rect(x,y,w,h,fill='#fff',stroke=LINE,r=10,dash='',sw=1.5):
    o.append(f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="{r}" fill="{fill}" stroke="{stroke}" stroke-width="{sw}"'+(f' stroke-dasharray="{dash}"' if dash else '')+'/>')
def text(x,y,s,size=17,fill=INK,bold=False,anchor='start'):
    o.append(f'<text x="{x}" y="{y}" font-size="{size}" fill="{fill}" text-anchor="{anchor}"'+(' font-weight="700"' if bold else '')+f'>{escape(s)}</text>')
def box(x,y,w,name,sub,color=INK,fill='#fff',stroke=LINE,dash='',h=64,size=17):
    rect(x,y,w,h,fill,stroke,8,dash); c=x+w/2
    text(c,y+27,name,size,color,True,'middle'); text(c,y+50,sub,16,SOFT,anchor='middle')
def arrow(pts,color=INK,dash='',head='a'):
    d='M'+' L'.join(f'{x} {y}' for x,y in pts)
    o.append(f'<path d="{d}" fill="none" stroke="{color}" stroke-width="2"'+(f' stroke-dasharray="{dash}"' if dash else '')+f' marker-end="url(#{head})"/>')
def band(y,h,name,notes,fill='#f3f4f6',w=1144):
    rect(28,y,w,h,fill,'none',12); n=len(notes); t=y+h/2-(n*22)/2+6
    text(38,t,name,17,INK,True)
    for i,s in enumerate(notes): text(38,t+24+i*22,s,15,SOFT)
def save(out,H):
    m=lambda i,c:f'<marker id="{i}" viewBox="0 0 10 10" refX="8" refY="5" markerWidth="6" markerHeight="6" orient="auto-start-reverse"><path d="M0 0L10 5L0 10z" fill="{c}"/></marker>'
    svg=f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1200 {H}" width="1200" height="{H}" font-family="SUIT,\'Apple SD Gothic Neo\',sans-serif"><defs>{m("a",INK)}{m("b",BLUE)}{m("c",AMBER)}</defs><rect width="1200" height="{H}" fill="#fff"/>'+'\n'.join(o)+'</svg>\n'
    fonts = ''.join(
        f"@font-face{{font-family:SUIT;font-weight:{w};src:url({(root / f'assets/design/fonts/suit/SUIT-{n}.otf').as_uri()})}}"
        for n, w in [('Regular', 400), ('SemiBold', 700)]
    )
    with tempfile.TemporaryDirectory() as work:
        page = Path(work, 'page.html')
        page.write_text(f'<meta charset="utf-8"><style>body{{margin:0}}svg{{display:block}}{fonts}</style>{svg}')
        subprocess.run([
            CHROME, '--headless', '--disable-gpu', '--hide-scrollbars',
            '--allow-file-access-from-files', f'--user-data-dir={work}/profile',
            '--force-device-scale-factor=2', f'--window-size=1200,{H}',
            f'--screenshot={out}', page.as_uri(),
        ], check=True, stderr=subprocess.DEVNULL)
