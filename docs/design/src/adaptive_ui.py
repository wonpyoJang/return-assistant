"""코드 구조 문서의 「창과 휴대폰에 맞추는 구조」 그림을 만든다.

    python3 docs/design/src/adaptive_ui.py
"""
from diagram import *

OUT = root / 'docs/images/adaptive-ui.png'
GRAY='#dfe2e8'
# 왼쪽은 창과 설정에 맞추는 길, 오른쪽은 휴대폰마다 다른 기능의 길이다.
A,B=178,836; W3=190; X=[A+i*200 for i in range(3)]; BW=324
Y=dict(ui=60,des=212,ask=356,flu=500,pho=662)
rect(12,12,1176,596,'#fff','#8b8e97',16); text(32,44,'앱',19,INK,True)
text(1168,44,'application/과 domain/은 창도 운영체제도 모른다',16,SOFT,anchor='end')
band(Y['ui'],92,'ui/',['기능의 화면'])
band(Y['des'],92,'design/',['레이아웃과','컴포넌트'],w=752)
band(Y['ask'],92,'판단',['design/ 안의','공통 기준'],'#dfe7ff',w=780)
band(Y['flu'],92,'Flutter',['휴대폰의 값을','전해 준다'],w=780)
T=14
box(X[0],Y['ui']+T,W3,'주행','지도와 요금'); box(X[1],Y['ui']+T,W3,'완료와 안내 창','결과와 할 일')
box(X[2],Y['ui']+T,402,'촬영','반납 사진과 고장 사진'); box(990,Y['ui']+T,170,'장소 찾기','운영체제별 머리줄')
for i,(n,d) in enumerate([('ReadingWidth','폭을 한도까지만'),('Popup','접힌 선을 비켜 간다'),('ShootingLayout','셔터 자리를 옮긴다')]):
    box(X[i],Y['des']+T,W3,n,d)
for i,(n,d) in enumerate([('isLargeText','글자가 1.5배를 넘나'),('window.dart','넓나, 낮나, 반 접었나'),('Tone','밝기와 대비에 맞는 색')]):
    box(X[i],Y['ask']+T,W3,n,d,BLUE,stroke=BLUE)
box(X[0],Y['flu']+T,390,'MediaQuery','창 크기, 접힌 선, 글자 크기, 대비'); box(X[2],Y['flu']+T,W3,'Theme','밝기와 운영체제')
# 오른쪽 길
rect(824,Y['des'],348,236,'#f3f4f6','none',12); text(836,Y['des']+27,'core/',17,INK,True); text(888,Y['des']+27,'휴대폰 기능과 화면 넘기기',16,SOFT)
CW=157
box(B,Y['des']+44,CW,'ShutterKeys','옆 버튼으로 찍기'); box(B+CW+10,Y['des']+44,CW,'DeviceCamera','막혔으면 설정 열기',size=16)
box(B,Y['des']+152,BW,'SlidePageTransitions','손가락을 따라 돌아가기는 아이폰만')
rect(824,Y['flu'],348,92,'#f3f4f6','none',12)
box(B,Y['flu']+T,BW,'Swift와 Kotlin','둘 다 옆 버튼과 설정 열기를 맡는다')
# 레이어끼리의 화살표
M=X[0]+W3/2
def down(x,a,b,label): arrow([(x,a),(x,b-4)]); text(x+14,(a+b)/2+6,label,16,SOFT)
down(M,Y['ui']+92,Y['des'],'배치를 맡긴다'); down(M,Y['des']+92,Y['ask'],'창과 설정을 묻는다'); down(M,Y['ask']+92,Y['flu'],'값을 읽는다')
arrow([(794,Y['ui']+92),(794,Y['ask']-4)]); text(780,Y['ui']+128,'화면이 직접 묻기도 한다',16,SOFT,anchor='end')
C=B+CW/2; D=C+CW+10; down(C,Y['ui']+92,Y['des'],'사진을 찍는다'); down(C,Y['ask']+92,Y['flu'],'채널로 부르고 듣는다')
arrow([(824,Y['des']+184),(816,Y['des']+184),(816,Y['ask']+118),(X[2]+W3/2,Y['ask']+118),(X[2]+W3/2,Y['flu']+T-4)]); text(X[2]+W3/2-14,Y['ask']+124,'장소 찾기의 머리줄도 읽는다',16,SOFT,anchor='end')
# 휴대폰
text(38,Y['pho']+44,'휴대폰',18,INK,True); rect(A,Y['pho'],590,76,'#fff',LINE,8)
for y,n,d in [(30,'아이폰','대비 증가를 전해 준다. 접힌 선은 아직 읽지 못한다'),(57,'안드로이드','접힌 선을 전해 준다. 고대비는 Flutter가 전하지 않는다')]:
    text(A+16,Y['pho']+y,n,17,INK,True); text(A+112,Y['pho']+y,d,16,SOFT)
arrow([(M,Y['pho']),(M,Y['flu']+96)],INK,'6 5'); text(M+14,Y['flu']+132,'바뀔 때마다 알려 준다',16,SOFT)
rect(B,Y['pho'],BW,76,'#fff',LINE,8); text(C,Y['pho']+45,'설정 앱',17,INK,True,'middle'); text(D,Y['pho']+45,'옆 버튼',17,INK,True,'middle')
arrow([(C,Y['flu']+92),(C,Y['pho']-4)]); arrow([(D,Y['pho']),(D,Y['flu']+96)],INK,'6 5')
text(C+14,Y['flu']+132,'연다',16,SOFT); text(D-14,Y['flu']+132,'누르면 알린다',16,SOFT,anchor='end')
# 창마다 달라지는 모습
S=806; text(32,S,'창에 따라 달라지는 모습',19,INK,True); text(262,S,'기기 이름으로 나누지 않는다. 촬영은 겹치면 반 접힘, 넓음, 낮음 순서로 고른다',16,SOFT)
def frame(x,y,w,h): rect(x,y,w,h,'#fff',INK,10,sw=2)
def view(x,y,w,h): rect(x,y,w,h,GRAY,'none',5)
def dot(x,y): o.append(f'<circle cx="{x}" cy="{y}" r="9" fill="{BLUE}"/>')
def bar(x,y,w): rect(x,y,w,7,'#aeb3bf','none',3)
K=[146+i*227 for i in range(5)]; U=S+28; V=U+160
x=K[0]-38; frame(x,U,76,150); view(x+7,U+16,62,100); dot(K[0],U+100); bar(x+14,U+128,48)
x=K[1]-62; frame(x,U+30,124,104); view(x+7,U+37,82,90); dot(x+106,U+92)
x=K[2]-88; frame(x,U+10,176,130); view(x+8,U+26,126,86); dot(x+155,U+84); bar(x+30,U+122,80)
x=K[3]-38; frame(x,U,76,150); view(x+7,U+16,62,52); o.append(f'<path d="M{x-10} {U+75}H{x+86}" stroke="{AMBER}" stroke-width="2" stroke-dasharray="5 4"/>'); dot(K[3],U+104); bar(x+14,U+128,48)
x=K[4]-94; frame(x,U+10,188,130); view(x+8,U+18,106,114); [bar(x+124,U+30+i*18,54) for i in range(4)]; rect(x+124,U+114,54,14,INK,'none',7)
for k,(n,c,r) in zip(K,[('촬영, 보통 휴대폰','그 밖의 창','셔터를 그림 위에'),('촬영, 낮은 창','높이 480 미만','셔터를 오른쪽에'),('촬영, 넓은 창','폭 600 이상','셔터를 엄지 자리에'),('촬영, 반 접힘','위아래로 접었을 때 **','그림은 위, 셔터는 아래'),('주행, 나란히','폭 840 이상 *','지도 옆에 요금')]):
    text(k,V+20,n,17,INK,True,'middle'); text(k,V+44,c,16,BLUE,anchor='middle'); text(k,V+67,r,16,SOFT,anchor='middle')
for i,t in enumerate(['* 폭 600 이상이고 높이 700 미만일 때도. 큰 글자에서는 나란히 두지 않는다','** 안드로이드만. 책처럼 접으면 그림은 왼쪽, 셔터는 오른쪽에 둔다','폭이 좁은 휴대폰은 세로로 고정해, 낮은 창은 플립의 바깥 화면 같은 창이다']):
    text(32,V+106+i*26,t,16,SOFT)
ly=V+100; arrow([(760,ly),(798,ly)]); text(808,ly+6,'부른다',16); arrow([(880,ly),(918,ly)],INK,'6 5'); text(928,ly+6,'알려 준다',16)
text(1168,ly+6,'작은 것은 뺐다',16,SOFT,anchor='end')
save(OUT,V+182)
