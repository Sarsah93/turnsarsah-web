G="#f6c443"
def P(d,fill,ink=5.0,gold=2.4):
    return '<path d="%s" fill="%s" stroke="#3a2d4f" stroke-width="%s" stroke-linejoin="round" stroke-linecap="round"/><path d="%s" fill="%s" stroke="%s" stroke-width="%s" stroke-linejoin="round" stroke-linecap="round"/>'%(d,fill,ink,d,fill,G,gold)
def L(d,w=1.3):  # cloisonne inner gold line
    return '<path d="%s" fill="none" stroke="%s" stroke-width="%s" stroke-linecap="round" stroke-linejoin="round"/>'%(d,G,w)
def SH(d):
    return '<path d="%s" fill="none" stroke="#ffffff" stroke-width="1.6" stroke-linecap="round" opacity="0.8"/>'%d
B={}
BL=["M24 24 L24 6 C33.4 6 36.8 14.6 24 24 Z","M24 24 L42 24 C42 33.4 33.4 36.8 24 24 Z","M24 24 L24 42 C14.6 42 11.2 33.4 24 24 Z","M24 24 L6 24 C6 14.6 14.6 11.2 24 24 Z"]
B["meadow"]=P("M25 24 L26.6 43","none",5.4,2.6)+'<path d="%s" fill="#3a2d4f" stroke="#3a2d4f" stroke-width="5" stroke-linejoin="round"/>'%" ".join(BL)+"".join('<path d="%s" fill="%s" stroke="%s" stroke-width="2.4" stroke-linejoin="round"/>'%(d,c,G) for d,c in zip(BL,["#6cc04a","#b6ec9a","#6cc04a","#b6ec9a"]))+'<circle cx="24" cy="24" r="3" fill="%s" stroke="#3a2d4f" stroke-width="1.4"/>'%G+SH("M26.6 10.4 C28.4 11 29.6 12.4 29.8 14")
B["desert"]=P("M6.9 21.7 A2.6 2.6 0 1 0 12.1 21.7 A2.6 2.6 0 1 0 6.9 21.7 Z M12.6 14.4 A2.6 2.6 0 1 0 17.8 14.4 A2.6 2.6 0 1 0 12.6 14.4 Z M21.4 11.6 A2.6 2.6 0 1 0 26.6 11.6 A2.6 2.6 0 1 0 21.4 11.6 Z M30.2 14.4 A2.6 2.6 0 1 0 35.4 14.4 A2.6 2.6 0 1 0 30.2 14.4 Z M35.9 21.7 A2.6 2.6 0 1 0 41.1 21.7 A2.6 2.6 0 1 0 35.9 21.7 Z","#ffd35c",4.4,2.0)+P("M13.4 27 A10.6 10.6 0 1 1 34.6 27 A10.6 10.6 0 1 1 13.4 27 Z","#ff8a4a")+P("M5.6 38 C10.6 30.4 18.6 29 24.6 33 C29.6 29.6 37 30.2 42.4 38 C42.4 41.6 5.6 41.6 5.6 38 Z","#e8a83c")+L("M14 34.6 C17.4 33.4 20.4 33.6 22.6 34.8")+SH("M18.6 21.6 C19.6 20.2 21 19.4 22.6 19.2")
B["forest"]=P("M9 8 L18 18 M39 8 L30 18","none",5.4,2.6)+P("M8.6 18.6 V33.4 C8.6 41.6 39.4 41.6 39.4 33.4 V18.6 Z","#7f9f4c")+P("M24 12.6 C32.6 12.6 39.4 15.2 39.4 18.6 C39.4 22 32.6 24.6 24 24.6 C15.4 24.6 8.6 22 8.6 18.6 C8.6 15.2 15.4 12.6 24 12.6 Z","#fff6e0")+'<path d="M10 24.4 L15 34.6 L19.6 25.4 L24 36 L28.4 25.4 L33 34.6 L38 24.4" fill="none" stroke="#ef6f5e" stroke-width="2" stroke-linejoin="round" stroke-linecap="round"/>'+SH("M13.4 16.6 C16 15.4 19 14.8 22 14.6")
B["cave"]=P("M13 17 L18 23 V36.4 L13 40.4 L8 36.4 V23 Z","#e0b8ff")+P("M35 17 L40 23 V36.4 L35 40.4 L30 36.4 V23 Z","#e0b8ff")+P("M24 5 L31 13.6 V36 L24 42.6 L17 36 V13.6 Z","#a8f0ff")+L("M24 6.4 V41 M17.6 14 L24 19 L30.4 14")+SH("M20.4 18.6 V27")
B["swamp"]=P("M7 38.6 C12 35 36 35 41 38.6 C41 42.4 7 42.4 7 38.6 Z","#3fa8a6")+P("M24 36 C14 35.4 7.4 28.4 7.6 19.6 C15.4 20.6 21 26 24 36 Z","#ff9fc4")+P("M24 36 C34 35.4 40.6 28.4 40.4 19.6 C32.6 20.6 27 26 24 36 Z","#ff9fc4")+P("M24 7 C30.6 14 30.6 27.4 24 36 C17.4 27.4 17.4 14 24 7 Z","#ffd0e3")+L("M24 13 V30")+SH("M21.4 15 C20.8 17 20.6 19 20.8 21")
B["lava"]=P("M5.6 14.6 H34.6 Q41.4 14.6 42.6 19.6 Q36.6 22.4 31 22.4 L29 27.4 H19 L17 22.4 H9.4 Q5.6 19.4 5.6 14.6 Z","#ff8a5a")+P("M18 27.4 H30 V31.4 H34.6 V39.4 H13.4 V31.4 H18 Z","#9aa8c0")+P("M36.6 3.6 L37.8 7.4 L41.6 8.6 L37.8 9.8 L36.6 13.6 L35.4 9.8 L31.6 8.6 L35.4 7.4 Z","#ffb21e",3.6,1.8)+L("M9 18.6 H24")+SH("M8.4 17 H14")
B["joker"]=P("M24 5.6 C21 11 19.6 18.4 19.8 27.4 C16.8 20.4 11.6 15.6 4.6 14.4 C6.6 19 8.4 25.6 8.4 33.6 H24 Z","#a862ff")+P("M24 5.6 C27 11 28.4 18.4 28.2 27.4 C31.2 20.4 36.4 15.6 43.4 14.4 C41.4 19 39.6 25.6 39.6 33.6 H24 Z","#ff9fc4")+P("M7.4 33 H40.6 V40.4 H7.4 Z","#fff6e0")+'<circle cx="4.6" cy="13.4" r="2.8" fill="%s" stroke="#3a2d4f" stroke-width="1.6"/><circle cx="24" cy="4.6" r="2.8" fill="%s" stroke="#3a2d4f" stroke-width="1.6"/><circle cx="43.4" cy="13.4" r="2.8" fill="%s" stroke="#3a2d4f" stroke-width="1.6"/>'%(G,G,G)+SH("M21.6 12 C20.8 15 20.4 18 20.4 21")
B["legend"]=P("M24 4.6 L29.2 16.6 L42.2 17.8 L32.4 26.4 L35.4 39.4 L24 32.6 L12.6 39.4 L15.6 26.4 L5.8 17.8 L18.8 16.6 Z","#ffffff")+P("M24 13 L26.6 19.4 L33.2 20 L28.2 24.4 L29.8 31 L24 27.6 L18.2 31 L19.8 24.4 L14.8 20 L21.4 19.4 Z","#ffb8d8",3.6,1.8)+SH("M21.2 12 L19.8 15.4")
head='''# 진영 아이콘 시안 8 — 에나멜 핀 배지 (Enamel pin)
# 틀 없이 상징 모양 그대로 오려 낸 금속 핀: 금색 테두리(바깥 잉크) 안에 에나멜 색을 칸칸이 채우고 금선으로 나눈다.
# 진영마다 실루엣이 전부 달라 모양만으로 구별되고, 크게 쓰면 굿즈처럼 보인다. (tools/faction_gen/crest_08.py 로 생성)
extends RefCounted

const BODY := {
'''
out=head+''.join('\t"%s": \'%s\',\n'%(k,v) for k,v in B.items())+'}\n'
open(__import__('os').path.dirname(__file__)+'/../../scripts/ui/faction_drafts/crest_08.gd','w').write(out)
