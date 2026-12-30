"""README의 앱 구조 그림을 만든다. 층이나 부품이 바뀌면 고쳐 다시 돌린다.

    python3 docs/design/src/client_architecture.py

GitHub에서는 글꼴이 기기마다 달라 글이 넘칠 수 있어, 맥의 크롬으로 PNG를 뽑는다.
"""
import subprocess
import tempfile
from html import escape
from pathlib import Path

CHROME = '/Applications/Google Chrome.app/Contents/MacOS/Google Chrome'
root = Path(__file__).resolve().parents[3]
OUT = root / 'docs/images/client-architecture.png'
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
    rect(28,y,w,h,fill,'none',12); n=len(notes); t=y+h/2-(n*23)/2+6
    text(44,t,name,18,INK,True)
    for i,s in enumerate(notes): text(44,t+25+i*23,s,16,SOFT)
W=176; X=[232+i*188 for i in range(5)]; mid=[x+W/2 for x in X]; w2=W*2+12
Y=dict(app=60,ui=164,use=250,dom=382,inf=514,core=811); out=957
rect(12,12,1176,905,'#fff','#8b8e97',16); text(32,44,'앱',19,INK,True); text(58,44,'Flutter, iOS와 안드로이드',16,SOFT)
text(1168,44,'그림은 반납 기능이다. 다른 네 기능도 같은 층을 쓴다',16,SOFT,anchor='end')
rect(28,Y['app'],1144,62,'#dfe7ff','none',12); text(44,Y['app']+26,'app/',18,INK,True); text(44,Y['app']+49,'모든 층을 조립한다',16,SOFT)
for x,t1,t2 in [(232,'화면 잇기','go_router'),(420,'부품 끼우기','진짜와 가짜를 Riverpod으로 고른다'),(796,'기능 잇기','기능끼리는 여기서만 만난다. 아래 층은 app/을 모른다')]:
    text(x,Y['app']+26,t1,17,INK,True); text(x,Y['app']+49,t2,16,SOFT)
rect(28,Y['ui'],1144,46,'#f3f4f6','none',12); text(44,Y['ui']+29,'ui/',18,INK,True); text(232,Y['ui']+29,'화면을 그린다',16,INK); text(420,Y['ui']+29,'사진은 core/camera로 찍는다',16,INK); text(796,Y['ui']+29,'색, 글자, 버튼은 design/에서 가져온다',16,INK)
arrow([(514,Y['ui']+46),(514,Y['use']-4)]); text(528,Y['ui']+72,'누름을 전하고 상태를 지켜본다',16,SOFT)
def top(k): return Y[k]+14
def bot(k): return Y[k]+78
band(Y['use'],92,'application/',['ReturnNotifier가','차례로 시킨다'])
box(X[0],top('use'),w2,'CheckParking','4초를 넘거나 고장 나면 통과시킨다',BLUE,stroke=BLUE)
box(X[2],top('use'),w2,'SubmitReturn','기기에 먼저 저장하고, 받을 때까지 보낸다')
box(X[4],top('use'),W,'LogReturn','기록을 남긴다')
band(Y['dom'],92,'domain/',['구현 없는 약속과','규칙 ReturnPolicy'],'#e8edfb')
for i,(n,d) in enumerate([('ParkingJudge','사진 판정'),('LateNotice','늦은 답 알림'),('DraftRepository','하던 반납'),('ReturnServer','반납과 결제'),('ReturnLog','끝난 반납 기록')]):
    box(X[i],top('dom'),W,n,d,BLUE if i==0 else INK,stroke=BLUE if i==0 else LINE)
    arrow([(mid[i],bot('use')),(mid[i],top('dom')-4)],BLUE if i==0 else INK,head='b' if i==0 else 'a')
band(Y['inf'],92,'infrastructure/',['약속을 지킨다'],w=956)
for i,(n,d) in enumerate([('ServerJudge','서버에 묻는다'),('ServerNotice','기기와 서버에 맡긴다'),('DeviceDraftRepository','기기에 남긴다'),('FakeServer','가짜가 답한다'),('ParkingLogLink','app/에 있다')]):
    c=BLUE if i==0 else AMBER if i==3 else INK
    box(X[i],top('inf'),W,n,d,c,'#dfe7ff' if i==4 else '#fff',stroke=BLUE if i==0 else AMBER if i==3 else LINE,dash='6 5' if i==3 else '',size=15 if i==2 else 17)
    arrow([(mid[i],top('inf')),(mid[i],bot('dom')+4)],BLUE if i==0 else INK,'6 5','b' if i==0 else 'a')
band(Y['core'],92,'core/',['기능들이','함께 쓴다'])
A=236
box(X[0],top('core'),A,'ApiClient','재시도, 시간 한도, 인증',BLUE,stroke=BLUE); box(X[2],top('core'),W,'PrefsClient','JSON 저장'); box(X[4],top('core'),W,'DatabaseClient','표 저장')
arrow([(mid[0],bot('inf')),(mid[0],top('core')-4)],BLUE,head='b'); arrow([(446,bot('inf')),(446,top('core')-4)])
arrow([(539,bot('inf')),(539,out-4)]); arrow([(mid[2],bot('inf')),(mid[2],top('core')-4)]); rect(X[4],616,W,167,'#fff',LINE,8); text(mid[4],641,'주차 기록 기능',17,INK,True,'middle')
for i,n in enumerate(['ui/','application/','domain/','infrastructure/']):
    rect(X[4]+10,652+i*31,W-20,27,'#e8edfb' if i==2 else '#f3f4f6','none',5); text(mid[4],671+i*31,n,16,INK,anchor='middle')
arrow([(mid[4],bot('inf')),(mid[4],612)]); arrow([(mid[4],783),(mid[4],top('core')-4)])
text(44,out+38,'앱 밖',18,INK,True)
box(X[0],out,A,'판정 서버','Python, Vercel',BLUE,stroke=BLUE); box(482,out,114,'알림','휴대폰 기능')
box(X[2],out,W,'SharedPreferences','휴대폰 저장소'); box(X[3],out,W,'대여와 결제 서버','아직 없다',AMBER,stroke=AMBER,dash='6 5'); box(X[4],out,W,'SQLite','휴대폰 저장소')
arrow([(mid[0],bot('core')),(mid[0],out-4)],BLUE,head='b'); text(mid[0]+12,out-14,'HTTPS',16,SOFT)
arrow([(mid[2],bot('core')),(mid[2],out-4)]); arrow([(mid[4],bot('core')),(mid[4],out-4)])
G=out+104
box(X[0],G,A,'Gemini','사진을 본다',BLUE,stroke=BLUE); arrow([(mid[0],out+64),(mid[0],G-4)],BLUE,head='b')
arrow([(446,out+64),(446,out+86),(539,out+86),(539,out+68)],AMBER,'6 5','c'); text(556,out+92,'앱이 꺼졌을 때의 푸시. 키를 넣지 않아 아직 안 된다',16,AMBER)
ly=G+32
arrow([(556,ly),(594,ly)]); text(604,ly+6,'부른다',16)
arrow([(666,ly),(704,ly)],INK,'6 5'); text(714,ly+6,'약속을 구현한다',16)
arrow([(836,ly),(874,ly)],BLUE,head='b'); text(884,ly+6,'AI 판정의 길',16)
rect(984,ly-9,30,18,'#fff',AMBER,4,'5 4'); text(1024,ly+6,'가짜이거나 아직 없음',16)
text(556,ly+34,'사이의 작은 클래스는 뺐다',16,SOFT)
H=G+78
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
        f'--screenshot={OUT}', page.as_uri(),
    ], check=True, stderr=subprocess.DEVNULL)
