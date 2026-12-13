# RallyManager 출시 준비 완료 체크리스트 (M0 ~ M5)

## 1. 구현 완료 마일스톤 요약
- **M0 (기본 신뢰감):** 설명 가능한 히트맵 1줄 전략 배너(`ui/HeatmapDrawer.gd`), 세트 간 인터미션 전술 팁(`ui/Views/MatchView.gd`).
- **M1 (코어 스포츠 완결성):** 박스스코어 & MVP 탭(`ui/Views/PostMatchView.gd`), 4팀 스텝래더 플레이오프 + 시즌 결산(MVP · 베스트7 · 구단주 목표 평가 · 명예의 전당 등재, `ui/Views/SeasonEndView.gd`).
- **M1.5 (타이포그래피):** PretendardJP 번들 + 9개 시맨틱 폰트 토큰(`ui/ThemePreset.gd`), 수치 `tnum=1` 고정폭 정렬.
- **M2 & M2-Polish (살아 있는 리그 서사):** 6장면 스포츠 신문·기자회견장·아카이브(`core/NewsService.gd`, `ui/NewspaperModal.gd`), 신문지/잉크 괘선, SD 보도사진, 스폰서 백보드+플래시 기자회견장 애니메이션, 과월호 2패널 스크랩북, 경기 종료 리포트 신문 스크랩 카드.
- **M3 (세이브·설정·안정성):** 3슬롯 세이브/로드·삭제(`ui/SaveSlotModal.gd`), 환경 설정(`ui/SettingsModal.gd`), 감독 빠른 가이드(`[?]` `ui/GuideModal.gd`), 통산 명예의 전당(`ui/HallOfFameModal.gd`), 안드로이드 뒤로가기(`GameState._notification`).
- **M4 (오디오·현지화·수익화):** 16비트 프로시저럴 BGM(`menu`/`match`) + 환호 SFX(`ui/SoundManager.gd`), KR/EN 다국어(`core/LocaleManager.gd`), 시즌 1 무료 체험 후 정식판 잠금 해제 게이트(`core/PurchaseManager.gd`, `ui/UnlockModal.gd`).
- **M5 (브랜딩 & 빌드 프리셋):** `RallyManager` 타이틀, 픽셀아트 아이콘(`assets/icons/app_icon_512.png`) · 스플래시(`assets/icons/splash_1280x720.png`), `Android (Debug APK)` / `Android (Release AAB, target_sdk=35)` / `Windows Desktop` 익스포트 프리셋(`export_presets.cfg`).

## 2. 실제 스토어 업로드 전 남은 수동 설정 2가지
1. **Google Play Release Keystore 지정:** `export_presets.cfg` `[preset.1.options]`에 본인의 릴리스 `.keystore` 경로·alias·비밀번호를 입력한 뒤 AAB 빌드(`godot --headless --export-release "Android (Release AAB)"`).
2. **인앱 결제 플러그인 연결:** `core/PurchaseManager.gd`의 `purchase_full_version()` / `restore_purchases()` 주석 지점에 Google Play Billing Android 플러그인 또는 Steamworks C++/GDExtension 콜백을 연결합니다(현재는 로컬 `user://purchase_state.json` 오프라인 영구 잠금 해제 및 테스트 게이트까지 구현 완료).
