# RallyManager Git 커밋·푸시 및 Google Play 내부 테스트 업로드 가이드

이 문서는 **RallyManager (`com.dksoft.rallymanager`)**의 **GitHub 커밋·푸시** 절차와 Android 릴리스 AAB(`.aab`) 빌드 → Google Play Console **내부 테스트(`internal`) 트랙** API 업로드 전체 절차를 정리한 가이드입니다.

---

## 1. 사전 요구 사항 및 로컬 자격 증명

> [!CAUTION]
> **보안 주의:** 아래 키스토어 정보와 서비스 계정 JSON 파일은 개인키/비밀번호가 포함된 민감 자산입니다. **절대로 Git 저장소(`PixelVolleyballManager`)에 복사하거나 커밋하지 마세요.**

### 필수 도구
- **Git CLI (중요 — 기본 PATH 미등록):** `C:\Program Files\flutter\bin\mingit\cmd\git.exe`
- **Godot Engine 4.x (콘솔 CLI):** `%LOCALAPPDATA%\Microsoft\WinGet\Links\godot_console.exe`
- **Python 3 + Google API 라이브러리:**
  ```powershell
  pip install google-api-python-client google-auth
  ```
- **Android SDK & Gradle:** Godot Android Export Templates 및 `targetSdk = 36` SDK 설치 완료 상태

### 로컬 자격 증명 파일 경로 (PC 전용)
| 항목 | 경로 | 용도 |
| :--- | :--- | :--- |
| **업로드 서명 키스토어** | `C:\Users\Guiny\AppData\Roaming\Godot\keystores\rallymanager_upload.keystore` | Release AAB 서명 (`alias: rallymanager_upload`) |
| **키스토어 정보 파일** | `C:\Users\Guiny\AppData\Roaming\Godot\keystores\rallymanager_upload_info.txt` | `keystore_path`, `alias`, `password` 보관 |
| **Play API 서비스 계정** | `C:\Users\Guiny\Documents\Codex\private-signing\just-speak-play\verory-play-release-uploader.json` | `androidpublisher` v3 인증 (`verory-play-release-uploader@verory.iam.gserviceaccount.com`) |

---

## 2. 버전 올리기 (Version Bump)

Play Console은 **이미 업로드된 `versionCode`의 재사용을 허용하지 않으므로**, 매 업로드마다 반드시 버전을 올립니다.

1. **`export_presets.cfg`** 수정 (`[preset.0.options]` 및 `[preset.1.options]` 모두 동기화):
   - `version/code=<이전값 + 1>` (예: `19`)
   - `version/name="<새 버전>"` (예: `"1.1.18"`)
2. **게임 내 표시 버전**이 있는 경우 함께 수정 후 문법 검사(`--check-only`) 수행.

---

## 3. 릴리스 AAB 빌드 (`build/RallyManager_release.aab`)

`export_presets.cfg`에는 서명 비밀번호를 저장하지 않고, 빌드 시점에 **환경변수**로 주입해 헤드리스 빌드를 실행합니다.

```powershell
# 1) 이전 빌드 산출물 정리
Remove-Item "build\RallyManager_release.aab", "build\RallyManager_debug.apk", "build\RallyManager_debug.apk.idsig" -ErrorAction SilentlyContinue

# 2) 로컬 키스토어 정보를 환경변수로 로드 (콘솔에 비밀번호 출력 금지)
$kv = @{}
Get-Content "C:\Users\Guiny\AppData\Roaming\Godot\keystores\rallymanager_upload_info.txt" | ForEach-Object {
    if ($_ -match '^([^=]+)=(.*)$') { $kv[$matches[1].Trim()] = $matches[2].Trim() }
}
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PATH = $kv["keystore_path"]
$env:GODOT_ANDROID_KEYSTORE_RELEASE_USER = $kv["alias"]
$env:GODOT_ANDROID_KEYSTORE_RELEASE_PASSWORD = $kv["password"]

# 3) Godot 헤드리스 AAB 빌드
$godot = "$env:LOCALAPPDATA\Microsoft\WinGet\Links\godot_console.exe"
& $godot --headless --path . --export-release "Android (Release AAB)" "build/RallyManager_release.aab"

# 4) 산출물 확인 (~40MB 전후)
Get-Item "build\RallyManager_release.aab" | Select-Object Name, Length, LastWriteTime
```

> [!TIP]
> **Windows Gradle 데몬 대기 참고:** 빌드 로그에 `[ DONE ] export`가 찍히고 `build\RallyManager_release.aab` 파일이 생성되었는데도 터미널이 반환되지 않는 경우가 있습니다(Gradle 데몬이 stdout 파이프를 물고 있는 현상). 이 경우 파일 타임스탬프와 크기(~40MB)가 갱신되었다면 빌드가 완료된 것이므로 다음 업로드 단계로 진행해도 무방합니다.

---

## 4. Google Play Console `internal` 트랙 업로드 (`androidpublisher` v3)

Google Play Developer API 4단계(`edits.insert` → `edits.bundles.upload` → `edits.tracks.update` → `edits.commit`)로 `.aab`를 내부 테스트 트랙에 배포합니다.

```python
import json
import sys
from google.oauth2 import service_account
from googleapiclient.discovery import build
from googleapiclient.errors import HttpError
from googleapiclient.http import MediaFileUpload

KEY_FILE = r"C:\Users\Guiny\Documents\Codex\private-signing\just-speak-play\verory-play-release-uploader.json"
PACKAGE_NAME = "com.dksoft.rallymanager"
AAB_PATH = r"build\RallyManager_release.aab"
TRACK = "internal"  # 내부 테스트: "internal", 프로덕션: "production"
VERSION_NAME = "1.1.18"
RELEASE_NOTES_KO = f"v{VERSION_NAME} 내부 테스트 업데이트"

creds = service_account.Credentials.from_service_account_file(
    KEY_FILE,
    scopes=["https://www.googleapis.com/auth/androidpublisher"],
)
service = build("androidpublisher", "v3", credentials=creds)

# 1. 편집 세션 생성
edit = service.edits().insert(packageName=PACKAGE_NAME, body={}).execute()
edit_id = edit["id"]

# 2. AAB 업로드
media = MediaFileUpload(AAB_PATH, mimetype="application/octet-stream", resumable=True)
bundle = service.edits().bundles().upload(
    packageName=PACKAGE_NAME,
    editId=edit_id,
    media_body=media,
).execute()
version_code = str(bundle["versionCode"])

# 3. 트랙 할당 및 4. 커밋 (초기 앱 상태에서는 draft 폴백)
def update_and_commit(status_val: str):
    service.edits().tracks().update(
        packageName=PACKAGE_NAME,
        editId=edit_id,
        track=TRACK,
        body={
            "track": TRACK,
            "releases": [{
                "name": f"{VERSION_NAME} ({version_code})",
                "versionCodes": [version_code],
                "status": status_val,
                "releaseNotes": [{"language": "ko-KR", "text": RELEASE_NOTES_KO}],
            }],
        },
    ).execute()
    return service.edits().commit(packageName=PACKAGE_NAME, editId=edit_id).execute()

try:
    result = update_and_commit("completed")
except HttpError as he:
    err_txt = he.content.decode("utf-8", errors="ignore") if he.content else str(he)
    if "draft" in err_txt.lower():
        result = update_and_commit("draft")
    else:
        raise

print(f"COMMITTED versionCode={version_code} result={json.dumps(result)}")
```

---

## 5. GitHub 커밋 & 푸시 가이드 (`origin/main`)

> [!IMPORTANT]
> **이 PC에서는 기본 PowerShell `PATH`에 `git`이 없습니다.** `git`만 입력하면 `CommandNotFoundException`이 발생하므로 반드시 전체 경로(`C:\Program Files\flutter\bin\mingit\cmd\git.exe`)로 실행하세요.

### 저장소 정보
- **원격 저장소(`origin`):** `https://github.com/guinevere-dk/RallyManager.git`
- **기본 브랜치:** `main`

### 표준 커밋·푸시 명령 (PowerShell)
```powershell
$git = "C:\Program Files\flutter\bin\mingit\cmd\git.exe"

# 1) 현재 변경 상태 확인 (추적되지 않은 *.uid 파일이나 임시 파일 확인)
& $git status -s

# 2) 수정/추가한 대상 파일만 명시적으로 스테이징 (git add -A 사용 금지!)
& $git add export_presets.cfg ui/Views/TitleView.gd docs/google_play_internal_upload_guide.md

# 3) 커밋 및 원격 main 브랜치 푸시
& $git commit -m "chore(release): bump version to v1.1.18 (vc19)"
& $git push origin main

# 4) 최신 커밋 해시 확인
& $git rev-parse --short HEAD
```

### 커밋 전 필수 체크리스트
- **커밋 가능:** `core/`, `ui/`, `tests/`, `docs/`, `data/`, `assets/`, `export_presets.cfg`, `project.godot`
- **절대 커밋 금지:**
  - `build/`, `*.aab`, `*.apk`, `*.idsig`, `*.keystore`, `*.jks`
  - `rallymanager_upload_info.txt`, `verory-play-release-uploader.json` 등 인증·키스토어 파일
  - Godot가 자동 생성한 미추적 `*.gd.uid` 임시 파일 (`git add -A` 대신 대상 파일만 지정해 방지)
- Play Console 초기 세팅(인앱 상품 `rally_manager_full` 및 라이선스 테스터 등록)은 [play_console_internal_test_guide.md](play_console_internal_test_guide.md)를 참고하세요.

---

## 6. 자주 발생하는 오류 해결 (Troubleshooting)

| 증상 / 오류 | 원인 | 해결 방법 |
| :--- | :--- | :--- |
| `'git' 용어가 cmdlet, 함수... 이름으로 인식되지 않습니다` | 기본 `PATH`에 Git 미포함 | `$git = "C:\Program Files\flutter\bin\mingit\cmd\git.exe"` 지정 후 `& $git ...` 실행 |
| `! [rejected] main -> main (non-fast-forward)` | 원격 `origin/main`에 새 커밋 존재 | `& $git pull --rebase origin main` 후 다시 `& $git push origin main` |
| `코드 서명: 릴리스 키스토어를 찾을 수 없어...` | `GODOT_ANDROID_KEYSTORE_RELEASE_*` 환경변수 미설정 | 3단계의 환경변수 로드 블록을 먼저 실행한 뒤 `--export-release` 실행 |
| `HTTP 403` (권한 부족) | 서비스 계정에 앱 접근 권한 없음 | Play Console → **사용자 및 권한** → 서비스 계정에 `com.dksoft.rallymanager` 출시 권한 부여 |
| `APK/Bundle versionCode has already been used` | 이미 업로드된 `versionCode`와 중복 | `export_presets.cfg`의 `version/code`를 +1 올린 뒤 AAB 재빌드 |
| `Only releases with status draft may be created on a draft app` | Play Console에서 앱이 아직 초안(Draft) 상태 | 트랙 `status`를 `"draft"`로 지정해 업로드 후 콘솔에서 검토/출시 |
