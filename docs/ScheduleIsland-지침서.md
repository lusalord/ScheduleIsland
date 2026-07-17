# Schedule Island — 개발 지침서

> 하루 시간표를 iPhone·iPad에서 동기화하고, iPhone Dynamic Island로 안내하는 앱
> 최종 갱신: 2026-07-16  
> 상태: MVP 스캐폴드 반영 (iOS + CloudKit)

---

## 1. 제품 한줄 정의

사용자가 정해 둔 **하루 시간표**를 **iPhone과 iPad에서 함께 편집**하고(iCloud 동기화), iPhone에서는 **Dynamic Island·잠금 화면 Live Activity**와 **로컬 알림**으로 시간대별 안내를 제공하는 앱.

앱 이름: **Schedule Island**

---

## 2. 플랫폼 역할


| 플랫폼 | 필수 기능 |
|--------|-----------|
| **iOS 17+** | 시간표 CRUD, 알림, Live Activity (DI + Lock Screen) |
| **동기화** | **SwiftData + CloudKit** (`iCloud.com.scheduleisland.app`) — App Group만으로는 기기 간 동기화 불가 |
| **App Group** | `group.com.scheduleisland.app` — **같은 기기** 앱↔위젯 보조 공유 |


### 2.1 핵심 결론


| 항목 | 내용 |
|------|------|
| Dynamic Island | **ActivityKit Live Activities** only (iOS) |
| DI 하드웨어 | iPhone 14 Pro+ / 그 외는 잠금 화면 LA |
| Live Activity 수명 | 대략 **최대 8시간** → 재시작 UX |
| 시간별 안내 | **UNUserNotificationCenter** 사전 예약 |
| iPhone↔iPad 동기화 | **SwiftData `cloudKitDatabase: .private(...)`** |
| Windows | 소스 작성만 가능, **빌드·실행은 Mac + Xcode** |


---

## 3. 시나리오

1. iPhone(또는 iPad)에서 평일 시간표 작성 → iCloud 동기화
2. iPhone에서 “Island 시작” → DI에 지금/다음/세그먼트/남은 시간 표시  
3. 각 블록 시작 시 로컬 알림  
4. iPad에서 과목 수정 → iPhone 데이터 갱신 → (앱 오픈 시) Live Activity sync

---

## 4. 확정 비주얼 (iOS Live Activity)

**톤:** 검정 Island + 흰 제목 + **골드 시각** + **다색 세그먼트** + 흰 needle  

| 영역 | 내용 |
|------|------|
| Leading | `지금` → 제목 → `10:10AM` (골드) |
| Trailing | `다음` → 제목 → 시각 (골드) |
| Center | 교시 Capsule 세그먼트 + needle |
| Bottom | `종료까지` + timerInterval + `남음` |
| compact | 짧은 제목 / 카운트다운 |
| Lock Screen | expanded와 동일 구조 |

---

## 5. 기술 스택


| 구분 | 선택 |
|------|------|
| UI | SwiftUI (iOS) |
| 저장/동기화 | SwiftData + CloudKit |
| DI | ActivityKit + Widget Extension (iOS only) |
| 알림 | UserNotifications |
| 프로젝트 생성 | XcodeGen (`project.yml`) |
| 최소 OS | iOS 17 |


---

## 6. 저장소 구조

```
ScheduleIsland/
├── project.yml
├── Config/                 # entitlements, Info.plist
├── ScheduleIsland/         # iOS App
│   ├── Models/             # DayPlanEntity, ScheduleBlockEntity
│   ├── Services/
│   └── Features/
├── ScheduleIslandShared/   # ScheduleEngine, palette, Live payload
├── ScheduleIslandWidget/   # Live Activity UI
├── docs/
└── README.md
```

**타깃**
- `ScheduleIsland` — iOS app + embed widget  
- `ScheduleIslandWidget` — iOS extension  

---

## 7. 데이터 모델

### SwiftData (CloudKit 동기화)

- `DayPlanEntity` — id, title, weekdayMask?, updatedAt, blocks  
- `ScheduleBlockEntity` — title, start/end hour·minute, colorToken, notify flags  

### 공유 스냅샷 (엔진·Activity)

- `DayPlanSnapshot` / `ScheduleBlockSnapshot`  
- `ScheduleLiveContentState` — Live Activity ContentState  

CloudKit 제약: 관계·유니크·옵셔널 규칙을 단순하게 유지. 스키마 변경 시 마이그레이션 주의.

---

## 8. 동기화 설계

1. `ModelConfiguration(..., cloudKitDatabase: .private("iCloud.com.scheduleisland.app"))`  
2. iPhone·iPad에서 동일 앱과 CloudKit 컨테이너 사용
3. 동일 Apple ID, iCloud Drive/CloudKit 사용 가능 상태  
4. 실패 시 `makeLocalFallback()` — 단일 기기만 동작  
5. Live Activity 상태는 CloudKit이 직접 갱신하지 않음 → iPhone 앱 포그라운드에서 `LiveActivityManager.sync`  

App Group은 **위젯/스냅샷 보조**용이지 크로스 디바이스 동기화가 아님.

---

## 9. Live Activity / 알림

지침 기존과 동일:
- 시작: `Activity.request` (iOS)  
- 갱신: 앱 활성 시 `update` + ContentState의 periodStart/End로 타이머 UI  
- 알림: 저장 시 pending 재등록, id prefix `schedule.{planId}.…`  
- 8시간·자정·권한 거부 엣지 처리  

## 10. MVP 체크리스트

- [x] 공유 모델 + ScheduleEngine  
- [x] SwiftData CloudKit 컨테이너 설정  
- [x] iOS 오늘·시간표·설정·온보딩 UI
- [x] 로컬 알림 스케줄러  
- [x] iOS Live Activity (레퍼런스 레이아웃)  
- [x] XcodeGen project.yml + entitlements + README  
- [ ] Mac에서 xcodegen → 서명 → 실기기 동기화 검증 (개발자 로컬)  
- [ ] TestFlight  

---

## 11. Mac에서 열기 (요약)

```bash
brew install xcodegen
cd /path/to/ScheduleIsland
xcodegen generate
open ScheduleIsland.xcodeproj
```

Signing에서 Team + iCloud(CloudKit) + App Groups 연결 후  
Scheme `ScheduleIsland` 실행.

상세: 저장소 `README.md`.

---

## 12. 비범위

- Android/웹  
- ActivityKit Push (v2)  
- EventKit 양방향  
- Windows 네이티브 빌드  
