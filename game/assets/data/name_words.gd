## 닉네임에 쓸 수 없는 말 (NameFilter가 씀)
## scripts/ 밖에 두는 이유: tools/font_subset.py가 scripts/**/*.gd 의 글자를 글꼴에 넣기 때문 (이 말들은 화면에 나올 일이 없다)
## SUB: 이름 어디에 들어 있어도 막음 (띄어쓰기·기호를 빼고, 숫자를 글자로 바꿔 본 뒤)
## WORD: 낱말 하나로 따로 있을 때만 막음 (class, peacock 처럼 멀쩡한 낱말 안에 들어가는 짧은 영어)
extends RefCounted

const SUB := [
	# 영어
	"fuck", "fuk", "fck", "phuck", "shit", "bitch", "cunt", "nigger", "nigga", "faggot", "whore", "slut",
	"rape", "retard", "porn", "penis", "vagina", "pussy", "asshole", "bastard", "hitler", "nazi", "wank",
	"twat", "dildo", "jizz", "boob", "motherf", "killyourself",
	# 한국어
	"씨발", "시발", "씨빨", "씨바", "시바새", "씹", "좆", "존나", "병신", "븅신", "빙신", "개새", "새끼", "지랄",
	"염병", "니미", "느금", "니애미", "니엄마", "엠창", "보지", "자지", "섹스", "창녀", "걸레", "한남충",
	"김치녀", "일베", "닥쳐", "꺼져", "뒤져", "디져", "죽어라",
	# 일본어
	"死ね", "しね", "シネ", "殺す", "ころす", "ちんこ", "ちんぽ", "まんこ", "うんこ", "くそ", "クソ", "ファック",
	"セックス", "レイプ", "売女", "ぶす", "ブス",
	# 중국어 (간체·번체)
	"操你", "肏", "草泥马", "草泥馬", "傻逼", "傻b", "煞笔", "牛逼", "妈的", "媽的", "他妈", "他媽", "你妈", "你媽",
	"婊", "贱人", "賤人", "鸡巴", "雞巴", "屄", "屌", "幹你", "去死", "强奸", "強姦",
]

const WORD := [
	"ass", "cock", "cum", "sex", "anal", "tits", "dick", "fag", "kys", "kkk", "jap", "chink", "spic",
]
