"""Draws each place of the maps by itself, large enough to zoom into, with the names of its parts.

Writes Resources/detail_<spot>.heic and Resources/details.json.
Usage: python3 details.py [spot ...]   (without names: every place)
"""
import json, os, subprocess, sys, tempfile
import skeleton as K, organs as O
from multiprocessing import Pool
from skeleton import Layer, chest, arm, head, abdomen, pelvis, leg, MID
from PIL import Image
ROOT=os.path.dirname(os.path.abspath(__file__))+'/../../BoneChain/Resources/'
SIZE=1900   # pixels along the longer side

class Tape(Layer):
    "Notes what is drawn instead of drawing it, so single bones can be drawn again."
    def __init__(s,box=(18,4,302,640)):
        out,K.OUT=K.OUT,1; super().__init__(box); K.OUT=out; s.calls=[]
    def bone(s,polys,*a,**k): s.calls.append((polys,a,k))
def tape(f):
    t=Tape(); out,ss=K.OUT,K.SS; K.OUT,K.SS=1,2
    kept=K.Layer; K.Layer=lambda box:t
    try: f()
    except TypeError: f(t)
    K.Layer=kept; K.OUT,K.SS=out,ss
    return t.calls
C=tape(chest); A=tape(arm); H=tape(head); B=tape(abdomen); P=tape(pelvis); G=tape(leg)
WHOLE={'head':head,'pelvis':pelvis}
manubrium,body,xiphoid,clavicle=C[-4:]
rib={i:C[-14+(10-i)] for i in range(1,11)}|{12:C[0],11:C[1]}
cart={i:C[-21+(7-i)] for i in range(1,8)}|{10:C[-24],9:C[-23],8:C[-22]}
sternum=[manubrium,body,xiphoid]; acromion,humerus=A[1],A[2]
neck=[c for c in H if 106<min(y for p in c[0] for _,y in p) and max(y for p in c[0] for _,y in p)<152 and max(x for p in c[0] for x,_ in p)<20]
def side(calls,s): return [(p,a,{**k,'sides':s}) for p,a,k in calls]
def art(name): return tape(O.D[name])
def only(calls,s): return [(p,a,{**k,'sides':tuple(x for x in k.get('sides',(1,-1)) if x in s)}) for p,a,k in calls]
R,L=(-1,),(1,)      # the patient's right is on the left of the picture
ribs=lambda n,s=(1,-1):side([cart[i] for i in n]+[rib[i] for i in sorted(n,reverse=True)],s)
# id: (drawn dark behind, drawn bright, parts: name, original, point, what to remember)
SPOTS={
'sternum':(ribs(range(1,8)),sternum,[
 ('목아래패임','Jugular notch',(160,162.4),'빗장뼈 사이로 손끝에 만져지는 오목한 곳'),
 ('복장뼈자루','Manubrium',(160,173),'위쪽 넓은 부분. 빗장뼈와 만난다'),
 ('복장뼈각','Sternal angle (루이각, angle of Louis)',(160,187.4),'둘째 갈비뼈 높이. 갈비뼈를 셀 때 여기서 시작한다'),
 ('복장뼈몸통','Body',(160,212),'가슴압박은 복장뼈의 아래쪽 절반을 누른다'),
 ('칼돌기','Xiphoid process',(160,239),'맨 아래 뾰족한 끝. 가슴압박 때 누르지 않는다')]),
'clavicle':(side([acromion],R)+[manubrium]+ribs([1],R),side([clavicle],R),[
 ('복장끝','Sternal end',(149,160.8),'복장뼈자루와 만나는 안쪽 끝'),
 ('빗장뼈몸통','Shaft',(127,155),'가운데 부분이 가장 잘 부러진다'),
 ('봉우리끝','Acromial end',(103,148.2),'어깨뼈 봉우리와 만나는 바깥쪽 끝')]),
'ribs_left':(sternum+ribs([3,4,7],L),ribs([5,6],L),[
 ('5번째 갈비뼈','5th rib',(214.6,226.3),'둘째 갈비뼈부터 아래로 센다'),
 ('5번째 갈비사이','5th intercostal space',(199,241),'빗장뼈 중간선과 만나는 곳에서 심장끝이 뛴다'),
 ('6번째 갈비뼈','6th rib',(217.7,240.2),'다섯째 갈비사이의 아래쪽 경계'),
 ('갈비연골','Costal cartilage',(182,228),'갈비뼈를 복장뼈에 잇는 연골')]),
'ribs_right':(sternum+ribs([3,8],R),ribs([4,5,6,7],R),[
 ('갈비뼈몸통','Body of rib',(105.4,226.3),'숨 쉴 때마다 오르내린다'),
 ('갈비뼈 아래모서리','Lower border of rib',(106,242.8),'신경과 혈관이 지나므로 바늘은 아래 갈비뼈의 위쪽으로 넣는다'),
 ('갈비연골','Costal cartilage',(138,228),'갈비뼈를 복장뼈에 잇는 연골')]),
'ribs_lower':([xiphoid,body]+ribs([7]),ribs([8,9,10])+side([rib[12],rib[11]],(1,-1)),[
 ('거짓갈비뼈','False ribs (8th-10th)',(219,267),'복장뼈에 바로 닿지 않고 위쪽 연골에 붙는다'),
 ('갈비모서리','Costal margin',(120,262),'오른쪽 갈비모서리 아래에서 간을 만진다'),
 ('뜬갈비뼈','Floating ribs (11th-12th)',(198,270.5),'앞쪽 끝이 어디에도 붙지 않는다')]),
'pectoralis':(side([humerus,acromion,clavicle],L)+sternum+ribs(range(1,8),L),only(art('pectoralis'),L),[
 ('빗장갈래','Clavicular head',(203,167),'빗장뼈 안쪽 절반에서 시작한다'),
 ('복장갈비갈래','Sternocostal head',(188,200),'복장뼈와 갈비연골에서 시작한다'),
 ('닿는곳','Insertion on the humerus',(228,180),'위팔뼈 위쪽에 붙어 팔을 안으로 모은다')]),
'intercostal':(sternum+side([cart[i] for i in range(1,11)],(1,-1))+ribs(range(1,11)),art('intercostal'),[
 ('바깥갈비사이근','External intercostal',(108,212),'들숨 때 갈비뼈를 끌어 올린다'),
 ('5번째 갈비사이','5th intercostal space',(199.3,241),'왼쪽에서 심장끝이 뛰는 자리')]),
'diaphragm':([xiphoid,body]+ribs(range(7,11)),art('diaphragm'),[
 ('중심널힘줄','Central tendon',(160,251),'근육이 모이는 가운데 힘줄. 위에 심장이 얹혀 있다'),
 ('오른쪽 지붕','Right dome',(127,240.5),'바로 아래에 간이 있다'),
 ('근육 부분','Muscular part',(207,263),'가로막신경(C3-5)이 움직인다. 줄어들면 내려가 숨이 들어온다')]),
'subclavius':([manubrium]+ribs([1,2],R)+side([acromion,clavicle],R),art('subclavius'),[
 ('빗장밑근','Subclavius',(126.3,159.7),'빗장뼈를 아래로 당겨 고정한다'),
 ('빗장뼈','Clavicle',(120,153.6),'근육이 이 뼈의 아랫면에 붙는다'),
 ('첫째 갈비뼈','1st rib',(142,165),'근육이 시작하는 곳')]),
'neck':(neck+[manubrium,clavicle]+ribs([1,2]),only(art('neck_accessory')[:1],(1,-1))+only(art('neck_accessory')[1:],R),[
 ('목빗근','Sternocleidomastoid',(138.6,122),'머리를 돌리면 도드라진다. 숨이 차면 들숨을 돕는다'),
 ('목갈비근','Scalenes',(178.5,145),'첫째와 둘째 갈비뼈를 끌어 올린다')]),
'heart':([],art('heart'),[
 ('위대정맥','Superior vena cava',(148.6,180),'머리와 팔의 피가 오른심방으로 들어온다'),
 ('대동맥','Aorta',(163,176),'왼심실에서 온몸으로 나간다'),
 ('허파동맥','Pulmonary trunk',(169,195),'오른심실에서 폐로 나간다'),
 ('오른심장동맥','Right coronary artery',(148,211),'막히면 아래벽 심근경색이 흔하다'),
 ('앞심실사이가지','Left anterior descending (LAD)',(184,222),'막히면 앞벽 심근경색이 온다'),
 ('심장끝','Apex',(197,239),'왼쪽 5번째 갈비사이에서 뛴다')]),
'lungs':([],art('lungs'),[
 ('오른위엽','Right upper lobe',(130,184),'오른쪽 폐는 엽이 세 개다'),
 ('오른중간엽','Right middle lobe',(133,224),'오른쪽에만 있다. 앞가슴에서 듣는다'),
 ('오른아래엽','Right lower lobe',(110,244),'대부분 뒤쪽에 있어 등에서 듣는다'),
 ('왼위엽','Left upper lobe',(192,190),'왼쪽 폐는 엽이 두 개다'),
 ('왼아래엽','Left lower lobe',(211,246),'대부분 뒤쪽에 있어 등에서 듣는다')]),
'pleura':(ribs(range(1,11),R),art('pleura'),[
 ('기관','Trachea',(160,160),'긴장기흉이면 반대쪽으로 밀린다'),
 ('쭈그러든 폐','Collapsed lung',(140,200),'공기에 눌려 펴지지 못한다. 숨소리가 줄거나 없다'),
 ('가슴막안','Pleural cavity',(114,232),'공기가 차면 두드릴 때 과다공명음이 난다')]),
'bronchi':([],art('bronchi'),[
 ('기관','Trachea',(160,156),'연골이 숨길을 열어 둔다'),
 ('기관갈림','Carina',(160,178),'좌우로 갈라지는 곳. 흡인관이 닿으면 기침이 난다'),
 ('오른주기관지','Right main bronchus',(150,188),'더 굵고 곧아 이물이 잘 들어간다'),
 ('왼주기관지','Left main bronchus',(170,188),'더 가늘고 옆으로 눕는다'),
 ('폐포','Alveoli',(204,240),'산소와 이산화탄소가 바뀌는 곳')]),
'vein':([manubrium]+ribs([1,2],R)+side([acromion,clavicle],R),art('subclavian_vein'),[
 ('빗장밑정맥','Subclavian vein',(118,163.4),'빗장뼈와 첫째 갈비뼈 사이를 지난다'),
 ('위대정맥','Superior vena cava',(148,191),'중심정맥관의 끝은 위대정맥 아래쪽에 둔다'),
 ('빗장뼈','Clavicle',(112,150.6),'바늘은 이 뼈 아래로 들어간다')]),
# --- head and neck ('head' and 'pelvis' are whole drawings, for bones with openings)
'skull':([],['head'],[
 ('이마뼈','Frontal bone',(160,32),'눈 위쪽 이마를 이룬다'),
 ('눈확','Orbit',(144.4,64),'안의 동공을 보고 뇌압을 살핀다'),
 ('관자뼈','Temporal bone',(191,55),'옆머리의 얇은 뼈'),
 ('아래턱뼈','Mandible',(160,109),'의식이 없으면 턱과 혀가 처져 숨길을 막는다')]),
'temporal':([],['head'],[
 ('관자놀이점','Pterion',(189,50),'머리뼈에서 가장 얇은 곳. 바로 안쪽에 동맥이 지난다'),
 ('광대활','Zygomatic arch',(191.5,76),'관자뼈와 광대뼈를 잇는다'),
 ('꼭지돌기','Mastoid process',(190.6,84),'귀 뒤에 만져진다. 멍이 들면 머리뼈바닥 골절을 의심한다')]),
'cspine':([],neck,[
 ('1번 목뼈','Atlas (C1)',(160,113),'머리를 받친다'),
 ('4번 목뼈','C4',(160,127.3),'C3~5에서 가로막신경이 나온다. 다치면 숨쉬기 어렵다'),
 ('7번 목뼈','C7',(160,141.5),'목을 숙이면 뒤에서 가장 튀어나온다')]),
'hyoid':(neck,art('hyoid'),[
 ('목뿔뼈몸통','Body',(160,121.6),'삼킬 때 위로 올라간다'),
 ('큰뿔','Greater horn',(151.6,117.6),'목이 졸리면 부러지기 쉽다')]),
'temporalis':(['head'],only(art('temporalis'),L),[
 ('부채꼴 부분','Fan-shaped origin',(191,42),'이를 악물면 단단해진다. 아래에 얇은 뼈가 있다'),
 ('닿는곳','Insertion on the mandible',(190,74),'아래턱뼈에 붙어 입을 다물게 한다')]),
'iris':(['head'],only(art('iris'),L),[
 ('동공','Pupil',(175.6,64.4),'빛을 비추면 작아진다'),
 ('동공조임근','Sphincter pupillae',(175.6,61.4),'눈돌림신경이 눌리면 풀려 동공이 커진다'),
 ('흰자위','Sclera',(182.6,64.4),'황달이면 노래진다')]),
'strap':(neck+[manubrium,clavicle],art('strap'),[
 ('목뿔뼈','Hyoid bone',(160,121.4),'띠근육이 매달린 뼈'),
 ('띠근육','Strap muscles',(165,140),'삼킨 뒤 목뿔뼈를 끌어 내린다. 바로 뒤가 갑상샘이다')]),
'nuchal':(neck,art('nuchal'),[
 ('뒤통수뼈 붙는곳','Occipital attachment',(178,97),'머리를 뒤로 젖힌다'),
 ('목덜미근육','Nuchal muscles',(143,120),'뇌막이 자극되면 굳어 목이 숙여지지 않는다')]),
'brain':([],art('brain'),[
 ('이마엽','Frontal lobe',(149,32),'판단과 성격, 움직임을 맡는다'),
 ('관자엽','Temporal lobe',(134,55),'듣기와 기억을 맡는다'),
 ('눈돌림신경','Oculomotor nerve (CN III)',(168.6,69.8),'눌리면 같은 쪽 동공이 커진다'),
 ('뇌줄기','Brainstem',(160,86),'호흡과 맥박의 중심. 눌리면 쿠싱 3징후가 나온다')]),
'meningeal_artery':(['head'],art('meningeal_artery'),[
 ('중간뇌막동맥','Middle meningeal artery',(188,68),'머리뼈와 뇌막 사이를 지난다'),
 ('앞가지','Frontal branch',(183,32),'관자놀이 안쪽을 지나 골절 때 찢어진다'),
 ('고인 피','Epidural hematoma',(192,52),'뇌막 밖에 빠르게 고여 뇌를 누른다')]),
'thyroid':(neck+[manubrium],art('thyroid'),[
 ('기관','Trachea',(160,136),'수술 뒤 목이 부으면 눌려 숨이 막힌다'),
 ('갑상샘','Thyroid gland',(152,143),'기관 앞에 나비 모양으로 붙는다'),
 ('부갑상샘','Parathyroid gland',(168,150),'함께 떼어지면 칼슘이 떨어져 손발이 저리다'),
 ('되돌이후두신경','Recurrent laryngeal nerve',(156.1,160),'다치면 목소리가 쉰다')]),
'meninges':([],art('meninges'),[
 ('뇌막','Meninges',(160,15.9),'뇌와 척수를 감싸는 세 겹의 막'),
 ('뇌척수액','Cerebrospinal fluid (CSF)',(164.1,92),'세균에 감염되면 뿌옇게 흐려진다'),
 ('척수','Spinal cord',(160,122),'뇌에서 이어져 허리뼈 1~2번까지 내려간다')]),
'phrenic':(neck+[manubrium]+ribs([1,2,3,4,5]),art('phrenic'),[
 ('신경뿌리 C3~5','Roots C3-C5',(169.4,129.4),'C3, 4, 5가 숨을 살린다'),
 ('가로막신경','Phrenic nerve',(173.6,180),'심장 옆을 지나 횡격막까지 내려간다'),
 ('횡격막에 닿는 곳','Diaphragmatic end',(185,236.6),'자극되면 딸꾹질이 난다')]),
# --- arm
'acromion':(side([clavicle,A[0],humerus],L),side([acromion],L),[
 ('어깨뼈봉우리','Acromion',(224,146.4),'삼각근 주사는 여기서 손가락 2~3개 너비 아래에 놓는다'),
 ('어깨뼈가시','Spine of the scapula',(212,152),'등 쪽에서 봉우리까지 이어지는 능선')]),
'humerus':(side([A[0],acromion,A[4],A[5]],L),side([humerus],L),[
 ('위팔뼈머리','Head',(222,161),'어깨관절을 이룬다'),
 ('수술목','Surgical neck',(230,176),'겨드랑신경이 감고 돌아 골절 때 다친다'),
 ('위팔뼈몸통','Shaft',(233,213),'노신경이 뒤에서 감고 내려간다'),
 ('안쪽위관절융기','Medial epicondyle',(231.6,262),'뒤로 자신경이 지나 부딪히면 찌릿하다')]),
'forearm':(side([humerus]+A[6:14],L),side(A[4:6],L),[
 ('노뼈머리','Radial head',(247,271),'팔꿈치에서 돌아 손바닥을 뒤집는다'),
 ('노뼈','Radius',(254,309),'엄지 쪽 뼈. 손을 짚고 넘어지면 아래끝이 잘 부러진다'),
 ('자뼈','Ulna',(243.6,305),'새끼손가락 쪽 뼈')]),
'styloid':(side([A[4]]+A[6:],L),side([A[5]],L),[
 ('붓돌기','Radial styloid process',(270,350),'엄지 쪽 손목에서 만져진다. 안쪽에서 노동맥이 뛴다'),
 ('자뼈 끝','Head of the ulna',(256,348.6),'새끼손가락 쪽 손목에 튀어나온 곳')]),
'carpals':(side(A[4:6]+A[14:],L),side(A[6:14],L),[
 ('손배뼈','Scaphoid',(267.4,357),'손을 짚고 넘어질 때 가장 잘 부러지는 손목뼈'),
 ('반달뼈','Lunate',(262.4,355.4),'어긋나면 손목굴의 정중신경을 누른다'),
 ('갈고리뼈','Hamate',(259.6,362),'손목굴의 새끼손가락 쪽 벽')]),
'deltoid':(side([clavicle,A[0],humerus,acromion],L),art('deltoid'),[
 ('주사 부위','Injection site',(231,170),'봉우리에서 손가락 2~3개 너비 아래, 가장 두꺼운 곳'),
 ('닿는곳','Deltoid insertion',(234.6,197),'위팔뼈 바깥쪽 가운데에 붙어 팔을 옆으로 든다')]),
'triceps':(side([A[0],humerus]+A[4:6],L),art('triceps'),[
 ('힘살','Muscle belly',(234,208),'팔꿈치를 편다'),
 ('힘줄','Triceps tendon',(239,257),'두드려 C7 반사를 본다')]),
'forearm_flexors':(side([humerus]+A[4:],L),art('forearm_flexors'),[
 ('굽힘근 힘살','Flexor bellies',(249,296),'손목과 손가락을 굽힌다. 막 안이 부으면 신경이 눌린다'),
 ('굽힘근 힘줄','Flexor tendons',(261,342),'손목굴을 지나 손가락으로 간다')]),
'carpi_radialis':(side([humerus]+A[4:],L),art('carpi_radialis'),[
 ('힘살','Muscle belly',(247,292),'손목을 엄지 쪽으로 굽힌다'),
 ('힘줄','Tendon',(262,340),'이 힘줄 바로 바깥쪽에서 노동맥이 뛴다')]),
'thenar':(side(A[4:],L),art('thenar'),[
 ('엄지두덩근','Thenar muscles',(271,368),'엄지를 다른 손가락에 맞댄다. 정중신경이 오래 눌리면 마른다')]),
'axillary_nerve':(side([A[0],acromion,humerus],L),art('axillary_nerve'),[
 ('겨드랑신경','Axillary nerve',(224,174),'위팔뼈 수술목을 감고 돈다'),
 ('삼각근 가지','Deltoid branch',(237,178),'다치면 팔을 옆으로 들지 못한다')]),
'radial_nerve':(side([humerus]+A[4:],L),art('radial_nerve'),[
 ('위팔 부분','In the arm',(236.7,215),'위팔뼈 뒤 고랑을 지나 골절 때 다치기 쉽다'),
 ('아래팔 부분','In the forearm',(258.4,300),'손목을 펴는 근육을 움직인다. 다치면 손목이 처진다'),
 ('얕은가지','Superficial branch',(278,366),'손등 엄지 쪽 감각을 맡는다')]),
'forearm_vessels':(side([humerus]+A[4:],L),art('forearm_vessels'),[
 ('위팔동맥','Brachial artery',(239.6,256),'팔오금 안쪽. 혈압을 잴 때 듣는 곳'),
 ('노동맥','Radial artery',(256,296),'엄지 쪽. 손목에서 맥박을 잰다'),
 ('자동맥','Ulnar artery',(243,296),'새끼손가락 쪽으로 내려간다')]),
'radial_artery':(side([humerus]+A[4:],L),art('radial_artery'),[
 ('노동맥','Radial artery',(266,342),'동맥혈가스 검사에서 가장 먼저 고른다'),
 ('자동맥','Ulnar artery',(254.6,344),'알렌검사로 이 동맥만으로 손에 피가 도는지 본다'),
 ('손바닥활','Palmar arch',(263,373.8),'두 동맥이 손바닥에서 이어진다')]),
'carpal_tunnel':(side(A[4:],L),art('carpal_tunnel'),[
 ('굽힘근지지띠','Flexor retinaculum',(259,358),'손목굴의 지붕. 두꺼워지면 신경을 누른다'),
 ('정중신경','Median nerve',(260.2,344),'손목굴 안을 지난다'),
 ('손가락 가지','Digital branches',(267,386),'엄지부터 약지 절반까지 감각을 맡는다')]),
# --- abdomen
'lumbar':(['pelvis'],B,[
 ('1번 허리뼈','L1',(160,284.3),'척수는 1~2번 높이에서 끝난다'),
 ('3~4번 사이','L3-L4 interspace',(160,322),'허리천자를 하는 자리. 척수가 없다'),
 ('4번 허리뼈','L4',(176,328.8),'엉덩뼈능선과 같은 높이다')]),
'cva':(B+[C[4]],side([rib[12]],(1,-1)),[
 ('갈비척추각','Costovertebral angle',(172,281),'주먹으로 가볍게 두드려 아프면 신우신염을 의심한다'),
 ('12번째 갈비뼈','12th rib',(187,283.5),'등 쪽에서 이 뼈 아래에 콩팥이 있다')]),
'cartilage9':(ribs([7,8,10],R),ribs([9],R),[
 ('9번째 갈비연골','9th costal cartilage',(112.6,275),'배곧은근 바깥 모서리와 만나는 곳. 머피징후를 본다'),
 ('9번째 갈비뼈','9th rib',(97,276.4),'옆구리를 돌아 앞으로 온다')]),
'asis':([],['pelvis'],[
 ('위앞엉덩뼈가시','ASIS',(97,357),'배꼽과 잇는 선의 바깥쪽 3분의 1이 맥버니점이다'),
 ('엉덩뼈능선','Iliac crest',(117,341.6),'좌우를 이으면 4번 허리뼈 높이다')]),
'abdominal_wall':(['pelvis']+ribs([8,9,10])+B,art('abdominal_wall'),[
 ('배벽근육','Abdominal wall muscles',(106,320),'염증이 배막까지 퍼지면 판자처럼 굳는다'),
 ('맥버니점','McBurney point',(119,349),'막창자꼬리가 있는 자리. 눌렀다 뗄 때 더 아프다')]),
'rectus':(['pelvis']+ribs([6,7,8,9]),art('rectus'),[
 ('배곧은근','Rectus abdominis',(147,310),'윗몸을 일으킨다'),
 ('바깥 모서리','Lateral border',(126,276),'오른쪽 갈비연골과 만나는 곳이 머피징후 자리다')]),
'quadratus':(['pelvis']+B+side([rib[12]],(1,-1)),art('quadratus'),[
 ('허리네모근','Quadratus lumborum',(187,312),'콩팥 뒤를 받친다'),
 ('엉덩뼈능선 붙는곳','Iliac crest attachment',(196,341),'골반에서 시작해 마지막 갈비뼈까지 간다')]),
'psoas':(['pelvis']+B+side(G[:1],(1,-1)),art('psoas'),[
 ('큰허리근','Psoas major',(180,330),'넓적다리를 들어 올린다. 충수염이면 다리를 펼 때 아프다'),
 ('닿는곳','Femoral insertion',(209,414),'넙다리뼈 안쪽 작은돌기에 붙는다')]),
'appendix':(['pelvis'],art('appendix'),[
 ('막창자','Cecum',(116.6,344),'큰창자가 시작되는 곳'),
 ('막창자꼬리','Appendix',(125,364),'입구가 막히면 붓고 터질 수 있다')]),
'gallbladder':(art('liver'),art('gallbladder'),[
 ('쓸개','Gallbladder',(118,279),'쓸개즙을 모았다가 기름진 음식이 오면 내보낸다'),
 ('쓸개관','Bile duct',(141.6,280),'돌이 막으면 황달이 온다')]),
'liver':([],art('liver')+art('portal'),[
 ('오른엽','Right lobe',(118,266),'해독하고 피를 굳히는 단백질을 만든다'),
 ('왼엽','Left lobe',(172,254.6),'명치 쪽으로 뻗는다'),
 ('문맥','Portal vein',(155,279),'간이 굳으면 압력이 올라 복수와 정맥류가 생긴다')]),
'kidneys':(B+side([rib[12],rib[11]],(1,-1)),art('kidneys'),[
 ('콩팥','Kidney',(194,298),'피를 걸러 소변을 만든다'),
 ('콩팥동맥','Renal artery',(173,292.5),'좁아지면 혈압이 오른다'),
 ('요관','Ureter',(176,335),'돌이 걸리면 옆구리에서 사타구니로 아프다')]),
'pancreas':([],art('pancreas'),[
 ('샘창자','Duodenum',(134,288),'이자액과 쓸개즙이 들어온다'),
 ('이자머리','Head',(148,298),'샘창자에 안겨 있다'),
 ('이자몸통','Body',(172,289),'척추 바로 앞이라 통증이 등으로 뚫는다'),
 ('이자꼬리','Tail',(198,276.4),'지라에 닿는다')]),
'spleen':(ribs([8,9,10],L),art('spleen'),[
 ('지라','Spleen',(217,264),'피가 많아 터지면 쇼크가 온다'),
 ('지라문','Splenic hilum',(210,263),'혈관이 드나드는 안쪽 면')]),
# --- pelvis
'hipbone':(P[:2],['pelvis'],[
 ('엉덩뼈','Ilium',(205,358),'안쪽으로 큰 혈관이 지나 부러지면 피가 많이 난다'),
 ('엉덩관절절구','Acetabulum',(205.6,398),'넙다리뼈 머리가 들어가는 곳'),
 ('두덩뼈','Pubis',(171,408),'앞쪽에서 좌우가 만난다'),
 ('궁둥뼈','Ischium',(193,426.6),'앉을 때 닿는 뼈. 욕창이 잘 생긴다')]),
'sacrum':(['pelvis'],P[:2],[
 ('엉치뼈','Sacrum',(160,366),'누워 지내면 가장 많이 눌리는 곳'),
 ('엉치뼈구멍','Sacral foramina',(169.8,372.8),'다리와 방광으로 가는 신경이 나온다'),
 ('꼬리뼈','Coccyx',(160,403),'기대앉으면 눌린다')]),
'pubis':([],['pelvis'],[
 ('두덩뼈결합','Pubic symphysis',(160,409),'방광이 차면 이 위가 불룩해진다'),
 ('두덩뼈','Pubis',(172,408.4),'자궁바닥 높이를 여기서부터 잰다')]),
'trochanter':(['pelvis'],side(G[:1],R),[
 ('큰돌기','Greater trochanter',(94,399),'엉덩이 옆에서 만져진다. 옆으로 누우면 눌린다'),
 ('넙다리뼈목','Femoral neck',(105,404),'나이 든 사람이 넘어질 때 잘 부러진다')]),
'gluteus_medius':(['pelvis']+side(G[:1],R),art('gluteus_medius'),[
 ('주사 부위','Ventrogluteal site',(104,362),'앞쪽 가시와 능선 사이. 큰 신경과 혈관이 없다'),
 ('닿는곳','Trochanteric insertion',(94,392),'큰돌기에 붙어 다리를 옆으로 벌린다')]),
'detrusor':(['pelvis'],art('detrusor'),[
 ('방광배뇨근','Detrusor muscle',(160,396),'줄어들면 소변이 나온다. 힘을 잃으면 소변이 남는다')]),
'myometrium':(['pelvis'],art('myometrium'),[
 ('자궁바닥','Fundus',(160,352),'출산 뒤 단단한지 만져 본다'),
 ('자궁근육층','Myometrium',(150,374),'줄어들며 혈관을 조여 피를 멈춘다'),
 ('자궁목','Cervix',(160,404),'출산 때 열린다')]),
'gluteus_maximus':(['pelvis']+side(G[:1],(1,-1)),art('gluteus_maximus'),[
 ('큰볼기근','Gluteus maximus',(195,390),'엉덩관절을 편다. 궁둥신경이 아래로 지난다'),
 ('엉치뼈 붙는곳','Sacral origin',(176,372),'누우면 뼈와 침대 사이에서 눌린다')]),
'iliacus':(['pelvis']+B+side(G[:1],(1,-1)),art('iliacus')+art('psoas'),[
 ('엉덩근','Iliacus',(207,362),'골반뼈 안쪽 면을 채운다'),
 ('큰허리근','Psoas major',(181,332),'엉덩근과 합쳐 넓적다리를 들어 올린다')]),
'sciatic':(['pelvis']+side(G[:1],R),art('sciatic'),[
 ('신경뿌리','Roots (L4-S3)',(143,378),'허리뼈 4번부터 엉치뼈 3번까지의 신경이 모인다'),
 ('궁둥신경','Sciatic nerve',(118,412),'몸에서 가장 굵은 신경. 큰볼기근 아래를 지난다'),
 ('넓적다리 부분','In the thigh',(114.6,455),'다치면 발목을 들지 못한다')]),
'bladder':(['pelvis'],art('bladder'),[
 ('소변','Urine',(160,388),'못 누면 두덩뼈 위로 불룩해진다'),
 ('방광벽','Bladder wall',(144.8,388),'오래 늘어나면 줄어드는 힘을 잃는다')]),
'uterus':(['pelvis'],art('uterus'),[
 ('태반 자리','Placental site',(160,357),'태반이 떨어진 뒤 열린 혈관이 남는다'),
 ('자궁안','Uterine cavity',(160,376),'태반 조각이 남으면 피가 멎지 않는다'),
 ('자궁벽','Uterine wall',(142.6,368),'물렁하면 바로 자궁바닥을 마사지한다')]),
'capillaries':(['pelvis'],art('capillaries'),[
 ('세동맥','Arterioles',(178,362.4),'산소를 실은 피가 들어온다'),
 ('눌리는 자리','Pressure point',(160,384),'뼈와 침대 사이에서 눌려 피가 막힌다'),
 ('세정맥','Venules',(142,362.4),'쓰고 난 피가 나간다')]),
'pelvic_vessels':(['pelvis']+B,art('pelvic_vessels'),[
 ('배대동맥','Abdominal aorta',(160,327),'골반 위에서 좌우로 갈라진다'),
 ('속엉덩동맥','Internal iliac artery',(178,374),'골반안 장기로 간다. 골반골절 때 다친다'),
 ('바깥엉덩동맥','External iliac artery',(196,384),'다리로 내려간다')]),
# --- leg
'femur_head':(['pelvis'],side(G[:1],R),[
 ('넙다리뼈머리','Femoral head',(114,398),'목이 부러지면 피가 끊겨 괴사하기 쉽다'),
 ('넙다리뼈목','Femoral neck',(105,404),'부러지면 다리가 짧아지고 바깥으로 돌아간다'),
 ('큰돌기','Greater trochanter',(94,399),'중간볼기근이 붙는다')]),
'femur':(['pelvis']+side(G[1:6],R),side(G[:1],R),[
 ('넙다리뼈머리','Head',(114,398),'엉덩관절을 이룬다'),
 ('넙다리뼈몸통','Shaft',(102.6,440),'부러지면 1리터 넘게 피가 날 수 있다'),
 ('넙다리뼈관절융기','Condyles',(127,505),'무릎관절을 이룬다')]),
'tibia':(side([G[0]]+G[6:],R),side(G[1:3],R),[
 ('정강뼈','Tibia',(124,556),'앞쪽은 살이 얇아 뼈가 바로 만져진다'),
 ('종아리뼈','Fibula',(111.4,556),'가는 바깥쪽 뼈'),
 ('안쪽복사','Medial malleolus',(134.4,603),'바로 뒤에서 뒤정강동맥이 뛴다'),
 ('가쪽복사','Lateral malleolus',(116.6,604),'발목을 삐면 이 아래가 붓는다')]),
'fibula_head':(side([G[0],G[2]],R),side([G[1]],R),[
 ('종아리뼈머리','Head',(109,524),'무릎 바깥쪽에서 만져진다'),
 ('종아리뼈목','Neck',(110,534),'신경이 피부 바로 아래로 감고 돈다. 누르지 않는다')]),
'tuberosity':(side([G[0],G[1]],R),side([G[2],G[5]],R),[
 ('무릎뼈','Patella',(121.4,499),'바로 아래 힘줄을 두드려 무릎반사를 본다'),
 ('정강뼈거친면','Tibial tuberosity',(121.6,528),'무릎힘줄이 붙는다'),
 ('안쪽 평평한 면','Proximal medial surface',(130.6,532),'어른의 골내주사를 놓는 자리')]),
'metatarsal':(side(G[2:3]+G[6:13],R),side(G[13:],R),[
 ('첫째 발허리뼈머리','1st metatarsal head',(133,627),'당뇨발 궤양이 잘 생긴다'),
 ('다섯째 발허리뼈머리','5th metatarsal head',(108.8,625),'신발에 눌리기 쉽다')]),
'quadriceps':(['pelvis']+side(G[:6],R),art('quadriceps'),[
 ('넙다리네갈래근','Quadriceps femoris',(110,440),'무릎을 편다'),
 ('가쪽넓은근','Vastus lateralis',(97.5,425),'아기의 근육주사 자리'),
 ('무릎힘줄','Patellar tendon',(121.4,522),'두드리면 다리가 튄다. L2~4를 본다')]),
'calf':(side(G,R),art('calf'),[
 ('장딴지근','Gastrocnemius',(121,545),'걸을 때 정맥피를 짜 올린다'),
 ('아킬레스힘줄','Achilles tendon',(124.6,592),'끊어지면 발끝으로 서지 못한다')]),
'tibialis':(side(G,R),art('tibialis'),[
 ('앞정강근','Tibialis anterior',(115,550),'발등을 들어 올린다. 힘이 빠지면 발이 처진다'),
 ('힘줄','Tendon',(125,598),'발등을 들면 발목 앞에 도드라진다')]),
'foot_intrinsic':(side(G[2:3]+G[6:],R),art('foot_intrinsic'),[
 ('발 속근육','Intrinsic foot muscles',(124,626),'약해지면 발가락이 굽고 눌리는 곳이 바뀐다')]),
'prosthesis':(['pelvis']+side([G[0]],R),art('prosthesis'),[
 ('인공절구','Acetabular cup',(119,390),'골반에 끼운 컵'),
 ('인공머리','Femoral head component',(113.6,398),'다리를 꼬거나 90도 넘게 굽히면 빠질 수 있다'),
 ('줄기','Femoral stem',(100,430),'넙다리뼈 속에 박힌 기둥')]),
'marrow':(['pelvis']+side(G[:1],R),art('marrow'),[
 ('골수의 지방','Marrow fat',(102.4,436),'큰 뼈가 부러지면 혈관으로 새어 나온다'),
 ('넙다리정맥','Femoral vein',(113.2,440),'지방이 심장을 거쳐 폐로 간다'),
 ('지방방울','Fat droplet',(112.6,451.5),'폐혈관을 막으면 숨이 차고 점상출혈이 생긴다')]),
'deep_veins':(side(G,R),art('deep_veins'),[
 ('오금정맥','Popliteal vein',(122,512),'종아리 정맥이 무릎 뒤에서 모인다'),
 ('혈전','Thrombus',(125,560),'떨어지면 폐로 간다. 주무르지 않는다'),
 ('종아리 깊은정맥','Deep calf vein',(126.4,588),'오래 누워 있으면 피가 고인다')]),
'fibular_nerve':(side(G,R),art('fibular_nerve'),[
 ('감는 자리','At the fibular neck',(105.4,522),'다리를 꼬거나 석고붕대가 조이면 눌린다'),
 ('깊은가지','Deep branch',(115.6,555),'발목을 들어 올린다'),
 ('얕은가지','Superficial branch',(110.8,575),'발등 감각을 맡는다')]),
'femoral_nerve':(['pelvis']+B+side(G[:1],R),art('femoral_nerve'),[
 ('신경뿌리 L2~4','Roots L2-L4',(160,312),'무릎반사가 이 높이를 본다'),
 ('넙다리신경','Femoral nerve',(115,420),'넙다리네갈래근을 움직인다')]),
'foot_nerves':(side(G[2:3]+G[6:],R),art('foot_nerves'),[
 ('발목 부분','At the ankle',(126,600),'감각이 떨어지면 다쳐도 모른다'),
 ('발가락 가지','Digital branch',(121.6,622),'당뇨병이면 발끝부터 저려 온다')]),
}
WITH={'vein':side([clavicle],R),'cva':B[:3]}   # context that must fit in the picture too
# Pictures cut from a larger drawing: left, top, right, bottom.
CUT={'skull':(118,10,202,120),'temporal':(166,30,204,92),'carpal_tunnel':(240,334,288,410),'styloid':(240,326,286,372),'kidneys':(112,272,208,346),
'asis':(88,334,150,404),'hipbone':(88,334,232,436),'pubis':(136,388,184,424),'trochanter':(82,382,132,432),'femur_head':(82,382,132,432),
'marrow':(82,384,140,492),'deep_veins':(92,498,146,612),'fibula_head':(94,508,140,550),'tuberosity':(92,488,140,550),'iliacus':(92,300,228,430),
'psoas':(100,274,220,426),'forearm_vessels':(228,244,284,372),'radial_artery':(238,320,286,380),'phrenic':(122,108,198,246),'thyroid':(130,118,190,176),
'sciatic':(86,360,158,480),'femoral_nerve':(86,280,176,480),'hyoid':(140,106,180,146),'iris':(158,50,194,80)}
def bounds(calls):
    pts=[(MID+s*x,y) for p,a,k in calls for s in k.get('sides',(1,-1)) for q in p for x,y in q]
    xs,ys=[p[0] for p in pts],[p[1] for p in pts]; return min(xs),min(ys),max(xs),max(ys)
def draw(name):
    back,main,parts=SPOTS[name]; x0,y0,x1,y1=CUT.get(name) or bounds([c for c in main if not isinstance(c,str)]+WITH.get(name,[])); m=0 if name in CUT else max(x1-x0,y1-y0)*.1+3
    # Never a thin strip: a long bone gets room above and below.
    h=max(y1-y0,(x1-x0)*.62); w=max(x1-x0,(y1-y0)*.62); cx,cy=(x0+x1)/2,(y0+y1)/2
    box=tuple(int(round(v)) for v in (cx-w/2-m,cy-h/2-m,cx+w/2+m,cy+h/2+m))
    K.OUT=SIZE//max(box[2]-box[0],box[3]-box[1]); K.SS=K.OUT*2
    a,b=Layer(box),Layer(box)
    for layer,calls in ((a,back),(b,main)):
        for c in calls:
            if isinstance(c,str):
                w=WHOLE[c](); layer.im.alpha_composite(w.im.crop(tuple((v-w.box[i%2])*K.OUT for i,v in enumerate(box))))
            else: layer.bone(c[0],*c[1],**c[2])
    alpha=a.im.getchannel('A'); dark=a.im.convert('RGB').point(lambda v:int(v*.42)); dark.putalpha(alpha)
    im=Image.alpha_composite(dark,b.im)
    for n,_,(x,y),_ in parts:
        p=(int((x-box[0])*K.OUT),int((y-box[1])*K.OUT))
        assert 0<=p[0]<im.width and 0<=p[1]<im.height,(name,n)
        if im.getpixel(p)[3]<100: print('off the drawing:',name,n,flush=True)
    with tempfile.NamedTemporaryFile(suffix='.png') as t:
        im.save(t.name,compress_level=1)
        subprocess.run(['sips','-s','format','heic','-s','formatOptions','70',t.name,'--out',ROOT+f'detail_{name}.heic'],check=True,capture_output=True)
    return box
if __name__=='__main__':
    path=ROOT+'details.json'; out={d['id']:d for d in json.load(open(path))} if os.path.exists(path) else {}
    names=sys.argv[1:] or list(SPOTS)
    assert set(SPOTS)=={p['id'] for m in json.load(open(ROOT+'maps.json')) for p in m['spots']}
    with Pool(3) as pool:
        for name,(x0,y0,x1,y1) in zip(names,pool.imap(draw,names)):
            out[name]=dict(id=name,rect=[x0,y0,x1-x0,y1-y0],parts=[dict(name=n,nameEn=e,at=list(p),note=t) for n,e,p,t in SPOTS[name][2]])
    json.dump([out[k] for k in SPOTS if k in out],open(path,'w'),ensure_ascii=False,indent=1)
