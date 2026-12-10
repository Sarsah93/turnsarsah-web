class_name Seasonal
extends RefCounted
## 오늘 날짜 → 계절과 기념일. 섬 바닥·소품, 타이틀 가운데 장식, 날리는 눈/꽃잎을 고른다.
## 촬영·확인용으로 --month=12 --day=24 처럼 덮어쓸 수 있다.
##  - christmas : 12월 둘째 주 월요일 ~ 12월 31일
##  - halloween : 10월 24일 ~ 31일
##  - valentine : 2월 7일 ~ 14일
##  - whiteday  : 3월 7일 ~ 14일

static var _cache := {}
## 원정 스테이지가 계절을 정해 줄 때(시즌 2 장): 그 판 동안 계절을 덮어쓰고 기념일 장식은 끈다
static var forced := ""

static func now() -> Dictionary:
	if _cache.is_empty():
		var d := Time.get_datetime_dict_from_system()
		var m: int = int(_cli("month")) if _cli("month") != "" else int(d.month)
		var day: int = int(_cli("day")) if _cli("day") != "" else int(d.day)
		_cache = {"season": season_of(m), "event": event_of(int(d.year), m, day), "month": m, "day": day}
	return _cache

static func season() -> String:
	return forced if forced != "" else now().season

static func event() -> String:
	return "" if forced != "" else now().event

## 겨울 땅(눈 덮인 바닥)
static func snowy() -> bool:
	return season() == "winter"

static func season_of(month: int) -> String:
	if month >= 3 and month <= 5: return "spring"
	if month >= 6 and month <= 8: return "summer"
	if month >= 9 and month <= 11: return "autumn"
	return "winter"

static func event_of(year: int, month: int, day: int) -> String:
	if month == 12 and day >= christmas_start(year):
		return "christmas"
	if month == 10 and day >= 24:
		return "halloween"
	if month == 2 and day >= 7 and day <= 14:
		return "valentine"
	if month == 3 and day >= 7 and day <= 14:
		return "whiteday"
	return ""

## 12월 둘째 주의 월요일(12월 8일이 든 주의 월요일) 날짜
static func christmas_start(year: int) -> int:
	var unix := Time.get_unix_time_from_datetime_dict({"year": year, "month": 12, "day": 8, "hour": 12, "minute": 0, "second": 0})
	var wd: int = int(Time.get_datetime_dict_from_unix_time(unix).weekday) # 0 = 일요일
	return 8 - (wd + 6) % 7

static func _cli(key: String) -> String:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--" + key + "="):
			return a.split("=", true, 1)[1]
	return ""
