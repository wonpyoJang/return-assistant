"""README의 앱 구조 그림을 만든다. 층이나 부품이 바뀌면 고쳐 다시 돌린다.

    python3 docs/design/src/client_architecture.py

GitHub에서는 글꼴이 휴대폰과 컴퓨터마다 달라 글이 넘칠 수 있어, 맥의 크롬으로 PNG를 뽑는다.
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
def band(y,h,name,notes,fill='#f3f4f6'):
    rect(28,y,1144,h,fill,'none',12); n=len(notes); t=y+h/2-(n*22)/2+6
    text(38,t,name,17,INK,True)
    for i,s in enumerate(notes): text(38,t+24+i*22,s,15,SOFT)
# application/ 줄은 맨 위에 Notifier가 한 칸 더 있다.
N=46
def top(k): return Y[k]+14+(N if k=='use' else 0)
def bot(k): return top(k)+64
# 반납 기능의 칸 다섯(마지막은 좁다)과 주차 기록 기능의 칸 하나. 둘 사이 틈으로 app/의 선이 지난다.
W,L,P=156,116,158; X=[178+i*166 for i in range(5)]; PX=1006
mid=[x+W/2 for x in X[:4]]+[X[4]+L/2]; pm=PX+P/2; w2=W*2+10
Y=dict(app=60,ui=178,use=258,dom=436,inf=568,core=710); out=854; F=142
rect(12,12,1176,802,'#fff','#8b8e97',16); text(32,44,'앱',19,INK,True); text(58,44,'Flutter, iOS와 안드로이드',16,SOFT)
text(1168,44,'나머지 세 기능도 같은 네 레이어를 쓴다',16,SOFT,anchor='end')
band(Y['app'],66,'app/',['모두를 조립한다'],'#dfe7ff')
for x,t1,t2 in [(178,'화면 잇기','go_router'),(320,'의존성 주입','진짜와 가짜를 Riverpod으로 고른다'),(610,'기능 잇기','아래 레이어는 app/을 모른다')]:
    text(x,Y['app']+28,t1,17,INK,True); text(x,Y['app']+51,t2,16,SOFT)
band(Y['ui'],48,'ui/',[])
band(Y['use'],92+N,'application/',['일의 차례를','정한다'])
band(Y['dom'],92,'domain/',['구현 없는 약속과','규칙'],'#e8edfb')
band(Y['inf'],92,'infrastructure/',['약속을 지킨다'])
band(Y['core'],92,'core/',['기능들이','함께 쓴다'])
for x,w,n in [(168,798,'반납 기능'),(998,174,'주차 기록 기능')]:
    rect(x,F,w,Y['inf']+92+10-F,'none',INK,12); text(x+14,F+25,n,17,INK,True)
text(178,Y['ui']+30,'화면을 그린다. 사진은 core/camera로 찍고, 색과 버튼은 design/에서 가져온다',16)
text(pm,Y['ui']+30,'점수와 기록 화면',16,anchor='middle')
NY=Y['use']+14  # Notifier 칸의 위
arrow([(mid[0],Y['ui']+48),(mid[0],NY-4)]); text(mid[0]+14,Y['ui']+72,'누름을 전하고 상태를 지켜본다',16,SOFT)
arrow([(pm,Y['ui']+48),(pm,NY-4)])
rect(X[0],NY,X[4]+L-X[0],36,'#fff',LINE,8); text(X[0]+14,NY+24,'ReturnNotifier',17,INK,True); text(X[0]+146,NY+24,'화면의 상태를 갖고, 아래를 차례로 시킨다',16,SOFT)
box(X[0],top('use'),w2,'CheckParking','4초를 넘거나 고장 나면 통과시킨다',BLUE,stroke=BLUE)
box(X[2],top('use'),w2,'SubmitReturn','휴대폰에 먼저 저장하고, 받을 때까지 보낸다')
box(X[4],top('use'),L,'LogReturn','기록을 남긴다')
rect(PX,NY,P,N+64,'#fff',LINE,8); text(pm,NY+49,'ParkingLogNotifier',16,INK,True,'middle'); text(pm,NY+73,'기록과 점수',16,SOFT,anchor='middle')
for i,(n,d) in enumerate([('ParkingJudge','사진 판정'),('LateNotice','늦은 답 알림'),('DraftRepository','끝내지 못한 반납'),('ReturnServer','반납과 결제'),('ReturnLog','끝난 반납')]):
    box(X[i],top('dom'),L if i==4 else W,n,d,BLUE if i==0 else INK,stroke=BLUE if i==0 else LINE)
    arrow([(mid[i],bot('use')),(mid[i],top('dom')-4)],BLUE if i==0 else INK,head='b' if i==0 else 'a')
box(PX,top('dom'),P,'ParkingLogRepository','주차 기록',size=14); arrow([(pm,bot('use')),(pm,top('dom')-4)])
for i,(n,d) in enumerate([('ServerJudge','서버에 묻는다'),('ServerNotice','휴대폰과 서버에 맡긴다'),('DeviceDraftRepository','휴대폰에 남긴다'),('FakeServer','가짜가 답한다')]):
    c=BLUE if i==0 else AMBER if i==3 else INK
    box(X[i],top('inf'),W,n,d,c,stroke=BLUE if i==0 else AMBER if i==3 else LINE,dash='6 5' if i==3 else '',size=14 if i==2 else 17)
    arrow([(mid[i],top('inf')),(mid[i],bot('dom')+4)],BLUE if i==0 else INK,'6 5','b' if i==0 else 'a')
box(PX,top('inf'),P,'DeviceParkingLog','휴대폰에 남긴다',size=16); arrow([(pm,top('inf')),(pm,bot('dom')+4)],INK,'6 5')
# 두 기능을 잇는 app/의 부품
box(884,Y['app']+5,198,'ParkingLogLink','반납을 주차 기록에 넘긴다',h=57)
arrow([(977,Y['app']+62),(977,top('dom')+32),(X[4]+L+4,top('dom')+32)],INK,'6 5')
arrow([(989,Y['app']+62),(989,NY+55),(PX-4,NY+55)])
A=208
box(X[0],top('core'),A,'ApiClient','재시도, 타임아웃, 인증',BLUE,stroke=BLUE); box(X[2],top('core'),W,'PrefsClient','JSON 저장'); box(PX,top('core'),P,'DatabaseClient','표 저장')
n1,n2=368,452
arrow([(mid[0],bot('inf')),(mid[0],top('core')-4)],BLUE,head='b'); arrow([(n1,bot('inf')),(n1,top('core')-4)])
arrow([(n2,bot('inf')),(n2,out-4)]); arrow([(mid[2],bot('inf')),(mid[2],top('core')-4)]); arrow([(pm,bot('inf')),(pm,top('core')-4)])
text(38,out+38,'앱 밖',18,INK,True)
box(X[0],out,A,'판정 서버','Python, Vercel',BLUE,stroke=BLUE); box(396,out,104,'알림','휴대폰 기능')
box(X[2],out,W,'SharedPreferences','휴대폰 저장소',size=16); box(X[3],out,W,'대여와 결제 서버','아직 없다',AMBER,stroke=AMBER,dash='6 5'); box(PX,out,P,'SQLite','휴대폰 저장소')
arrow([(mid[0],bot('core')),(mid[0],out-4)],BLUE,head='b'); text(mid[0]+12,out-14,'HTTPS',16,SOFT)
arrow([(mid[2],bot('core')),(mid[2],out-4)]); arrow([(pm,bot('core')),(pm,out-4)])
G=out+104
box(X[0],G,A,'Gemini','사진을 본다',BLUE,stroke=BLUE); arrow([(mid[0],out+64),(mid[0],G-4)],BLUE,head='b')
arrow([(n1,out+64),(n1,out+86),(n2,out+86),(n2,out+68)],AMBER,'6 5','c'); text(n2+16,out+92,'앱이 꺼졌을 때의 푸시. 키를 넣지 않아 아직 안 된다',16,AMBER)
ly=G+32; lx=n2+16
arrow([(lx,ly),(lx+38,ly)]); text(lx+48,ly+6,'부른다',16)
arrow([(lx+110,ly),(lx+148,ly)],INK,'6 5'); text(lx+158,ly+6,'약속을 구현한다',16)
arrow([(lx+280,ly),(lx+318,ly)],BLUE,head='b'); text(lx+328,ly+6,'AI 판정의 길',16)
rect(lx+428,ly-9,30,18,'#fff',AMBER,4,'5 4'); text(lx+468,ly+6,'가짜이거나 아직 없음',16)
text(lx,ly+34,'사이의 작은 클래스는 뺐다',16,SOFT)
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
