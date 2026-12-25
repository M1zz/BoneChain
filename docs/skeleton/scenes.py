import json,re,sys
ROOT=__import__('os').path.dirname(__import__('os').path.abspath(__file__))+'/../../BoneChain/Resources/'
P=lambda *a:[list(p) for p in a]
IV=(82,262); BP=(82,230); LR=(122,215); LL=(200,210); HT=(172,215); MO=(160,101); FIN=(275,403); FH=(160,34)
call=(None,"phone.fill")
Z={
'c1':("intercostal","lungs heart",(178,218),[P((205,196)),P((118,240)),P(MO)],[((160,186),"bed.double.fill"),(FIN,"waveform.path.ecg"),((198,626),"scalemass.fill")]),
'c2':("pectoralis","heart",(178,218),[P((160,208)),P((236,215),(174,108)),P(FH)],[((160,330),"bed.double.fill"),((176,215),"waveform.path.ecg"),((160,95),"lungs.fill")]),
'c3':("intercostal","pleura",(122,225),[P((116,232)),P((166,166)),P(BP),P((146,132))],[call,((118,200),"syringe.fill"),((92,330),"arrow.down.to.line")]),
'c4':("neck_accessory","lungs bronchi",(160,186),[P(LR),P(MO),P((200,245))],[(LR,"lungs.fill"),(MO,"wind")]),
'c5':("diaphragm","lungs",(122,250),[P((160,176)),P((113,250),(207,250)),P(FIN)],[(MO,"wind"),(LR,"lungs.fill"),((118,560),"figure.walk"),((219,277),"bandage.fill")]),
'c6':("subclavius","subclavian_vein heart",(172,205),[P((205,196)),P((160,222)),P(BP)],[((112,160),"lock.fill"),((160,60),"arrow.down.left"),(LL,"lungs.fill"),call]),
'h1':("temporalis","brain meningeal_artery",(190,54),[P(FH),P((175.6,64.4))],[((175.6,64.4),"eye.fill")]),
'h2':("diaphragm","lungs phrenic",(160,128),[P((203,210)),P((117,210)),P((254,300),(66,300),(112,455),(208,455))],[((160,134),"lock.fill"),((160,98),"arrow.up"),(LR,"lungs.fill")]),
'h3':("strap","thyroid",(160,146),[P((160,99),(268,390),(52,390)),P((197,74)),P((160,146))],[((160,142),"cross.case.fill"),((142,122),"drop.fill")]),
'h4':("nuchal","meninges",(160,110),[P((128,26)),P((186,40)),P((160,134)),P((124,412))],[(MO,"facemask.fill"),(IV,"syringe.fill"),((175.6,64.4),"moon.fill")]),
'h5':("iris","brain",(160,46),[P(BP),P((176,222)),P((118,212)),P((175.6,64.4))],[((160,30),"bed.double.fill"),((160,130),"arrow.up.and.down"),((160,320),"nosign")]),
'a1':("abdominal_wall","appendix",(123,362),[P((118,349)),P((140,330)),P((144,372))],[(MO,"fork.knife"),((118,349),"nosign"),call]),
'a2':("rectus","liver gallbladder",(118,280),[P((113,282)),P((140,262)),P((94,155))],[(MO,"fork.knife"),((114,278),"pills.fill"),((172,290),"leaf.fill")]),
'a3':("diaphragm","liver portal",(135,265),[P((160,325)),P((175.6,64.4)),P((160,215)),P((52,388),(268,388))],[((160,320),"ruler.fill"),(MO,"fork.knife"),((150,372),"pills.fill")]),
'a4':("quadratus","kidneys",(191,295),[P((194,294)),P(FH),P((160,408))],[((160,400),"testtube.2"),(MO,"drop.fill")]),
'a5':("psoas","pancreas",(168,290),[P((160,268)),P((160,325)),P(IV)],[(MO,"fork.knife"),(IV,"drop.fill"),((166,290),"pills.fill"),((122,500),"figure.flexibility")]),
'a6':("diaphragm","spleen",(214,265),[P((208,272)),P((226,155)),P((168,215))],[((172,215),"waveform.path.ecg"),(IV,"syringe.fill"),((214,266),"hand.raised.slash.fill")]),
'p1':("gluteus_medius","sciatic",(118,410),[P((114,450)),P((118,555)),P((122,622))],[((100,364),"syringe.fill"),((116,440),"arrow.uturn.backward")]),
'p2':("detrusor","bladder",(160,390),[P((160,366)),P((160,424)),P((160,395))],[((160,372),"dot.radiowaves.left.and.right"),(None,"toilet.fill"),((160,412),"drop.fill")]),
'p3':("myometrium","uterus",(160,364),[P((160,350)),P((160,420)),P((172,215))],[((160,350),"hand.raised.fill"),((160,404),"drop.fill"),(IV,"syringe.fill")]),
'p4':("gluteus_maximus","capillaries",(160,376),[P((160,374))],[(None,"clock.arrow.2.circlepath"),((208,384),"bed.double.fill"),((160,370),"hand.raised.slash.fill")]),
'p5':("iliacus psoas","pelvic_vessels",(190,372),[P((160,385)),P((172,215)),P(BP),P((268,390))],[((160,352),"lock.fill"),((112,445),"nosign"),((160,415),"phone.fill")]),
'r1':("triceps","radial_nerve",(236,215),[P((262,350)),P((281,372))],[((270,388),"hand.raised.fill"),((260,344),"bandage.fill")]),
'r2':("deltoid","axillary_nerve",(230,171),[P((222,157)),P((240,186))],[((231,172),"syringe.fill"),(None,"drop.fill")]),
'r3':("forearm_flexors","forearm_vessels median_nerve",(250,306),[P((249,303)),P((269,404)),P((276,368))],[call,((250,305),"scissors"),((172,215),"arrow.left.and.right"),((268,372),"snowflake")]),
'r4':("carpi_radialis","radial_artery",(266,344),[P((266,342)),P((268,390))],[((268,388),"hand.raised.fill"),((266,346),"timer")]),
'r5':("thenar","carpal_tunnel",(264,358),[P((281,386),(268,406)),P((262,362)),P((252,340))],[((262,350),"moon.fill"),((274,392),"repeat")]),
'l1':("quadriceps","marrow lungs",(108,450),[P((208,228)),P(FH),P((152,180),(94,185))],[((108,455),"lock.fill"),(LR,"lungs.fill"),call]),
'l2':("gluteus_medius","prosthesis",(113,398),[P((113,398)),P((116,470)),P((122,620))],[((160,470),"triangle.fill"),((113,398),"nosign")]),
'l3':("calf","deep_veins lungs",(124,562),[P((124,556)),P((160,205))],[((124,556),"hand.raised.slash.fill"),((160,300),"pills.fill"),(None,"eye.fill")]),
'l4':("tibialis","fibular_nerve",(106,523),[P((126,608)),P((110,628))],[((108,523),"nosign"),((120,620),"arrow.up")]),
'l5':("quadriceps","femoral_nerve",(160,314),[P((121,502)),P((160,205))],[((121,500),"checklist"),(IV,"syringe.fill"),(None,"stop.fill")]),
'l6':("foot_intrinsic","foot_nerves",(124,612),[P((126,603)),P((124,628)),P((106,628))],[((124,612),"eye.fill"),(None,"shoe.fill"),((108,632),"drop.fill")]),
}
split=lambda s:[p.strip() for p in re.split(r'(?:, |\. |; )(?![^()]*\))',s)]
arts={}
for l in open(sys.argv[1]): arts.update(json.loads(l))  # output of organs.py
items={i['id']:i for i in json.load(open(ROOT+'content.json')) if 'pin' in i}
assert set(items)==set(Z)
# Where the name of the muscle and of the organ points: on the drawing itself, as near as possible to a target.
# The target is the pin for the muscle and the source for the organ, unless the name means another spot.
from PIL import Image, ImageFilter
ORGAN_AT={'c1':('heart',(197,239)),'c4':('bronchi',(178,192)),'c6':('subclavian_vein',(125,166)),'h1':('meningeal_artery',(190,54)),
 'h2':('phrenic',(174,190)),'h3':('thyroid',(151,150)),'a2':('gallbladder',(118,280)),'l1':('marrow',(108,450)),'l3':('deep_veins',(124,562)),'r3':('median_nerve',(250,306))}
def on_art(name,target,inset):
    x,y,w,h=arts[name]; a=Image.open(ROOT+f'art_{name}.png').convert('RGBA').split()[3]
    a=a.resize((int(w*3),int(h*3))).point(lambda v:255 if v>150 else 0)
    for step in range(inset,-1,-1):  # stay off the edge where the shape is thick enough
        b=a.filter(ImageFilter.MinFilter(2*step+1)) if step else a
        px=b.load(); pts=[(i,j) for i in range(b.width) for j in range(b.height) if px[i,j]]
        if pts: break
    i,j=min(pts,key=lambda p:(x+p[0]/3-target[0])**2+(y+p[1]/3-target[1])**2)
    return [round(x+i/3,1),round(y+j/3,1)]
out=[]
W,H=330,250
for k,(m,o,at,sy,ca) in Z.items():
    i=items[k]; a,b=split(i['slots'][3]),split(i['slots'][4])
    if len(a)!=len(sy): print(k,'SYMPTOM',len(sy),a)
    if len(b)!=len(ca): print(k,'CARE',len(ca),b)
    for n in (m+' '+o).split(): assert n in arts,n
    for name,pts in (('sym',[(p,j) for j,g in enumerate(sy) for p in g]+[(at,-1)]),('care',[(p,j) for j,(p,_) in enumerate(ca) if p])):
        xs=[p[0] for p,_ in pts]; ys=[p[1] for p,_ in pts]; w=max(max(xs)-min(xs)+44,110); h=max(max(ys)-min(ys)+44,90); s=min(W/w,H/h)
        q=[t for t in pts if t[1]>=0]
        for x in range(len(q)):
            for y in range(x):
                d=((q[x][0][0]-q[y][0][0])**2+(q[x][0][1]-q[y][0][1])**2)**.5*s
                if d<29: print(k,name,'close',q[y][1]+1,q[x][1]+1,round(d))
    out.append(dict(id=k,muscle=m.split(),organ=o.split(),muscleAt=on_art(m.split()[0],i['pin'],1 if k=='a2' else 7),organAt=on_art(*ORGAN_AT.get(k,(o.split()[0],at)),2),source=list(at),symptom=sy,care=[dict(at=list(p) if p else None,symbol=s) for p,s in ca]))
if '--write' in sys.argv:
    dump=lambda o:json.dumps(o,ensure_ascii=False)
    open(ROOT+'scenes.json','w').write('[\n'+',\n'.join(' '+dump({a:b for a,b in x.items()}) for x in out)+'\n]\n')
    open(ROOT+'arts.json','w').write('{\n'+',\n'.join(f' "{a}": {arts[a]}' for a in sorted(arts))+'\n}\n')
