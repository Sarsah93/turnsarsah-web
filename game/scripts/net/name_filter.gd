## 닉네임 비속어 거르기. 클라이언트(이름 입력)와 서버(c_hello) 둘 다 같은 판단을 쓴다.
class_name NameFilter
extends RefCounted

const WORDS := preload("res://assets/data/name_words.gd")
const LEET := {"0": "o", "1": "i", "3": "e", "4": "a", "5": "s", "7": "t", "8": "b", "9": "g"}

## 쓸 수 없는 이름이면 true (clean_name을 거친 이름을 넣는다)
static func bad(name: String) -> bool:
	var low := name.to_lower()
	var squashed := ""
	var tokens: Array = []
	var tok := ""
	for i in low.length():
		var ch := low[i]
		if ch in [" ", "_", "-", "."]:
			if tok != "": tokens.append(tok)
			tok = ""
			continue
		ch = LEET.get(ch, ch)
		squashed += ch
		tok += ch
	if tok != "": tokens.append(tok)
	for w in WORDS.SUB:
		if squashed.contains(w):
			return true
	for w in WORDS.WORD:
		if w in tokens or squashed == w:
			return true
	return false

## 거른 뒤 쓸 이름: 나쁜 이름이면 임시 이름으로 바꾼다
static func safe(name: String, fallback: String) -> String:
	return fallback if bad(name) else name
