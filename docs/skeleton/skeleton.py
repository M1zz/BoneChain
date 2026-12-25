# Draws the skeleton used by the app: every bone is an outline in the drawing's own coordinates
# (320 x 640, midline x = 160), shaded as a rounded solid lit from the upper left.
import math, os, sys, json
from PIL import Image, ImageDraw, ImageFilter, ImageChops, ImageOps
SS=12; OUT=6; MID=160
BONE=((104,62,44),(238,214,182),(255,250,238))
BACK=((78,34,30),(186,146,120),(222,190,160))
CART=((110,84,78),(203,200,192),(238,238,232))
TOOTH=((140,110,90),(250,244,230),(255,255,255))

def spline(p,closed,n=10):
    m=len(p); out=[]
    rng=range(m) if closed else range(m-1)
    for i in rng:
        g=(lambda k:p[k%m]) if closed else (lambda k:p[max(0,min(m-1,k))])
        a,b,c,d=g(i-1),g(i),g(i+1),g(i+2)
        for s in range(n):
            t=s/n; t2=t*t; t3=t2*t
            out.append(tuple(.5*(2*b[k]+(c[k]-a[k])*t+(2*a[k]-5*b[k]+4*c[k]-d[k])*t2+(3*b[k]-a[k]-3*c[k]+d[k])*t3) for k in range(len(b))))
    if not closed: out.append(tuple(p[-1]))
    return out
def blob(*p): return spline(p,True)
def tube(*p):
    """points (x, y, half width) along a centre line, with rounded ends"""
    c=spline(p,False,12); L=[];R=[]
    for i,(x,y,w) in enumerate(c):
        a=c[max(0,i-1)]; b=c[min(len(c)-1,i+1)]
        dx,dy=b[0]-a[0],b[1]-a[1]; l=math.hypot(dx,dy) or 1
        L.append((x-dy/l*w,y+dx/l*w)); R.append((x+dy/l*w,y-dx/l*w))
    def cap(q,prev):
        ang=math.atan2(q[1]-prev[1],q[0]-prev[0])
        return [(q[0]+q[2]*math.cos(ang+t),q[1]+q[2]*math.sin(ang+t)) for t in [math.pi/2-math.pi*k/8 for k in range(9)]]
    return L+cap(c[-1],c[-2])+R[::-1]+cap(c[0],c[1])
def oval(x,y,rx,ry,deg=0):
    a=math.radians(deg); r=[]
    for k in range(40):
        t=2*math.pi*k/40; u,v=rx*math.cos(t),ry*math.sin(t)
        r.append((x+u*math.cos(a)-v*math.sin(a),y+u*math.sin(a)+v*math.cos(a)))
    return r

class Layer:
    def __init__(s,box): s.box=box; s.im=Image.new("RGBA",((box[2]-box[0])*OUT,(box[3]-box[1])*OUT),(0,0,0,0))
    def bone(s,polys,r=3,tone=BONE,lines=(),pits=(),ridges=(),sides=(1,-1),depth=1.0):
        for sd in sides: s._one([[(MID+sd*x,y) for x,y in p] for p in polys],r,tone,
              [([(MID+sd*x,y) for x,y in spline(l,False,8)],w,k) for l,w,k in lines],
              [([(MID+sd*x,y) for x,y in p],k) for p,k in pits],
              [([(MID+sd*x,y) for x,y in spline(l,False,8)],w,k) for l,w,k in ridges],depth)
    def _one(s,polys,r,tone,lines,pits,ridges,depth):
        xs=[x for p in polys for x,_ in p]; ys=[y for p in polys for _,y in p]
        x0,y0=math.floor(min(xs))-4,math.floor(min(ys))-4; x1,y1=math.ceil(max(xs))+4,math.ceil(max(ys))+4
        W,H=(x1-x0)*SS,(y1-y0)*SS; f=lambda p:[((x-x0)*SS,(y-y0)*SS) for x,y in p]
        m=Image.new("L",(W,H),0); d=ImageDraw.Draw(m)
        for p in polys: d.polygon(f(p),fill=255)
        w2,h2=W//2,H//2; m=m.resize((w2,h2),Image.BOX); q=SS//2
        h=m.filter(ImageFilter.GaussianBlur(r*q*.55)); h2_=m.filter(ImageFilter.GaussianBlur(max(1,r*q*.18)))
        def tilt(a,k):
            A=ImageChops.offset(a,k,k); B=ImageChops.offset(a,-k,-k); return ImageChops.subtract(B,A,1.0,128)
        k=max(1,int(r*q*.28)); k2=max(1,int(r*q*.12))
        L=ImageChops.blend(tilt(h,k),tilt(h2_,k2),.4)
        L=L.point(lambda v:max(0,min(255,int(150+(v-128)*1.05*depth))))
        # edges fall away from the light
        core=h.point(lambda v:max(0,min(255,int((v-105)*2.1)))); L=ImageChops.multiply(L,core.point(lambda v:150+v*105//255))
        # grain
        n=Image.effect_noise((w2,h2),22).filter(ImageFilter.GaussianBlur(1.6)); L=ImageChops.add(L,n,1.0,-128)
        def stroke(items,sign):
            nonlocal L
            for l,w,kk in items:
                t=Image.new("L",(W,H),0); ImageDraw.Draw(t).line(f(l),fill=255,width=max(1,int(w*SS)),joint="curve")
                t=t.resize((w2,h2),Image.BOX).filter(ImageFilter.GaussianBlur(max(.6,w*q*.3))).point(lambda v:int(v*kk))
                L=ImageChops.subtract(L,t) if sign<0 else ImageChops.add(L,t)
        stroke(ridges,1); stroke(lines,-1)
        for p,kk in pits:
            t=Image.new("L",(W,H),0); ImageDraw.Draw(t).polygon(f(p),fill=255)
            t=t.resize((w2,h2),Image.BOX)
            if kk>=1: hole=t; t=t.filter(ImageFilter.GaussianBlur(1.5))
            else: t=t.filter(ImageFilter.GaussianBlur(q*.8))
            L=ImageChops.subtract(L,t.point(lambda v:min(255,int(v*kk))))
        c=ImageOps.colorize(L,tone[0],tone[2],tone[1],blackpoint=20,midpoint=140,whitepoint=225)
        # outline
        inner=m.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(.7))
        c=Image.composite(c,Image.new("RGB",(w2,h2),tuple(int(v*.72) for v in tone[0])),inner)
        px,py=(x0-s.box[0])*OUT,(y0-s.box[1])*OUT
        # contact shadow only on what is already drawn
        sh=ImageChops.offset(m,2,4).filter(ImageFilter.GaussianBlur(5)).point(lambda v:int(v*.5))
        full=Image.new("L",s.im.size,0); full.paste(sh,(px,py)); a=s.im.getchannel("A")
        dark=Image.composite(Image.new("RGB",s.im.size,(60,14,16)),s.im.convert("RGB"),full); s.im=dark; s.im.putalpha(a)
        top=c.convert("RGBA"); top.putalpha(m); big=Image.new("RGBA",s.im.size,(0,0,0,0)); big.paste(top,(px,py)); s.im=Image.alpha_composite(s.im,big)

def T(i): return 149.5+11*(i-1)       # centre of thoracic vertebra i

def vertebra(L,y,w,h,tp,tr,tone=BONE):
    "tp: reach of the side processes, tr: their half height"
    L.bone([tube((w*.7,y-h*.12,tr),(tp*.75,y-h*.1,tr*.75),(tp,y-h*.05,tr*.95))],r=2,tone=tone)
    L.bone([blob((-w,y-h/2),(-w*.5,y-h/2+.5),(0,y-h/2+.7),(w*.5,y-h/2+.5),(w,y-h/2),(w*1.02,y-h*.3),(w*.86,y),(w*1.02,y+h*.3),(w,y+h/2),(w*.5,y+h/2-.4),(0,y+h/2-.6),(-w*.5,y+h/2-.4),(-w,y+h/2),(-w*1.02,y+h*.3),(-w*.86,y),(-w*1.02,y-h*.3))],
        r=3,tone=tone,sides=(1,),lines=[(((-w*.8,y-h*.33),(0,y-h*.28),(w*.8,y-h*.33)),.35,.22),(((-w*.8,y+h*.33),(0,y+h*.28),(w*.8,y+h*.33)),.35,.22)],pits=[(oval(-w*.3,y+.3,.45,.6),.5),(oval(w*.35,y-.2,.4,.5),.5)])
def disc(L,y,w,h): L.bone([oval(0,y,w,h)],r=1.5,tone=CART,sides=(1,))

def arm():
    L=Layer((18,136,302,424))
    # scapula
    L.bone([blob((33,151),(38,148),(46,151),(52,155),(58,158),(59,165),(57,171),(53,176),(50,190),(47,208),(44,221),(40,222),(37,212),(34,195),(32,175),(31,160))],r=6,tone=BACK,
        ridges=[(((56,176),(51,192),(46,212)),1.6,.25)],pits=[(blob((37,165),(50,163),(50,178),(45,200),(40,205),(37,185)),.16)])
    # acromion and coracoid
    L.bone([tube((50,153,1.8),(57,147.5,2.6),(64,146,3.2),(69,149.5,3))],r=3)
    # humerus
    L.bone([oval(64,161,7.6,8),blob((62,154),(70,153),(75,157.5),(76,165),(74,176),(74.6,190),(76.5,210),(78.5,232),(81,246),(88,257),(89.5,262),(87,267),(82,266.5),(78,268.5),(72.5,267),(69.5,262),(71.5,257),(75,247),(73.5,232),(70.5,210),(67.5,190),(65,176),(60,168))],r=5,
        lines=[(((69,154),(68,163),(68.5,174)),.9,.33),(((58.5,167),(63,169.5),(67,168)),.6,.22),(((79.5,259),(80.2,266)),.6,.3)],pits=[(blob((76,257),(80,254.5),(83,257),(80,260)),.38)],ridges=[(((72.8,180),(74,196),(75,206)),1.0,.18)])
    L.bone([tube((55,159,2.0),(59,161,2.0))],r=2)
    # ulna (medial), radius (lateral)
    L.bone([blob((74.5,267),(79,268.5),(81.5,268),(82,274),(82.6,284),(86.5,305),(92.5,330),(97.2,345),(98.4,349),(96.4,352),(93.6,350.6),(92.4,346),(87.6,331),(81.4,307),(77.4,286),(75.4,275))],r=3.4,pits=[(oval(78.5,271.5,1.8,1.2),.25)])
    L.bone([blob((82.8,268.6),(87,267.6),(90.8,268.6),(90.6,273),(88.4,276.5),(89.4,281),(91.8,290),(98,309),(103.6,328),(108.4,341),(111,349),(110.4,353.6),(106,352.4),(99.8,351.4),(98.8,346),(98.4,340),(94.8,328),(89.4,309),(85.6,292),(84,281),(84.6,276),(82.6,273))],r=3.4,
        lines=[(((83,273),(87,274),(90.6,273)),.5,.3)],pits=[(oval(86.6,282.5,1.2,2),.3)])
    # carpals: scaphoid, lunate, triquetrum, pisiform, trapezium, trapezoid, capitate, hamate
    for x,y,rx,ry,a in [(107.4,357,3.6,2.5,55),(102.4,355.4,2.7,2.4,10),(98.2,356.8,2.3,2.1,0),(111,362,2.7,2.3,30),(107.8,362.6,2.1,2.1,0),(104,361.8,2.4,3.4,-12),(99.8,362,2.7,2.7,0),(96.8,359.6,1.5,1.5,0)]:
        L.bone([oval(x,y,rx,ry,a)],r=2)
    def digit(p,ws):
        for (x0,y0),(x1,y1),w in zip(p,p[1:],ws):
            l=math.hypot(x1-x0,y1-y0); ux,uy=(x1-x0)/l,(y1-y0)/l; g=.55
            q=lambda t,k:(x0+(x1-x0)*t,y0+(y1-y0)*t,w*k)
            t0=(w*1.0+g*.5)/l; t1=1-t0
            L.bone([tube(q(t0,1.05),q(t0+.12,.85),q(.5,.62),q(t1-.12,.85),q(t1,1.0))],r=1.7)
    digit([(112.6,364.6),(119.4,375.4),(124.6,384),(127.6,391)],[1.9,1.7,1.35])
    digit([(108.4,365.2),(113.2,383.6),(116,395.6),(117.4,403),(118.4,408.6)],[1.85,1.6,1.3,1.05])
    digit([(104.8,365.6),(107.2,385.2),(108.6,398.4),(109.2,406.8),(109.6,412.8)],[1.85,1.65,1.35,1.05])
    digit([(101.6,365.2),(101.4,383.8),(101.2,396),(101,403.8),(100.8,409.6)],[1.7,1.5,1.25,1.0])
    digit([(98.6,364.8),(95.8,381.6),(93.6,391),(92.4,396.8),(91.6,402)],[1.6,1.35,1.1,.95])
    return L

RW=[27,40,49,55.5,60,63,65,66,65.5,63]; LY=[7,13,18,21,24,27,29,31,32,32]
JX=[18,23,28,32,35.5,39,43,49,55,59]; JY=[165,189,205,221,236,250,263,274,283,289]
SY=[167,187.5,197,206,214.5,222,229]
def chest():
    L=Layer((84,136,236,304))
    # back of the ribs
    for i in range(12,0,-1):
        t=T(i)-1
        if i==12: p=[(6,t,1.8),(16,t+5,1.9),(27,t+14,1.7),(35,t+25,1.0)]
        elif i==11: p=[(6,t,1.9),(20,t+3,2.1),(38,t+12,2.0),(49,t+24,1.7),(52,t+32,1.0)]
        else:
            w,l=RW[i-1],t+LY[i-1]; p=[(6,t,1.8),(w*.35,t-.6,2),(w*.72,t+(l-t)*.2,2.1),(w*.94,t+(l-t)*.6,2.1),(w-1,l,2)]
        L.bone([tube(*p)],r=2.4,tone=BONE if i>10 else BACK)
    for i in range(1,13):
        w=5.2+i*.22; vertebra(L,T(i),w,9.4,w+7-(i>10)*3,1.9,BACK if i<11 else BONE)
        disc(L,T(i)+5.5,w*.95,.9)
    # costal cartilage, then the front of the ribs over it
    for i in (10,9,8):
        jx,jy=JX[i-1],JY[i-1]; nx,ny={8:(33,256),9:(43,268),10:(51,279)}[i]
        L.bone([tube((jx,jy,1.9),((jx+nx)/2+.5,(jy+ny)/2+1.2,1.8),(nx,ny,1.6))],r=2.2,tone=CART)
    for i in range(7,0,-1):
        jx,jy,s=JX[i-1],JY[i-1],SY[i-1]; e=7.5 if i<3 else 6.2
        mid=((jx+e)/2+ (3 if i>4 else 0),(jy+s)/2+(4.5 if i>4 else 1.5))
        L.bone([tube((jx,jy,2.1),(mid[0]+(jx-mid[0])*.35,mid[1]+(jy-mid[1])*.45+(1.2 if i>4 else 0),2.0),(mid[0],mid[1],1.9),(e,s,1.8))],r=2.4,tone=CART)
    for i in range(10,0,-1):
        w,t=RW[i-1],T(i)-1; l=t+LY[i-1]; jx,jy=JX[i-1],JY[i-1]; h=jy-l
        a=(w-1,l-3,1.8); b=(w-.2,l+h*.16,2.2)
        L.bone([tube(a,b,(jx+(w-jx)*.78,l+h*.5,2.45),(jx+(w-jx)*.38,l+h*.8,2.5),(jx,jy,2.5))],r=2.8,
               lines=[(((w-2,l+h*.25),(jx+(w-jx)*.72,l+h*.58+.9),(jx+3,jy+.6)),.5,.2)])
    # sternum
    L.bone([blob((0,161.2),(4,160.2),(8.6,160.6),(9.6,164),(8.4,171),(6.6,178),(5.6,186),(0,187),(-5.6,186),(-6.6,178),(-8.4,171),(-9.6,164),(-8.6,160.6),(-4,160.2))],r=5,sides=(1,),pits=[(oval(0,172,2.6,6),.12)])
    L.bone([blob((0,187.6),(5.4,188),(5,196),(5.8,206),(6.6,217),(6,226),(3.4,232),(0,233),(-3.4,232),(-6,226),(-6.6,217),(-5.8,206),(-5,196),(-5.4,188))],r=5,sides=(1,),
        lines=[(((-4.6,y),(0,y+.5),(4.6,y)),.4,.16) for y in (200,210,219)],pits=[(oval(0,205,1.6,9),.1)])
    L.bone([blob((-2.4,233),(2.4,233),(2.2,239),(0,246),(-2.2,239))],r=2,sides=(1,),tone=CART)
    # clavicle
    L.bone([tube((9.5,161,3.6),(15,158.4,2.8),(27,155.6,2.3),(41,153,2.3),(52,148.6,2.6),(60,147.6,3.0))],r=3,ridges=[(((20,156.4),(34,153.6),(48,149.4)),.7,.15)])
    return L

def abdomen():
    L=Layer((120,270,200,358))
    for i in range(5):
        y=284.3+i*15.1; vertebra(L,y,10+i*.55,12.6,21+[0,2,4,3,1][i],1.9)
        L.bone([oval(5.6,y+7.6,2.6,2.2)],r=1.8,tone=BACK)
        disc(L,y+7.6,10+i*.55,1.6)
    return L

def pelvis():
    L=Layer((92,332,228,436))
    # sacrum and coccyx
    L.bone([tube((0,396,3.8),(0,402,2.6),(.0,410,1.2))],r=2.5,sides=(1,),lines=[(((-4,399.5),(4,399.5)),.4,.3),(((-3,404),(3,404)),.4,.3)])
    L.bone([blob((0,354.4),(9,353),(16,352),(22,357),(21.4,366),(17,375),(12,385),(6.6,394),(0,397),(-6.6,394),(-12,385),(-17,375),(-21.4,366),(-22,357),(-16,352),(-9,353))],r=9,sides=(1,),
        lines=[(((-w,y),(0,y+1),(w,y)),.45,.24) for y,w in ((364.5,8),(373.5,7),(381.5,6),(389,5))],
        pits=[(oval(s*x,y,1.7,1.2,s*-20),.75) for s in (1,-1) for x,y in ((11,364),(9.8,372.8),(8.2,380.8),(6.6,388))])
    # hip bone; the obturator foramen is a real hole
    hip=blob((20.4,357),(24,349),(31.5,343),(42,339.6),(53,341),(61,347.4),(65,356.5),(64.4,365),(59.6,370.4),(59,376),(60,380.5),(56.6,385.4),(57.4,391),(57.6,399),(54,407.5),(47,413),(43.4,421),(39,429.5),(33,430.6),(29,426),(21,420.6),(11,416.8),(4,416.6),(2,411),(2.4,402.6),(7,399.2),(15,398.6),(24,394.6),(30.8,389),(31,381),(28,373.6),(22,367))
    L.bone([hip],r=8,pits=[(blob((27,356),(38,347),(52,348),(58.6,357),(55,366),(46,373),(36,374),(29,367)),.11),(oval(45.6,398,8.6,9.6,15),.3)],
        ridges=[(((23,351.5),(33,344.6),(43,342.4),(54,345),(61.6,354)),1.6,.2),(((31,382),(29,390),(20,397),(8,401)),1.1,.16)])
    # cut the foramen out
    m=L.im.getchannel("A"); b=L.box
    for sd in (1,-1):
        big=Image.new("L",(L.im.width*2,L.im.height*2),0)
        ImageDraw.Draw(big).polygon([((MID+sd*x-b[0])*OUT*2,(y-b[1])*OUT*2) for x,y in blob((17,404.6),(25,401.4),(33,404.4),(36.6,412),(34,420.6),(28,419.6),(19.6,412.6))],fill=255)
        big=big.resize(L.im.size,Image.BOX); ring=big.filter(ImageFilter.MaxFilter(9)).filter(ImageFilter.GaussianBlur(2)).point(lambda v:v*6//10)
        L.im=Image.composite(Image.new("RGB",L.im.size,(92,44,34)),L.im.convert("RGB"),ring); m=ImageChops.subtract(m,big)
    L.im.putalpha(m)
    L.bone([blob((-2.2,402),(2.2,402),(2.6,409),(1.8,416),(-1.8,416),(-2.6,409))],r=2,tone=CART,sides=(1,))
    return L

def leg():
    L=Layer((84,384,236,640))
    # femur
    L.bone([oval(46.4,398,7.6,7.8),blob((50,392.6),(57,394.5),(62,391.4),(67.6,394.6),(69.4,402),(68,411),(66.4,422),(64,440),(59,462),(54,482),(52.6,492),(54.4,501),(53.4,511),(47,514.8),(41.6,512),(38.6,509.6),(35,512),(29.6,515),(24.8,511),(25,502),(30,494),(37.6,484),(45,462),(51.4,440),(55,425),(51.6,419.6),(52.2,414),(56,410),(50,406.4))],r=6.5,
        lines=[(((53,394.6),(52.4,400),(50.4,405.6)),.7,.3),(((67,397),(61,407),(56,415)),.8,.2)],ridges=[(((62,420),(56,446),(48.6,474)),2.2,.12)],pits=[(blob((33,500),(45,500),(43,509),(35,509)),.2),(oval(39.4,512.6,2,2.6),.5)])
    # fibula, tibia
    L.bone([blob((47.6,524),(50.4,519.4),(54,521.6),(54.2,527),(51.2,533),(49.8,546),(48.2,566),(46,586),(46.6,596),(45.8,605),(42.6,609.6),(40.4,604),(41.4,595),(43.2,584),(45.2,566),(47,546),(48.6,534))],r=2.8)
    L.bone([blob((25.4,518.6),(32,517.4),(38,519),(45,517.4),(52,519),(52,525),(47.4,532),(43.8,541),(42.8,556),(41,575),(39.4,588),(41,597),(39.6,600.4),(33,601),(28.6,602),(27.4,608),(24,607.4),(23.8,600),(26.8,588),(28.6,573),(30,556),(30.6,541),(28.8,531),(25,525))],r=6,
        ridges=[(((38,532),(37.4,548),(36,566),(33,586)),1.3,.22)],pits=[(oval(38.4,527.8,2.6,3.6),.16)],lines=[(((26,521.8),(38,522.6),(51,522)),.5,.16)])
    for x in (31.4,45.4): L.bone([oval(x,515.6,6,1.5)],r=1.5,tone=CART)
    # patella
    L.bone([blob((38.6,490.6),(44,492.4),(46.4,498),(43.6,504.4),(38.6,508),(33.6,504.4),(31,498),(33.4,492.4))],r=5,lines=[(((37,494),(36.6,502)),.35,.14),(((40.4,494),(40.8,502)),.35,.14)])
    # tarsals
    for x,y,rx,ry,a in [(41.4,612,4.6,3.6,30),(33.6,606.4,6,4.6,0),(33,612.6,5.4,2.8,8),(44.6,615.8,3.8,2.6,30),(29.4,617,2.8,2.1,5),(34,617.4,2.4,2.0,8),(38.6,617.6,2.6,2.1,12)]:
        L.bone([oval(x,y,rx,ry,a)],r=2.8)
    def ray(p,ws):
        for (x0,y0),(x1,y1),w in zip(p,p[1:],ws):
            l=math.hypot(x1-x0,y1-y0); q=lambda t,k:(x0+(x1-x0)*t,y0+(y1-y0)*t,w*k); t0=(w*.95+.2)/l; t1=1-t0
            if t1<=t0+.05: L.bone([oval((x0+x1)/2,(y0+y1)/2,w,l*.46)],r=1.5); continue
            L.bone([tube(q(t0,1),q(.5,.66),q(t1,1.05))],r=1.8)
    ray([(28.4,618.4),(27,628),(26.2,633),(25.8,637.4)],[2.3,2.0,1.8])
    ray([(33.8,619),(34.2,629),(34.4,633),(34.6,635.4),(34.6,637.6)],[1.6,1.3,1.1,1])
    ray([(38.4,619.2),(40.2,628.6),(41.2,632.4),(41.8,634.6),(42.2,636.8)],[1.55,1.25,1.05,.95])
    ray([(42.6,618.8),(46,627.4),(47.8,631),(48.8,633.2),(49.6,635.2)],[1.5,1.2,1.0,.95])
    ray([(46.4,617.6),(51.6,625.4),(53.8,628.8),(55,630.8),(56,632.8)],[1.6,1.2,1.0,.95])
    return L

def head():
    L=Layer((112,8,208,150))
    # cervical vertebrae C1-C7
    for i in range(7):
        y=113+i*4.75; w=6.6+i*.35
        L.bone([tube((w*.7,y,1.7),(w+3.2,y+.5,1.5),(w+5+(i==6)*2,y+.2,1.2))],r=1.8)
        L.bone([blob((-w,y-2.2),(0,y-1.4),(w,y-2.2),(w*.92,y+.2),(w,y+1.9),(0,y+2.2),(-w,y+1.9),(-w*.92,y+.2))],r=2.2,sides=(1,))
    # mandible
    L.bone([blob((29,76),(32.2,77),(32,86),(30.8,97),(27,103),(21,102),(21,94),(23,86),(24.4,78),(26.4,80))],r=3.4)
    L.bone([blob((0,103.6),(10,102.8),(18,100),(24,95),(30.4,92),(30.4,99),(26,106),(18,111.6),(10,115.2),(4,115.8),(0,115.2),(-4,115.8),(-10,115.2),(-18,111.6),(-26,106),(-30.4,99),(-30.4,92),(-24,95),(-18,100),(-10,102.8))],r=6,sides=(1,),
        lines=[(((0,107),(0,114.6)),.5,.14)],pits=[(oval(s*11.6,109.4,.8,.7),.8) for s in (1,-1)],ridges=[(((-5,113),(0,111),(5,113)),1.6,.14)])
    # mastoid
    L.bone([blob((27,74),(32.6,74),(32.4,82),(29.6,87.4),(27,82))],r=3,tone=BACK)
    # cranium
    cr=[(0,12.6),(12,13.6),(23,19),(31.4,29.6),(35.4,43),(35.2,55),(32.8,64),(31,71),(27,77),(18,80),(0,81)]
    L.bone([blob(*(cr+[(-x,y) for x,y in cr[-2:0:-1]]))],r=17,sides=(1,),depth=1.15,
        lines=[(((s*27.4,38),(s*28.4,48),(s*26.6,57)),.7,.2) for s in (1,-1)]+[(((s*31.8,46),(s*29.6,52),(s*31.6,60)),.35,.3) for s in (1,-1)],
        pits=[(blob((s*28.6,48),(s*33.6,50),(s*32.6,62),(s*29,68),(s*26.6,60)),.17) for s in (1,-1)]+[(oval(s*10.4,52.6,.7,.5),.6) for s in (1,-1)],
        ridges=[(((s*4,54.6),(s*12,51.4),(s*21,53),(s*26,59)),2.4,.16) for s in (1,-1)])
    # cheek bones and upper jaw
    L.bone([tube((33.6,76.2,1.3),(31,75.6,1.6),(27,76,2.2))],r=2)
    L.bone([blob((26.4,60),(28.2,66),(29,73),(27.4,80),(22,85),(16.4,87),(13,82),(14,75),(22,71.6))],r=5,pits=[(oval(23,79.6,.5,.5),.7)])
    mx=[(0,68),(5.6,66),(9,72),(16,75.6),(20.4,81),(18,87),(15.6,92),(14.4,96.4),(0,98)]
    L.bone([blob(*(mx+[(-x,y) for x,y in mx[-1:0:-1] if x]))],r=7,sides=(1,),pits=[(oval(s*13.4,78.6,1,.75),.75) for s in (1,-1)]+[(blob((s*9.6,82),(s*14,84),(s*12.4,90),(s*9.4,89)),.14) for s in (1,-1)],
        lines=[(((s*x,90.6),(s*x*1.02,96)),.35,.13) for s in (1,-1) for x in (2.6,5.4,8,10.4)])
    # nasal bones
    L.bone([blob((0,59.6),(2.6,60),(3.4,67),(5,73),(0,74.6),(-5,73),(-3.4,67),(-2.6,60))],r=3,sides=(1,),lines=[(((0,61),(0,73)),.35,.25)])
    # orbits and nose: deep hollows
    def hollow(p,fill=(58,12,14),soft=2.4):
        b=L.box; f=[((x-b[0])*OUT*2,(y-b[1])*OUT*2) for x,y in p]
        k=Image.new("L",(L.im.width*2,L.im.height*2),0); ImageDraw.Draw(k).polygon(f,fill=255); k=k.resize(L.im.size,Image.BOX)
        rim=ImageChops.subtract(k.filter(ImageFilter.MaxFilter(7)),k).filter(ImageFilter.GaussianBlur(1.6))
        a=L.im.getchannel("A"); rgb=L.im.convert("RGB")
        rgb=Image.composite(Image.new("RGB",rgb.size,(255,246,228)),rgb,rim.point(lambda v:v*45//100))
        g=k.filter(ImageFilter.GaussianBlur(soft*OUT)); g=ImageChops.multiply(g,k)
        rgb=Image.composite(Image.new("RGB",rgb.size,(126,70,52)),rgb,k)
        rgb=Image.composite(Image.new("RGB",rgb.size,fill),rgb,g.point(lambda v:max(0,min(255,(v-105)*2))))
        rgb.putalpha(a); L.im=rgb
    for s in (1,-1):
        hollow([(MID+s*x,y) for x,y in blob((6.4,62),(9,57.4),(16,55.6),(22.6,57.6),(25,63),(23.6,69),(18,72.4),(11,71.4),(7.4,67.6))],soft=1.6)
    hollow([(MID+x,y) for x,y in blob((0,72.6),(2.8,74.6),(5.4,81),(5.6,85),(3,86.8),(0,85.4),(-3,86.8),(-5.6,85),(-5.4,81),(-2.8,74.6))],soft=.9)
    L.bone([tube((0,76,.5),(.3,81,.5),(0,86,.7))],r=.8,sides=(1,),tone=BACK)
    # teeth
    xs=[1.75,4.7,7.5,10,12.1,13.7]; ws=[1.65,1.3,1.35,1.15,1.0,.8]
    for x,w in zip(xs,ws):
        L.bone([blob((x-w*.8,95.4),(x+w*.8,95.4),(x+w,98.6),(x+w*.8,100.4),(x-w*.8,100.4),(x-w,98.6))],r=1.4,tone=TOOTH)
    for x,w in zip([1.2,3.6,6,8.4,10.6,12.5],[1.1,1.15,1.2,1.15,1.05,.9]):
        L.bone([blob((x-w*.9,100.9),(x+w*.9,100.9),(x+w,103),(x+w*.7,105.6),(x-w*.7,105.6),(x-w,103))],r=1.3,tone=TOOTH)
    return L

if __name__=="__main__":
    parts=dict(r=arm,c=chest,a=abdomen,p=pelvis,l=leg,h=head); order="rcaplh"; only=sys.argv[1:] or list(order)
    for k in only:
        L=parts[k](); L.im.save(f"region_{k}.png",optimize=True); print(k,L.box,L.im.size)
