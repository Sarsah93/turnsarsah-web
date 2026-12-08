# Gapday — Godot 4 버전 (구 Turnsarsah Tactics)

카드 족보 × 귀여운 3D 생물 오토배틀러. `tactics/`(웹 프로토타입)의 로직·모델을 Godot 4.7로 이식한 **본 개발 버전**입니다.
모바일 우선(Compatibility 렌더러 = OpenGL ES 3 / WebGL2), 이후 Steam.

## 실행
1. [Godot 4.7.x](https://godotengine.org/download) 표준판 설치 (C# 불필요)
2. Godot에서 `game/project.godot` 열기 → F5
   - 처음 열면 `i18n/strings.csv`가 자동 import되어 번역 파일이 생깁니다.
3. 명령줄 옵션 (`--` 뒤에):
   - `--lang=en|ko|ja|zh_CN|zh_TW` 언어 지정 (기본: OS 언어, 미지원이면 영어)
   - `--shot=1..10` 목업 장면 바로 열기 (아래 표)

## 조작
- 유닛 드래그: 보드 ↔ 벤치 이동, 상점 위에 놓으면 판매
- 유닛 탭: 정보 패널 / 전리품 선택 후 유닛 탭 = 장착
- 단축키: **D** 새로고침 · **F** 경험치 · **E** 선택 유닛 판매 · **Space** 전투 시작

## 목업 (docs/mockups)
| # | 장면 | 파일 |
|---|---|---|
| 1 | 타이틀 | `01_title_*.jpg` |
| 2 | 지도·모드 선택 | `02_map_*.jpg` |
| 3 | 준비 단계 | `03_planning_*.jpg` |
| 4 | 유닛 정보 + 시너지 툴팁 | `04_unit_info_traits_*.jpg` |
| 5 | 전투 시작(족보 발동) | `05_combat_start_hand_*.jpg` |
| 6 | 전투 중 | `06_combat_*.jpg` |
| 7 | 증강(은총) 선택 | `07_augment_*.jpg` |
| 8 | 군주(보스) 전투 | `08_boss_*.jpg` |
| 9 | 셔플 게이트(드래프트) | `09_draft_*.jpg` |
| 10 | 결과 | `10_result_*.jpg` |

다시 찍기 (Linux, xvfb 필요): `tools/snap.sh res://scenes/main.tscn out.png 1600 900 2.5 -- --shot=3 --lang=ko`

## 구조
```
scripts/
  data/defs.gd        (오토로드 Defs) 유닛 41종·시너지·족보·증강·아이템·경제·라운드·보스
  state/game.gd       (오토로드 Game) 게임 상태·액션·봇 AI·라운드 진행
  sim/                결정적 시뮬레이션: rng(mulberry32) · hex · poker · synergy · combat(20Hz)
  view/chibi.gd       절차적 치비 모델(파츠를 피벗별 1메시로 병합) + 툰 셰이더
  view/unit_view.gd   유닛 1체 연출(대기·돌진·피격·스킬·사망)
  view/world.gd       하늘·조명·카메라·섬·보드·동기화·전투 재생·드래그앤드롭·드래프트
  view/island.gd      섬과 지역 소품 / fx.gd 투사체·링·펑
  ui/                 style(테마·폰트) · hud · overlay(체력바·숫자) · screens(타이틀·지도·결과) · tex_cache(썸네일)
  dev/                gallery · portrait · shots(목업 프리셋) · snap(스크린샷)
i18n/strings.csv      번역 원본 (en, ko, ja, zh_CN, zh_TW)
tests/test_main.tscn  로직 테스트: godot --headless --path . res://tests/test_main.tscn
```

## 남은 일 (다음 단계)
- 일본어·중국어 전용 폰트 번들 (지금은 OS 글꼴로 대체 표시)
- 유닛 이름·스킬 설명의 일본어·중국어 번역
- 사운드, 설정 화면, 도감, 원정(스토리) 모드
- 안드로이드 export 프리셋 + 실기기 성능 측정
- 고스트 대전(온라인 1단계)
