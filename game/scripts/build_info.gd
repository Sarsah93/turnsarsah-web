# 빌드 표시: CI(웹 배포)가 내보내기 직전에 BUILD 를 커밋 번호로 바꿔 씁니다.
# 타이틀 오른쪽 아래 버전 옆에 보여서, 지금 열린 게임이 최신 배포인지 바로 알 수 있습니다.
class_name BuildInfo
extends RefCounted

const BUILD := "dev"
