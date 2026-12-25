"""Writes Resources/maps.json: the places of every region, the ways between them and where symptoms start.

A symptom hangs only on the place whose damage causes it. Layers that are merely passed have none.
Usage: python3 maps.py
"""
import json, os
from PIL import Image
ROOT=os.path.dirname(os.path.abspath(__file__))+'/../../BoneChain/Resources/'
rects=json.load(open(ROOT+'arts.json')); items={i['id']:i for i in json.load(open(ROOT+'content.json'))}
# id: layer (0 bone, 1 muscle, 2 organ), name, original, art, point, chains whose symptoms start here
# A place that belongs to two regions is one entry: what is learnt in one is known in the other.
SPOTS={
# chest
'sternum':(0,'복장뼈(흉골)','Sternum',None,(160,207),[]),
'clavicle':(0,'빗장뼈(쇄골)','Clavicle',None,(125,162),[]),
'ribs_left':(0,'왼쪽 5번째 갈비사이','Left 5th intercostal space',None,(198,241),[]),
'ribs_right':(0,'오른쪽 갈비뼈','Right ribs',None,(113,229),[]),
'ribs_lower':(0,'아래쪽 갈비뼈','Lower ribs',None,(219,277),[]),
'pectoralis':(1,'큰가슴근(대흉근)','Pectoralis major','pectoralis',(190,190),[]),
'intercostal':(1,'갈비사이근(늑간근)','Intercostal muscles','intercostal',(199.3,241),[]),
'diaphragm':(1,'횡격막(가로막)','Diaphragm','diaphragm',(200,262),[]),
'subclavius':(1,'빗장밑근(쇄골하근)','Subclavius','subclavius',(126.3,159.7),[]),
'neck':(1,'목빗근·목갈비근','Sternocleidomastoid and scalenes','neck_accessory',(143.3,156.3),[]),
'heart':(2,'심장','Heart','heart',(178,218),['c1','c2']),
'lungs':(2,'폐','Lungs','lungs',(209,238),['c5']),
'pleura':(2,'가슴막안(흉막강)','Pleural cavity','pleura',(122,225),['c3']),
'bronchi':(2,'기관지','Bronchi','bronchi',(160,160),['c4']),
'vein':(2,'빗장밑정맥','Subclavian vein','subclavian_vein',(125,164.3),['c6']),
# head and neck
'skull':(0,'머리뼈(두개골)','Skull (cranium)',None,(160,30),[]),
'temporal':(0,'관자뼈(측두골)','Temporal bone',None,(191,57),[]),
'cspine':(0,'목뼈(경추)','Cervical vertebrae',None,(160,127),[]),
'hyoid':(0,'목뿔뼈(설골)','Hyoid bone','hyoid',(160,121.4),[]),
'temporalis':(1,'관자근(측두근)','Temporalis','temporalis',(190,45),[]),
'iris':(1,'동공조임근','Sphincter pupillae','iris',(175.6,61.6),[]),
'strap':(1,'목뿔아래근(띠근육)','Infrahyoid (strap) muscles','strap',(165,138),[]),
'nuchal':(1,'목덜미근육','Nuchal muscles','nuchal',(144,113),[]),
'brain':(2,'뇌와 눈돌림신경','Brain and oculomotor nerve (CN III)','brain',(160,46),['h5']),
'meningeal_artery':(2,'중간뇌막동맥','Middle meningeal artery','meningeal_artery',(189.6,60),['h1']),
'thyroid':(2,'갑상샘','Thyroid gland','thyroid',(151,143),['h3']),
'meninges':(2,'뇌막과 뇌척수액','Meninges and cerebrospinal fluid (CSF)','meninges',(160,100),['h4']),
'phrenic':(2,'가로막신경(횡격막신경)','Phrenic nerve','phrenic',(173,158),['h2']),
# arm
'acromion':(0,'어깨뼈봉우리(견봉)','Acromion',None,(225,147.5),[]),
'humerus':(0,'위팔뼈(상완골)','Humerus',None,(234,213),[]),
'forearm':(0,'노뼈와 자뼈(요골·척골)','Radius and ulna',None,(253,306),[]),
'styloid':(0,'노뼈 붓돌기','Radial styloid process',None,(270,350),[]),
'carpals':(0,'손목뼈(수근골)','Carpal bones',None,(264,359),[]),
'deltoid':(1,'어깨세모근(삼각근)','Deltoid','deltoid',(230,168),[]),
'triceps':(1,'위팔세갈래근(상완삼두근)','Triceps brachii','triceps',(234,205),[]),
'forearm_flexors':(1,'아래팔 굽힘근','Forearm flexors','forearm_flexors',(249,296),[]),
'carpi_radialis':(1,'노쪽손목굽힘근','Flexor carpi radialis','carpi_radialis',(262,340),[]),
'thenar':(1,'엄지두덩근','Thenar muscles','thenar',(271,368),[]),
'axillary_nerve':(2,'겨드랑신경(액와신경)','Axillary nerve','axillary_nerve',(230.7,172.7),['r2']),
'radial_nerve':(2,'노신경(요골신경)','Radial nerve','radial_nerve',(236.7,215),['r1']),
'forearm_vessels':(2,'아래팔 동맥','Forearm arteries','forearm_vessels',(256,296),['r3']),
'radial_artery':(2,'노동맥(요골동맥)','Radial artery','radial_artery',(266,342),['r4']),
'carpal_tunnel':(2,'손목굴의 정중신경','Median nerve in the carpal tunnel','carpal_tunnel',(264,358),['r5']),
# abdomen
'lumbar':(0,'허리뼈(요추)','Lumbar vertebrae',None,(160,300),[]),
'cva':(0,'갈비척추각','Costovertebral angle (CVA)',None,(173,280),[]),
'cartilage9':(0,'오른쪽 9번째 갈비연골','Right 9th costal cartilage',None,(112,275),[]),
'asis':(0,'위앞엉덩뼈가시','Anterior superior iliac spine (ASIS)',None,(97,359),[]),
'abdominal_wall':(1,'배벽근육','Abdominal wall muscles','abdominal_wall',(107,330),[]),
'rectus':(1,'배곧은근(복직근)','Rectus abdominis','rectus',(126,276),[]),
'quadratus':(1,'허리네모근(요방형근)','Quadratus lumborum','quadratus',(187,312),[]),
'psoas':(1,'큰허리근(대요근)','Psoas major','psoas',(180,330),[]),
'appendix':(2,'막창자꼬리(충수)','Vermiform appendix','appendix',(125,362),['a1']),
'gallbladder':(2,'쓸개(담낭)','Gallbladder','gallbladder',(118,280),['a2']),
'liver':(2,'간','Liver','liver',(128,258),['a3']),
'kidneys':(2,'콩팥(신장)','Kidneys','kidneys',(193,297),['a4']),
'pancreas':(2,'이자(췌장)','Pancreas','pancreas',(168,290),['a5']),
'spleen':(2,'지라(비장)','Spleen','spleen',(215,265),['a6']),
# pelvis
'hipbone':(0,'골반뼈','Hip bone',None,(205,358),[]),
'sacrum':(0,'엉치뼈(천골)','Sacrum',None,(160,370),[]),
'pubis':(0,'두덩뼈결합(치골결합)','Pubic symphysis',None,(160,409),[]),
'trochanter':(0,'큰돌기(대전자)','Greater trochanter',None,(94,398),[]),
'gluteus_medius':(1,'중간볼기근(중둔근)','Gluteus medius','gluteus_medius',(102,370),[]),
'detrusor':(1,'방광배뇨근','Detrusor muscle','detrusor',(160,400),[]),
'myometrium':(1,'자궁근육층','Myometrium','myometrium',(153,372),[]),
'gluteus_maximus':(1,'큰볼기근(대둔근)','Gluteus maximus','gluteus_maximus',(195,385),[]),
'iliacus':(1,'엉덩근(장골근)','Iliacus','iliacus',(205,364),[]),
'sciatic':(2,'궁둥신경(좌골신경)','Sciatic nerve','sciatic',(118,410),['p1']),
'bladder':(2,'방광','Urinary bladder','bladder',(160,390),['p2']),
'uterus':(2,'자궁','Uterus','uterus',(160,364),['p3']),
'capillaries':(2,'피부 모세혈관','Capillaries of skin and subcutaneous tissue','capillaries',(160,376),['p4']),
'pelvic_vessels':(2,'골반 혈관','Pelvic veins and arteries','pelvic_vessels',(196,384),['p5']),
# leg
'femur_head':(0,'넙다리뼈 머리와 목','Head and neck of the femur',None,(109,399),[]),
'femur':(0,'넙다리뼈 몸통','Shaft of the femur',None,(105,455),[]),
'tuberosity':(0,'정강뼈거친면','Tibial tuberosity',None,(121.5,528),[]),
'fibula_head':(0,'종아리뼈머리','Head of the fibula',None,(109,524),[]),
'tibia':(0,'정강뼈와 종아리뼈','Tibia and fibula',None,(123,566),[]),
'metatarsal':(0,'발허리뼈머리','Metatarsal heads',None,(122,628),[]),
'quadriceps':(1,'넙다리네갈래근(대퇴사두근)','Quadriceps femoris','quadriceps',(109,445),[]),
'calf':(1,'장딴지근과 가자미근','Gastrocnemius and soleus','calf',(120,555),[]),
'tibialis':(1,'앞정강근(전경골근)','Tibialis anterior','tibialis',(115,550),[]),
'foot_intrinsic':(1,'발 속근육','Intrinsic muscles of the foot','foot_intrinsic',(124,626),[]),
'prosthesis':(2,'인공 엉덩관절','Hip prosthesis','prosthesis',(113,398),['l2']),
'marrow':(2,'골수의 지방','Bone marrow fat','marrow',(102.5,436),['l1']),
'femoral_nerve':(2,'넙다리신경(대퇴신경)','Femoral nerve','femoral_nerve',(115,420),['l5']),
'fibular_nerve':(2,'온종아리신경(총비골신경)','Common fibular (peroneal) nerve','fibular_nerve',(104.6,522),['l4']),
'deep_veins':(2,'종아리 깊은정맥','Deep veins of the calf','deep_veins',(124,562),['l3']),
'foot_nerves':(2,'발의 신경과 혈관','Nerves and small vessels of the foot','foot_nerves',(124,612),['l6']),
}
# region: where it starts, ways, and the way each chain takes
REGIONS={
'c':('sternum',[
('sternum','clavicle','빗장뼈 안쪽 끝이 복장뼈와 만난다'),
('sternum','ribs_left','갈비뼈가 갈비연골로 복장뼈에 이어진다'),
('ribs_left','ribs_lower','갈비뼈를 아래로 세어 내려간 자리다'),
('sternum','pectoralis','복장뼈에서 시작해 가슴 앞을 덮는 근육이다'),
('clavicle','subclavius','빗장뼈 아랫면에 붙은 근육이다'),
('clavicle','neck','목빗근은 빗장뼈와 복장뼈에 붙는다'),
('ribs_left','intercostal','갈비뼈 사이를 채운 근육이다'),
('ribs_right','intercostal','갈비뼈 사이를 채운 근육이다'),
('ribs_lower','diaphragm','횡격막은 아래쪽 갈비뼈에 붙어 있다'),
('pectoralis','heart','가슴벽 안쪽, 복장뼈 뒤에 심장이 있다'),
('intercostal','heart','왼쪽 다섯째 갈비사이 안쪽에서 심장끝이 뛴다'),
('intercostal','pleura','갈비사이근 바로 안쪽이 가슴막안이다'),
('diaphragm','lungs','횡격막이 내려가야 폐 아래쪽이 펴진다'),
('subclavius','vein','빗장밑근 뒤로 빗장밑정맥이 지난다'),
('neck','bronchi','숨길이 좁아지면 목 근육까지 써서 숨을 쉰다'),
('vein','heart','빗장밑정맥의 피는 심장 오른쪽으로 간다'),
('heart','lungs','심장과 폐는 피를 주고받는다'),
('bronchi','lungs','기관지는 갈라져 폐 속 폐포까지 이어진다'),
],{'c1':['ribs_left','intercostal','heart'],'c2':['sternum','pectoralis','heart'],'c3':['ribs_right','intercostal','pleura'],
'c4':['clavicle','neck','bronchi'],'c5':['ribs_lower','diaphragm','lungs'],'c6':['clavicle','subclavius','vein']}),
'h':('skull',[
('skull','temporal','머리뼈의 옆면이 관자뼈다'),
('skull','cspine','머리뼈는 목뼈 위에 얹혀 있다'),
('cspine','hyoid','목뿔뼈는 셋째 목뼈 높이 앞쪽에 떠 있다'),
('temporal','temporalis','관자근이 이 얇은 뼈를 덮고 있다'),
('skull','iris','머리뼈의 눈확 안에 눈이 있다'),
('hyoid','strap','목뿔뼈에서 아래로 내려오는 근육이다'),
('cspine','neck','목갈비근은 목뼈 옆에서 시작한다'),
('cspine','nuchal','목덜미근육은 목뼈 뒤를 덮는다'),
('temporalis','meningeal_artery','근육과 얇은 뼈 바로 안쪽으로 동맥이 지난다'),
('iris','brain','뇌에서 나온 눈돌림신경이 동공을 조인다'),
('strap','thyroid','띠근육 바로 뒤에 갑상샘이 있다'),
('neck','phrenic','가로막신경은 앞목갈비근 앞을 타고 내려간다'),
('nuchal','meninges','뇌막에 염증이 생기면 목덜미가 굳는다'),
('brain','meninges','뇌막이 뇌와 척수를 감싼다'),
('brain','meningeal_artery','동맥이 터지면 고인 피가 뇌를 누른다'),
],{'h1':['temporal','temporalis','meningeal_artery'],'h2':['cspine','neck','phrenic'],'h3':['hyoid','strap','thyroid'],
'h4':['cspine','nuchal','meninges'],'h5':['skull','iris','brain']}),
'r':('humerus',[
('acromion','humerus','봉우리 바로 아래가 어깨관절이다'),
('humerus','forearm','팔꿈치에서 만난다'),
('forearm','styloid','노뼈의 엄지 쪽 끝이 붓돌기다'),
('styloid','carpals','붓돌기 바로 아래가 손목뼈다'),
('acromion','deltoid','봉우리에서 시작해 어깨를 덮는다'),
('humerus','deltoid','위팔뼈 바깥쪽 가운데에 붙는다'),
('humerus','triceps','위팔뼈 뒤쪽을 덮는 근육이다'),
('forearm','forearm_flexors','두 뼈의 앞쪽을 덮는 근육이다'),
('styloid','carpi_radialis','힘줄이 붓돌기 안쪽을 지난다'),
('carpals','thenar','엄지두덩근은 손목뼈에서 시작한다'),
('deltoid','axillary_nerve','근육 아래로 겨드랑신경이 돌아 들어온다'),
('triceps','radial_nerve','근육과 뼈 사이로 노신경이 감고 내려간다'),
('forearm_flexors','forearm_vessels','근육막 안이 부으면 혈관과 신경이 눌린다'),
('carpi_radialis','radial_artery','힘줄 바로 바깥쪽에서 노동맥이 뛴다'),
('thenar','carpal_tunnel','정중신경이 손목굴을 나와 이 근육을 움직인다'),
('axillary_nerve','radial_nerve','둘 다 팔신경얼기 뒤다발에서 갈라진다'),
('forearm_vessels','radial_artery','아래팔 동맥의 엄지 쪽 가지다'),
('radial_artery','carpal_tunnel','노동맥은 손목굴 밖으로, 정중신경은 안으로 지난다'),
],{'r1':['humerus','triceps','radial_nerve'],'r2':['acromion','deltoid','axillary_nerve'],'r3':['forearm','forearm_flexors','forearm_vessels'],
'r4':['styloid','carpi_radialis','radial_artery'],'r5':['carpals','thenar','carpal_tunnel']}),
'a':('lumbar',[
('lumbar','cva','열두째 갈비뼈가 척추와 만나는 자리다'),
('lumbar','asis','넷째 허리뼈 높이의 능선이 앞으로 와서 끝난다'),
('cva','ribs_lower','갈비뼈를 따라 앞으로 돌아 나온다'),
('ribs_lower','cartilage9','갈비뼈 앞쪽 끝은 연골로 이어진다'),
('ribs_lower','diaphragm','횡격막은 아래쪽 갈비뼈에 붙어 있다'),
('cartilage9','rectus','배곧은근 바깥 모서리가 이 연골을 지난다'),
('asis','abdominal_wall','배벽근육이 이 뼈에 붙는다'),
('cva','quadratus','허리네모근은 열두째 갈비뼈에 붙는다'),
('lumbar','psoas','허리뼈 옆에서 시작하는 근육이다'),
('rectus','abdominal_wall','배 앞은 배곧은근, 옆은 배벽근육이 감싼다'),
('diaphragm','liver','횡격막 오른쪽 바로 아래에 간이 있다'),
('diaphragm','spleen','횡격막 왼쪽 바로 아래에 지라가 있다'),
('rectus','gallbladder','바깥 모서리와 갈비연골이 만나는 곳 안쪽이다'),
('abdominal_wall','appendix','오른쪽 아랫배 벽 안쪽에 있다'),
('quadratus','kidneys','콩팥은 허리네모근 앞에 기대 있다'),
('psoas','kidneys','콩팥은 큰허리근 바깥쪽에 기대 있다'),
('psoas','pancreas','이자는 척추와 큰허리근 앞을 가로지른다'),
('psoas','appendix','염증이 닿으면 다리를 펼 때 아프다'),
('liver','gallbladder','쓸개는 간 아랫면에 붙어 있다'),
('gallbladder','pancreas','쓸개관과 이자관은 샘창자에서 만난다'),
('pancreas','spleen','이자 꼬리는 지라에 닿는다'),
],{'a1':['asis','abdominal_wall','appendix'],'a2':['cartilage9','rectus','gallbladder'],'a3':['ribs_lower','diaphragm','liver'],
'a4':['cva','quadratus','kidneys'],'a5':['lumbar','psoas','pancreas'],'a6':['ribs_lower','diaphragm','spleen']}),
'p':('hipbone',[
('hipbone','sacrum','골반뼈는 뒤에서 엉치뼈와 만난다'),
('hipbone','pubis','좌우 골반뼈는 앞에서 두덩뼈결합으로 만난다'),
('hipbone','asis','골반뼈 능선의 앞쪽 끝이다'),
('asis','trochanter','두 곳을 손으로 짚어 주사 자리를 잡는다'),
('asis','gluteus_medius','가시 뒤쪽 능선 아래에서 시작한다'),
('trochanter','gluteus_medius','중간볼기근은 큰돌기에 붙는다'),
('sacrum','gluteus_maximus','큰볼기근은 엉치뼈 뒤에서 시작한다'),
('hipbone','iliacus','골반뼈 안쪽 면을 채운 근육이다'),
('pubis','detrusor','방광은 두덩뼈 바로 뒤에 있다'),
('pubis','myometrium','자궁바닥 높이는 두덩뼈에서부터 잰다'),
('gluteus_medius','sciatic','자리를 안쪽 아래로 잘못 잡으면 신경에 닿는다'),
('gluteus_maximus','sciatic','궁둥신경은 큰볼기근 아래를 지난다'),
('gluteus_maximus','capillaries','엉치뼈 위는 근육이 얇아 피부 혈관이 바로 눌린다'),
('iliacus','pelvic_vessels','근육 안쪽을 따라 큰 혈관이 지난다'),
('detrusor','bladder','방광벽을 이루는 근육이다'),
('myometrium','uterus','자궁벽을 이루는 근육이다'),
('bladder','uterus','방광이 차면 자궁이 밀려 잘 줄어들지 못한다'),
('uterus','pelvic_vessels','자궁동맥은 골반 혈관에서 갈라져 온다'),
],{'p1':['trochanter','gluteus_medius','sciatic'],'p2':['pubis','detrusor','bladder'],'p3':['pubis','myometrium','uterus'],
'p4':['sacrum','gluteus_maximus','capillaries'],'p5':['hipbone','iliacus','pelvic_vessels']}),
'l':('femur',[
('femur_head','femur','머리와 목 아래로 몸통이 이어진다'),
('femur','tuberosity','무릎 아래 정강뼈 앞쪽이다'),
('tuberosity','tibia','정강뼈를 따라 내려간다'),
('fibula_head','tibia','종아리뼈 위쪽 끝이 머리다'),
('tibia','metatarsal','발목을 지나 발허리뼈로 간다'),
('femur_head','gluteus_medius','중간볼기근이 엉덩관절을 잡아 준다'),
('femur','quadriceps','넙다리뼈 앞을 덮는 근육이다'),
('tuberosity','quadriceps','이 근육의 힘줄이 거친면에 붙는다'),
('tibia','calf','뼈 뒤쪽을 채운 근육이다'),
('fibula_head','tibialis','머리 바로 앞에서 내려가는 근육이다'),
('metatarsal','foot_intrinsic','발허리뼈 사이를 채운 근육이다'),
('gluteus_medius','prosthesis','이 근육이 약하면 인공관절이 빠지기 쉽다'),
('quadriceps','marrow','근육에 싸인 뼈 속이 골수다'),
('quadriceps','femoral_nerve','넙다리신경이 이 근육을 움직인다'),
('calf','deep_veins','종아리 근육 사이로 깊은정맥이 지난다'),
('tibialis','fibular_nerve','온종아리신경의 가지가 이 근육을 움직인다'),
('foot_intrinsic','foot_nerves','가는 신경과 혈관이 근육 사이를 지난다'),
('marrow','deep_veins','지방도 혈전도 정맥을 타고 폐로 간다'),
('fibular_nerve','foot_nerves','신경이 발등까지 이어진다'),
],{'l1':['femur','quadriceps','marrow'],'l2':['femur_head','gluteus_medius','prosthesis'],'l3':['tibia','calf','deep_veins'],
'l4':['fibula_head','tibialis','fibular_nerve'],'l5':['tuberosity','quadriceps','femoral_nerve'],'l6':['metatarsal','foot_intrinsic','foot_nerves']}),
}
def snapped(k):
    "The point itself, or the nearest spot on its drawing."
    art,(x,y)=SPOTS[k][3:5]
    if not art: return [x,y]
    r=rects[art]; a=Image.open(ROOT+f'art_{art}.png').convert('RGBA').getchannel('A').resize((r[2]*4,r[3]*4)); px=a.load()
    i,j=min(((i,j) for i in range(a.width) for j in range(a.height) if px[i,j]>200),key=lambda p:(r[0]+p[0]/4-x)**2+(r[1]+p[1]/4-y)**2)
    p=(r[0]+i/4,r[1]+j/4)
    if abs(p[0]-x)+abs(p[1]-y)>.6: print('moved onto the drawing:',k,(x,y),'->',p); return list(p)
    return [x,y]
out=[]; at={k:snapped(k) for k in SPOTS}
for region,(start,links,routes) in REGIONS.items():
    near={frozenset(l[:2]) for l in links}; used=sorted({x for l in links for x in l[:2]},key=list(SPOTS).index)
    assert set(routes)=={i for i in items if items[i]['kind']=='chain' and items[i]['group']==region},region
    for item,route in routes.items():
        assert item in SPOTS[route[-1]][5],item                                  # ends where the symptom starts
        assert [SPOTS[r][0] for r in route]==[0,1,2],item
        assert all(frozenset(p) in near for p in zip(route,route[1:])),route      # every step is a way on the map
    for a,b,_ in links: assert abs(SPOTS[a][0]-SPOTS[b][0])<=1,(a,b)
    seen={start}
    while (more:={x for l in links for x in l[:2] if set(l[:2])&seen}-seen): seen|=more
    assert seen==set(used),set(used)-seen                                         # everything can be reached
    for k in used:
        assert all(i in routes for i in SPOTS[k][5]),k
        n=[(b if a==k else a) for a,b,_ in links if k in(a,b)]; d=lambda t:sum(SPOTS[m][0]-SPOTS[k][0]==t for m in n)
        rows=[d(0),d(1),d(-1),len(SPOTS[k][5])]
        if sum(map(bool,rows))>3 or max(rows)>3: print('too many moves:',region,k,rows)
    out.append(dict(region=region,start=start,spots=[dict(id=k,layer=SPOTS[k][0],name=SPOTS[k][1],nameEn=SPOTS[k][2],art=SPOTS[k][3],at=at[k],items=SPOTS[k][5]) for k in used],
     links=[dict(ends=[a,b],why=w) for a,b,w in links],routes=routes))
json.dump(out,open(ROOT+'maps.json','w'),ensure_ascii=False,indent=1)
print({m['region']:len(m['spots']) for m in out})
