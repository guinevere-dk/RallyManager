# RallyManager Google Play Console 내부 테스트 등록 가이드

실기기 APK 테스트와 Google Play Store 내부 테스트 트랙(`.aab` + 인앱 결제) 업로드를 위한 핵심 설정 정보입니다.

---

## 1. 빌드 산출물 & 서명 키스토어

| 항목 | 경로 / 값 | 비고 |
| --- | --- | --- |
| **실기기 테스트용 APK** | `build/RallyManager_debug.apk` | 스마트폰 직접 설치(사이드로딩) 후 게임 전반 검증 |
| **Play Console 업로드용 AAB** | `build/RallyManager_release.aab` | `targetSdk=36`, `minSdk=24`, `arm64-v8a`, Gradle + Play Billing v3.3.0 포함 |
| **앱 패키지명 (Application ID)** | `com.dksoft.rallymanager` | 변경 불가 (Play Console 등록 ID) |
| **업로드 서명 키스토어** | `C:\Users\Guiny\AppData\Roaming\Godot\keystores\rallymanager_upload.keystore` | 별칭: `rallymanager_upload` (별도 백업 필수, Git 제외) |
| **키스토어 접속 정보 파일** | `C:\Users\Guiny\AppData\Roaming\Godot\keystores\rallymanager_upload_info.txt` | 로컬 PC 전용 보관 (절대 외부 유출 금지) |

> **중요:** Google Play Billing 결제창은 Play Store에 앱과 인앱 상품이 등록되고, **Play Store(내부 테스트 링크)**에서 내려받은 서명 빌드에서만 실제 결제 시트가 동작합니다. `RallyManager_debug.apk`에서는 오프라인 테스트 모드로 동작해 막힘없이 시즌 2+ 진행을 점검할 수 있습니다.

---

## 2. Google Play Console 내부 테스트 등록 절차

### A. 앱 생성 및 기본 설정
1. [Google Play Console](https://play.google.com/console) → **앱 만들기**
2. 앱 이름: **`RallyManager`** / 기본 언어: **한국어(또는 영어)** / 앱 또는 게임: **게임** / 가격: **무료** (시즌 1 무료 체험 + 앱 내 일회성 잠금 해제)
3. **Play 앱 서명(Play App Signing)** 활성화 (Google이 관리하는 앱 서명 키 사용, 로컬 키스토어는 업로드 키로 사용)

### B. 인앱 상품 등록 (가장 중요)
1. 좌측 메뉴 **수익 창출 → 제품 → 인앱 상품(또는 일회성 제품)** 이동
2. **제품 만들기** 클릭:
   - **제품 ID (SKU):** `rally_manager_full` *(코드 상수 `PurchaseManager.FULL_SKU`와 100% 일치해야 함)*
   - **이름 (KR):** `RallyManager 정식판 영구 소장`
   - **이름 (EN):** `RallyManager Full Career Unlock`
   - **설명 (KR):** `시즌 1 무료 체험을 해제하고 무제한 시즌 커리어, 역순 신인 드래프트, 2군 육성, 통산 명예의 전당을 영구 소장합니다.`
   - **설명 (EN):** `Unlock unlimited seasons beyond Season 1, rookie drafts, reserve squad development, and lifetime Hall of Fame records.`
   - **기본 가격:** `₩9,900` / `$7.99` (국가별 자동 환산 적용)
3. 저장 후 상태를 반드시 **활성(Active)** 으로 변경

### C. 라이선스 테스터 등록 (무료 테스트 결제)
1. Play Console 메인(모든 앱 바깥) → **설정 → 라이선스 테스트**
2. 본인 및 테스터의 **Google 계정(Gmail)** 추가 후 라이선스 응답을 `RESPOND_NORMALLY`로 설정
   - 등록된 계정은 내부 테스트에서 실제 카드 청구 없이 테스트 카드로 결제·복원 시나리오를 무료로 검증할 수 있습니다.

### D. 내부 테스트 트랙에 AAB 업로드
1. 앱 메뉴 → **테스트 → 내부 테스트 → 새 버전 만들기**
2. **`build/RallyManager_release.aab`** 파일 업로드 (버전 코드 `5`, 버전 이름 `1.0.0`)
3. **테스터** 탭에서 내부 테스트 이메일 목록 선택·저장 후 **테스트 링크 복사**
4. 스마트폰에서 테스트 링크를 열어 **"테스터로 참여"** 수락 → Play Store 링크를 통해 앱 설치

---

## 3. 실기기 테스트 체크리스트

### 1단계: `RallyManager_debug.apk` 직접 설치 테스트 (즉시 가능)
- [ ] 무조건 가로 모드 고정 유지 (화면 회전 시 세로로 돌아가지 않는지 확인)
- [ ] 한글/영문 전환(`[설정]`) 및 본문 고딕 vs 제목 픽셀 폰트 가독성 확인
- [ ] 14라운드 정규리그 밸런스 체감 (신생 언더독 / 중위권 / 재건의 명가 난이도별 승패 흐름)
- [ ] 인게임 작전타임 · 1:1 교체 드로어(캐릭터 표시) · 히트맵 1줄 배너 확인
- [ ] 6장면 스포츠 신문 · 서서 하는 기자회견장 카메라 플래시 · 과월호 아카이브 확인
- [ ] 안드로이드 시스템 뒤로가기 버튼 동작 및 3슬롯 세이브/로드·앱 재실행 데이터 유지 확인
- [ ] 시즌 종료 후 `UnlockModal` 표시, 모달 배경 어두운 딤(Dimmer) 정상 커버 확인

### 2단계: Play Console 내부 테스트 설치 검증 (`.aab` 업로드 후)
- [ ] 시즌 1 종료 → 시즌 2 진입 시 `UnlockModal` 가격 표기가 Play Store 현지 통화(`₩9,900` 등)로 표시되는지 확인
- [ ] `[정식판 잠금 해제]` 터치 → Google Play 테스트 결제창 표시 및 테스트 결제 완료 후 즉시 시즌 2 드래프트 진입 확인
- [ ] 앱 삭제 후 재설치 → `[구매 복원]` 터치 시 `queryPurchases("inapp")`로 자동/수동 잠금 해제 복원 확인

---

## 4. 스토어 등록 문구 초안 (복사-붙여넣기용)

- **앱 이름:** `RallyManager`
- **간단한 설명 (KR, 80자 이내):**
  `남녀 프로배구 감독이 되어 구단을 이끄는 레트로 픽셀 배구 매니지먼트 게임!`
- **간단한 설명 (EN, 80자 이내):**
  `Retro pixel volleyball management sim—coach pro men's & women's clubs to glory!`
- **에셋 위치:**
  - 앱 아이콘 (512×512 PNG): `assets/icons/app_icon_512.png`
  - 그래픽 이미지 배너 참고용 스플래시 (1280×720): `assets/icons/splash_1280x720.png`
- **개인정보처리방침 (오프라인 게임 안내 예시):**
  `RallyManager는 별도의 회원가입, 외부 서버 전송 및 광고 추적을 사용하지 않는 오프라인 싱글플레이어 게임입니다. 세이브 데이터 및 구매 잠금 해제 상태는 사용자 기기 내부 저장소와 Google Play 결제 시스템에만 안전하게 보관됩니다.`
