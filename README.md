# Schedule Island

하루 시간표를 **iPhone과 iPad에서 편집·동기화**하고, iPhone에서는 **Dynamic Island / 잠금 화면 Live Activity**로 지금·다음 교시를 보여주는 앱입니다.

| 플랫폼 | 역할 |
|--------|------|
| **iOS 17+** | 시간표 CRUD, 로컬 알림, Live Activity (레퍼런스 디자인) |
| **동기화** | **SwiftData + CloudKit** (`iCloud.com.scheduleisland.app`) |

> Windows에서는 Xcode 빌드가 불가능합니다. 아래 단계는 **Mac**에서 진행하세요.

## 빠른 시작 (Mac)

### 1. 준비물
- macOS + Xcode 15+
- [Apple Developer](https://developer.apple.com) 계정
- 같은 **Apple ID**로 iPhone·iPad iCloud 로그인 (동기화 테스트용)

### 2. 프로젝트 생성

[XcodeGen](https://github.com/yonaskolb/XcodeGen) 권장:

```bash
brew install xcodegen
cd ~/Projects/ScheduleIsland   # 또는 이 저장소 경로
xcodegen generate
open ScheduleIsland.xcodeproj
```

XcodeGen 없이 수동으로도 가능합니다: File → New → Project → App (iOS) 후 이 폴더의 소스를 타깃에 추가하고 Widget Extension을 붙입니다. `project.yml`이 타깃·entitlement 기준입니다.

### 3. Signing & Capabilities

**앱 타깃** (`ScheduleIsland`):

1. Signing & Capabilities → Team 선택  
2. **iCloud** → CloudKit 체크 → 컨테이너 `iCloud.com.scheduleisland.app` 생성/선택  
3. **App Groups** → `group.com.scheduleisland.app`  
4. Bundle ID: `com.scheduleisland.app`

**iOS만:**
- Push Notifications (선택, 원격 Live Activity 갱신 시)
- Widget 타깃 `com.scheduleisland.app.widget`에도 App Group 동일 적용
- Info: `NSSupportsLiveActivities = YES` (이미 plist/설정에 포함)

`Config/*.entitlements` 파일의 컨테이너 ID가 Developer 포털·Xcode Capability와 **문자 단위로 일치**해야 합니다.

### 4. 실행

| Scheme | 기기 |
|--------|------|
| `ScheduleIsland` | iPhone (실기기 권장 — Dynamic Island는 14 Pro+) |

1. iPhone 또는 iPad에서 시간표 수정 → 저장
2. 다른 iOS 기기의 앱을 포그라운드로 가져와 동기화 확인 (네트워크·iCloud 계정 동일)
3. iPhone **오늘** 탭 → **Island 시작**

### 5. CloudKit 디버깅
- Mac: **CloudKit Console** (developer.apple.com) → 컨테이너 확인  
- 시뮬레이터는 iCloud 로그인이 불안정할 수 있음 → **실기기 두 대** 권장  
- 서명/컨테이너 오류 시 앱은 **로컬 SwiftData 폴백**으로 기동하지만 기기 간 동기화는 되지 않습니다

## 폴더 구조

```
ScheduleIsland/
├── project.yml                 # XcodeGen
├── Config/                     # entitlements, Info.plist
├── ScheduleIsland/             # iOS 앱 UI
│   ├── Models/                 # SwiftData + CloudKit
│   ├── Services/               # 알림, Live Activity
│   └── Features/
├── ScheduleIslandShared/       # 엔진·팔레트·Activity payload
├── ScheduleIslandWidget/       # iOS Live Activity only
├── docs/ScheduleIsland-지침서.md
└── README.md
```

## 디자인 (iOS Live Activity)

레퍼런스 고정:
- `지금` / `다음` + 골드 시각
- 다색 교시 세그먼트 + 흰 needle
- `종료까지 … 남음` (timerInterval)

## 라이선스 / 계정

개인 프로젝트용 스캐폴드입니다. Bundle ID·Team·컨테이너는 본인 Developer 계정에 맞게 바꾸세요.
