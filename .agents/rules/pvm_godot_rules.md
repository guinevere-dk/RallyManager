---
description: 픽셀 발리볼 매니저(Pixel Volleyball Manager) Godot 4 프로젝트 아키텍처 및 코딩 절대 규칙
---

# Project Rules: Pixel Volleyball Manager (Godot 4)

이 워크스페이스의 모든 에이전트는 코드를 작성하거나 수정할 때 아래 규칙을 반드시 준수해야 합니다.

## 1. 기술 스택 및 엔진 표준
- **엔진:** Godot Engine 4.x (GDScript 사용, C# 사용 금지)
- **렌더러:** `Compatibility` (`gl_compatibility`) 모드 기준 작성 (2D 픽셀 퍼펙트 및 모바일/스팀 크로스플랫폼 최적화)
- **기준 해상도:** `640 x 360` (16:9 가로형 고정, Stretch Mode: `canvas_items`, Aspect: `expand`, Orientation: `landscape`, Texture Filter: `Nearest`)
- **타입 명시:** 모든 GDScript 변수, 매개변수, 반환값에는 정적 타입(Static Typing, 예: `var score: int = 0`)을 명시하여 런타임 오류를 방지합니다.

## 2. 아키텍처 계층 분리 (Strict Decoupling)
- **`core/` 순수 연산 계층 (`MatchEngine`, `RotationManager`, `SeasonSimulator`, `AiDirector`):**
  - 순수 연산 로직만 담당하며 반드시 `RefCounted`를 상속받습니다.
  - `core/` 순수 로직 스크립트에서는 절대 `Node`, `Control`, `Sprite2D` 등 UI/렌더링 노드를 직접 참조하지 않고, 오직 **시그널(Signal)**과 **데이터(Dictionary/Array)**만 반환합니다.
- **`core/` 엔진 브리지 노드 예외 (`DataManager`, `SaveManager`, `GameState`, `MatchDirector`):**
  - `DataManager`, `SaveManager`, `GameState`는 Autoload 전역 싱글톤을 위해 `Node`를 상속하며 UI 노드를 직접 참조하지 않습니다.
  - `MatchDirector`는 `MatchEngine`을 소유하고 배속 시간 제어와 터치라인 조언 시그널 발행을 담당하는 컨트롤러 `Node`로, UI 노드를 직접 참조하지 않고 시그널로만 통신합니다.
- **`ui/` 폴더 (`CourtRenderer`, `HeatmapDrawer`, `InputHandler`, `Views/`):**
  - `Node` 또는 `Control`을 상속받아 화면 연출, 코트 렌더링, 사용자 입력만 처리합니다.
- **`data/` 폴더 (`MasterData.json`):**
  - 모든 게임 밸런스 상수, 플레이북 조건, 이벤트 풀, 구단/시나리오/특성 데이터는 하드코딩하지 않고 `DataManager` Autoload 싱글톤을 통해 `MasterData.json`에서 읽어옵니다.

## 3. GDD v1.5 핵심 도메인 불변 규칙 (절대 위반 금지)
1. **복합 디버프 하한선:** 체력 저하와 '흔들림(멘탈 붕괴)' 패널티가 중첩되더라도 실효 스탯 배율은 최소 `0.72` 미만으로 떨어지지 않습니다 (`maxf(0.72, m_stam * m_ment)`).
2. **세트당 교체 한도:** 팀당 선수 교체는 세트당 최대 `6회`이며, 더블 스위치 왕복에는 총 `4회`(투입 2회 + 역교체 2회)가 소모됩니다. 더블 스위치 상태에서 잔여 교체가 `2회` 미만이면 역교체를 차단하고 경고를 표시하며, 새 세트 시작 시 교체 횟수와 더블 스위치 상태를 초기화합니다.
3. **리베로 교체 예외:** 후위(1, 5, 6번) 미들 블로커(MB)는 리베로와 자동 교체되지만, **1번 자리에서 본인 팀 서브 차례일 때는 교체하지 않습니다.**
4. **경제 및 로스터 소프트락 방어:** 구단 자금이 `0` 미만으로 떨어지면 구단주 긴급 지원(`+3,000만 원`)을 발동하며, 부상 결장 이벤트는 가용 로스터가 `8명 이상`일 때만 발생시킵니다.
5. **듀얼 채널 액션 콜아웃:** 각 진영의 말풍선은 `defense`(수비·리시브) 채널과 `offense`(토스·공격·블로킹) 채널을 분리하여 연속 동작 시 덮어쓰기를 방지합니다.

## 4. 작업 완료 후 검증 의무
- 스크립트를 생성하거나 수정한 후에는 터미널에서 `godot --headless --check-only` 및 자동화 테스트 스크립트를 실행하여 구문 오류(Parse Error)가 `0`건이고 핵심 도메인 규칙이 통과함을 확인한 뒤 보고합니다.

## 5. 빌드 위생 규칙 (Build Hygiene)
- 새 Android APK를 빌드하기 전에 `build/` 폴더의 이전 빌드 산출물(`*.apk`, `*.idsig`)을 먼저 삭제하고, 최신 빌드 1개만 남깁니다.
- 디스크 여유 공간이 부족하면(쓰기 실패) 작업을 멈추고 사용자에게 보고합니다.
