# Pixel Volleyball Manager — Phase 1 코어 엔진 구축 & 검증 Walkthrough

## 1. 작업 완료 요약

### 환경 & 문서 정리
- **Godot Engine 설치:** `winget`으로 **Godot Engine 4.7.2 (`godot_console.exe` / `godot.exe`)** 설치 및 글로벌 클래스 캐시(`.godot/global_script_class_cache.cfg`) 초기화 완료.
- **문서 정본 통합 (`docs/`):** Google Drive 원본 기준으로 [pixel_volleyball_manager_master_gdd_v1_5.md](file:///c:/Users/Guiny/Documents/PixelVolleyballManager/docs/pixel_volleyball_manager_master_gdd_v1_5.md), [engine_data_architecture_v1.md](file:///c:/Users/Guiny/Documents/PixelVolleyballManager/docs/engine_data_architecture_v1.md), [antigravity_dev_verification_guide.md](file:///c:/Users/Guiny/Documents/PixelVolleyballManager/docs/antigravity_dev_verification_guide.md)로 정리하고 루트 중복 파일을 삭제했습니다.
- **프로젝트 절대 규칙 등록:** [pvm_godot_rules.md](file:///c:/Users/Guiny/Documents/PixelVolleyballManager/.agents/rules/pvm_godot_rules.md)에 GDD v1.5 불변 규칙(복합 디버프 하한선 `0.72`, 세트당 교체 `6회` / 더블 스위치 왕복 `4회`, 리베로 1번 자리 MB 서브 차례 예외, `640x360` 가로형 고정, `Nearest` 필터, `Compatibility` 렌더러, `core/`와 `ui/` 엄격 분리)을 등록했습니다.

### 프로젝트 설정 & 1단계 코어 엔진 구현
- [project.godot](file:///c:/Users/Guiny/Documents/PixelVolleyballManager/project.godot): `640x360`, Stretch Mode `canvas_items`, Aspect `expand`, Landscape 고정(`orientation=0`), Texture Filter `Nearest`(`0`), Renderer `gl_compatibility`, `DataManager="*res://core/DataManager.gd"` Autoload 등록, 메인 씬 [main.tscn](file:///c:/Users/Guiny/Documents/PixelVolleyballManager/main.tscn) / [main.gd](file:///c:/Users/Guiny/Documents/PixelVolleyballManager/main.gd) 연결.
- [MasterData.json](file:///c:/Users/Guiny/Documents/PixelVolleyballManager/data/MasterData.json): 스키마 `v1.5.1` 기준 `engine_constants`, `playbooks`(4종), `traits`(5종), `events` 정의.
- [DataManager.gd](file:///c:/Users/Guiny/Documents/PixelVolleyballManager/core/DataManager.gd): 부팅 시 `MasterData.json` 캐싱 및 폴백 상수 지원하는 Autoload 싱글톤(`Node`).
- [RotationManager.gd](file:///c:/Users/Guiny/Documents/PixelVolleyballManager/core/RotationManager.gd): `RefCounted` 상속. 6인 시계 방향 로테이션, 후위 MB 리베로 자동 교체 및 **1번 자리 서브 차례 MB 유지 예외**, 추적 ID 기반의 안전한 더블 스위치(왕복 4회) 및 세트당 6회 한도 방어 구현.
- [MatchEngine.gd](file:///c:/Users/Guiny/Documents/PixelVolleyballManager/core/MatchEngine.gd): `RefCounted` 상속. 복합 디버프 하한선 `0.72` 보장, 5단계 랠리 상태 머신, 듀얼 채널 콜아웃(`defense` / `offense`), 플레이북·특성·작전타임 반영, 헤드리스 일괄 시뮬레이션 지원.
- [MatchDirector.gd](file:///c:/Users/Guiny/Documents/PixelVolleyballManager/core/MatchDirector.gd): `Node` 상속. `MatchEngine` 소유, 배속 제어(`0x / 1x / 2x / 3x`), 3연속 실점 및 더블 스위치 타이밍 터치라인 조언 시그널 발행, 데모 매치 구동기 포함.
- [sim_100_matches.gd](file:///c:/Users/Guiny/Documents/PixelVolleyballManager/tests/sim_100_matches.gd): 불변 규칙 단위 Assertion 및 동등 전력 100경기 헤드리스 밸런스·교체 한도 스트레스 테스트.

---

## 2. 검증 결과 (Godot 4.7.2 `--headless`)

### ① 구문 오류 검사 (`--headless --check-only`)
다음 6개 스크립트 전수 **Parse Error 0건** 통과 (Exit Code `0`):
- `res://core/DataManager.gd`
- `res://core/RotationManager.gd`
- `res://core/MatchEngine.gd`
- `res://core/MatchDirector.gd`
- `res://main.gd`
- `res://tests/sim_100_matches.gd`

### ② 불변 규칙 단위 검증 & 100경기 균형 전력 시뮬레이션 리포트 (`Seed: 20261128`)
- **단위 검증:** 복합 디버프 하한선 `0.72`, 리베로 MB 1번 자리 서브 차례 예외, 더블 스위치 왕복 4회 및 잔여 교체 부족 시 역교체 차단, 7회차 교체 차단 모두 `[PASS]`.
- **시뮬레이션 규모:** 100경기 (홈 52승 : 어웨이 48승), 총 410세트 (5세트 35회), 총 18,544랠리
- **평균 세트 접전 비율:**
  - 정규 세트(1~4세트, 375세트) 중 `25:20~25:23` 접전: **214세트 (57.1%)**
  - 정규 세트 듀스(`26:24` 이상): **60세트 (16.0%)**
  - 정규 세트 20점 이상 도달 접전 합계: **274/375세트 (73.1%)**
  - 5세트 접전(`15:12` 이상/듀스): **16/35세트 (45.7%)**
- **세트당 '흔들림(멘탈 붕괴)' 발동 빈도:**
  - 총 **293회 / 410세트** → **세트당 평균 0.715회**
- **교체 6회 한도 초과 버그:**
  - 세트당 최대 관측 교체 수: **6회** (더블 스위치 투입 1,635회 / 역교체 818회)
  - 의도적 6회 초과 교체 시도 **409건 전수 차단**
  - **한도 초과 버그: 0건**
