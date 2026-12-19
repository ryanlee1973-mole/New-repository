# 📱 황금 두더지 — 구글플레이 출시 가이드 (초보자용 단계별)

이 문서는 GitHub Pages의 웹 게임(`index.html`)을 그대로 둔 채, **Capacitor**로 안드로이드 앱을 만들어 **Google AdMob 광고**를 붙이고 **구글플레이 비공개 테스트(12명 · 14일)**를 거쳐 정식 출시할 때까지의 순서를 정리한 것입니다.

> ⚠️ 이 문서의 명령은 **내 PC(Windows/macOS)** 에서 실행합니다. Pickle/깃허브는 웹 파일과 설정 파일을 준비해 둔 상태이고, 실제 빌드(Android SDK)와 구글플레이 콘솔 작업은 내 계정으로 직접 하게 됩니다.
> 금액·정책·화면 이름은 시점에 따라 바뀔 수 있으니, 결제·제출 직전에 Play Console에 표시되는 최신 안내를 한 번 더 확인하세요.

---

## 0. 출시 전에 준비할 것 (체크리스트)

| 준비물 | 설명 |
| --- | --- |
| Google Play Console 개발자 계정 | 최초 등록 1회 **25달러**. 개인 계정은 2023-11-13 이후 생성 시 **비공개 테스트 12명 · 14일** 요건이 있습니다(아래 7장). |
| Google AdMob 계정 | 구글 계정으로 무료 가입. 앱 등록 후 **앱 ID · 보상형 단위 ID · 전면 단위 ID** 발급. |
| Android Studio (최신) | 안드로이드 SDK·에뮬레이터·서명 도구가 들어 있습니다. 최신 버전에 포함된 JDK를 그대로 쓰면 됩니다. |
| Node.js 22 LTS 이상 | Capacitor 9가 요구합니다. `node -v` 로 확인. |
| GitHub 저장소 | `https://github.com/ryanlee1973-mole/New-repository` (이 저장소 루트가 곧 웹 게임 + 안드로이드 패키징 설정) |
| 개인정보처리방침 URL | 이미 공개되어 있습니다 → **https://ryanlee1973-mole.github.io/New-repository/privacy.html** |

---

## 1. 파일 구조 — 무엇을 건드리고 무엇을 건드리지 않는가

```
New-repository/
├─ index.html            ← 게임 본체 (웹·앱 공용, GitHub Pages 그대로 서빙)
├─ privacy.html          ← 개인정보처리방침 (Play Console 에 URL 등록)
├─ title-bg.jpg, sprite-*.png, bgm-*.mp3   ← 게임 리소스 (루트 유지)
├─ package.json          ← Capacitor · AdMob 패키지 + npm 스크립트
├─ capacitor.config.json ← 앱 ID(com.ryanlee1973.goldenmole) · 앱 이름 · webDir("www")
├─ scripts/prepare-web.mjs ← 루트 정적 파일 → www/ 복사 (웹 배포에는 영향 없음)
├─ PLAY_STORE_GUIDE.md   ← 이 문서
└─ (빌드 시 생성, .gitignore 처리) node_modules/ · www/ · android/
```

- **GitHub Pages는 지금처럼 저장소 루트(`index.html`)를 서빙합니다.** `www/`·`android/`는 `.gitignore`에 넣어 두었으므로 웹 게임 배포가 깨지지 않습니다.
- `npm run web:prepare` 를 실행하면 `index.html`, `privacy.html`, `title-bg.jpg`, `sprite-*.png`, `bgm-*.mp3` 만 `www/`로 복사됩니다.

---

## 2. AdMob 설정 — 앱 ID와 광고 단위 ID

### 2-1. AdMob에서 발급받기

1. [admob.google.com](https://admob.google.com) 접속 → **앱 → 앱 추가**.
2. 플랫폼 **Android**, 앱 이름 **황금 두더지** 입력. (앱을 아직 Play 스토어에 올리지 않았으면 "아니요"를 선택해도 됩니다.)
3. 앱 설정에서 **앱 ID** 확인: `ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY` (물결표 `~` 가 들어간 값).
4. **광고 단위 추가** 로 아래 두 개를 만듭니다.
   - **보상형 광고** → 단위 ID 예: `ca-app-pub-XXXXXXXXXXXXXXXX/1111111111`
   - **전면 광고** → 단위 ID 예: `ca-app-pub-XXXXXXXXXXXXXXXX/2222222222`

### 2-2. 광고 단위 ID를 넣는 곳 — `index.html` 상단

`index.html` 의 `<script>` 첫 블록에 있습니다. 지금은 **Google 공식 테스트 ID**가 들어 있으므로, 발급받은 실제 ID로 바꾸고 `testMode`를 `false`로 바꿉니다.

```html
<script>
  /* ===== 상용화 설정 — 출시 전 여기만 수정하면 됩니다 ===== */
  window.ADMOB_CONFIG = {
    rewarded: 'ca-app-pub-XXXXXXXXXXXXXXXX/1111111111',     // ← 내 보상형 단위 ID
    interstitial: 'ca-app-pub-XXXXXXXXXXXXXXXX/2222222222',  // ← 내 전면 단위 ID
    testMode: false                                          // ← 출시 시 false (출시 전까지는 true 로 테스트 광고 확인)
  };
  window.RANKING_CONFIG = { ... };
</script>
```

> 💡 `testMode: true` 동안에는 내 실제 단위 ID를 넣어도 AdMob이 **테스트 광고**를 내려줍니다. 출시 빌드에서 `false`로 바꾸지 않으면 광고 수익이 집계되지 않으니 주의하세요. (웹 브라우저에서는 `ADMOB_CONFIG`와 상관없이 항상 2.5초 테스트 시뮬레이터가 뜹니다.)

### 2-3. AdMob 앱 ID를 넣는 곳 — `AndroidManifest.xml`

`npx cap add android` 로 `android/` 폴더를 만든 뒤, 아래 파일을 엽니다.

```
android/app/src/main/AndroidManifest.xml
```

`<application ...>` 태그 **안**에 아래 `<meta-data>` 를 추가합니다(앱 ID는 `~` 가 들어간 값!):

```xml
<meta-data
    android:name="com.google.android.gms.ads.APPLICATION_ID"
    android:value="ca-app-pub-XXXXXXXXXXXXXXXX~YYYYYYYYYY" />
```

기본 스캐폴드에는 Google 공식 **테스트 앱 ID** `ca-app-pub-3940256099942544~3347511713` 를 넣어 두어도 안전합니다(그동안 테스트 광고만 표시). 출시 직전에 실제 앱 ID로 교체하세요.

### 2-4. 광고가 붙는 위치 (이미 게임에 심어 둔 것)

| 광고 | 트리거 | 보상/동작 | 제한 |
| --- | --- | --- | --- |
| 📺 보상형 | 로비 하트 `+` 버튼, 하트 0개일 때 하트 모달의 `📺 광고 보고 ♥ +1 충전` | 하트 +1 (최대 5개) | 하트가 가득 차면 광고 안 뜸 |
| 📺 보상형 | 실패(시간 종료 · 게임 오버) 결과 화면 `📺 광고 보고 +15초 이어하기` | 남은 시간 +15초(시간 종료면 15초), 방해꾼 초기화 + 1.2초 유예, 실패 기록 되돌림 | **스테이지당 1회** |
| 📺 보상형 | 클리어 결과 화면 `📺 광고 보고 점수 2배` | 이번 판 점수 ×2 → 별·최고 점수·주간 점수 재계산 | **클리어당 1회** |
| 📺 전면 | 누적 클리어 **3회마다**(`totalClears % 3 === 0`) 결과 화면 진입 시 | 결과 화면이 뜬 0.45초 뒤 표시 (웹은 스킵 가능 프리뷰 1.6초) | 클리어 시에만 |

- 광고 어댑터는 `index.html` 의 `AdBridge` 입니다.
  - `window.AdMobBridge.showRewarded({ placement, adUnitId })` 가 있으면 → 그 브리지를 호출(직접 만든 네이티브 브리지용, 결과는 `true` 또는 `{ rewarded: true }`).
  - `window.Capacitor.Plugins.AdMob` 이 있으면 → `@capacitor-community/admob` 의 `prepareRewardVideoAd` / `showRewardVideoAd`, `prepareInterstitial` / `showInterstitial` 을 호출.
  - 그 외(일반 웹 브라우저) → **2.5초 카운트다운 광고 모달**을 띄우고 실제 보상을 지급.
  - 네이티브 호출이 실패해도 웹 시뮬레이터로 대체되어 게임이 멈추지 않습니다.

---

## 3. Capacitor로 안드로이드 프로젝트 만들기 (내 PC에서 1회)

터미널(Windows는 PowerShell)을 열고 저장소 폴더로 이동한 뒤 실행합니다.

```bash
cd New-repository

# 1) 패키지 설치 (package.json 에 Capacitor 9 + AdMob 플러그인)
npm install

# 2) www/ 복사 + android/ 네이티브 프로젝트 생성 (최초 1회)
npm run android:add
```

- `npm run android:add` 는 `scripts/prepare-web.mjs` 로 `www/` 를 만들고 `npx cap add android` 를 실행합니다.
- 생성된 `android/` 는 `.gitignore`에 있어 커밋되지 않습니다(필요하면 다시 `npm run android:add`).

### 3-1. AndroidManifest에 AdMob 앱 ID 넣기

2-3장에서 안내한 `android/app/src/main/AndroidManifest.xml`의 `<application>` 안에 `<meta-data>` 를 추가합니다.

### 3-2. 앱 이름·아이콘·버전

- **앱 이름**: `capacitor.config.json` 의 `appName`("황금 두더지")이 `android/app/src/main/res/values/strings.xml` 의 `app_name`으로 들어갑니다.
- **패키지(앱 ID)**: `com.ryanlee1973.goldenmole`. 구글플레이에 한 번 올리면 바꿀 수 없으니, 원하는 ID가 있으면 **첫 업로드 전에** `capacitor.config.json` 의 `appId`를 고치고 `android/`를 다시 만드세요.
- **앱 아이콘**: Android Studio에서 `android/app/src/main/res` 의 `mipmap-*` 아이콘을 교체하거나, Image Asset Studio(`res` 우클릭 → New → Image Asset)로 타이틀 일러스트를 넣습니다.
- **버전**: `android/app/build.gradle` 의 `versionCode`(정수, 올릴 때마다 +1)와 `versionName`(예: `1.0.0`).

### 3-3. 서명 키(keystore) 만들기 — 한 번만, 절대 잃어버리지 마세요

```bash
keytool -genkey -v -keystore golden-mole-release.keystore -alias goldenmole -keyalg RSA -keysize 2048 -validity 10000
```

- 비밀번호와 파일을 안전한 곳에 보관하세요. **Play App Signing**(구글의 앱 서명 키 보관)을 켜면 업로드 키를 잃어도 구글에 재설정을 요청할 수 있지만, 업로드 키 자체도 안전하게 보관하는 것이 좋습니다.
- `*.keystore`·`*.jks` 는 `.gitignore`에 있어 저장소에 올라가지 않습니다.

`android/app/build.gradle`(또는 `android/app/build.gradle.kts`)에 릴리스 서명 설정을 추가합니다.

```gradle
android {
    signingConfigs {
        release {
            storeFile file(System.getenv("GOLDEN_MOLE_KEYSTORE") ?: "../golden-mole-release.keystore")
            storePassword System.getenv("GOLDEN_MOLE_STORE_PASSWORD")
            keyAlias System.getenv("GOLDEN_MOLE_KEY_ALIAS") ?: "goldenmole"
            keyPassword System.getenv("GOLDEN_MOLE_KEY_PASSWORD")
        }
    }
    buildTypes {
        release {
            signingConfig signingConfigs.release
            minifyEnabled false
        }
    }
}
```

(비밀번호를 파일에 직접 쓰지 말고 환경 변수로 넘기는 예시입니다. Android Studio의 **Build → Generate Signed App Bundle / APK** 마법사를 써도 됩니다.)

### 3-4. `.aab`(Android App Bundle) 빌드

```bash
# www/ 갱신 + cap sync + gradle bundleRelease
npm run android:bundle
```

또는 Android Studio에서 **Build → Generate Signed App Bundle / APK → Android App Bundle → release** 를 선택합니다.
결과물: `android/app/build/outputs/bundle/release/app-release.aab`

> Windows에서 `./gradlew` 오류가 나면 `android` 폴더에서 `gradlew.bat bundleRelease` 를 직접 실행하세요.
> 웹 파일을 수정한 뒤에는 **항상 `npm run android:sync`(또는 `npm run android:open`)로 `www/` 복사와 sync를 다시** 해야 앱에 반영됩니다.

### 3-5. 실기기/에뮬레이터에서 먼저 확인

```bash
npm run android:open   # Android Studio가 android/ 를 엽니다 → Run ▶
```

- [ ] 타이틀 → 로비 → 게임 시작 → 하트 소모/클리어 반환
- [ ] 로비 `+` → 테스트 보상형 광고 → ♥ +1
- [ ] 시간 종료/게임 오버 → `📺 광고 보고 +15초 이어하기` → 시간 15초, 이어서 플레이
- [ ] 클리어 → `📺 광고 보고 점수 2배` → 점수·별·최고기록 2배 반영
- [ ] 클리어 3회째 → 전면 광고(테스트)
- [ ] 알림 내리기/다른 앱 전환 → BGM·효과음 정지, 돌아오면 이어서 재생
- [ ] 뒤로 가기 버튼: 앱이 종료되거나 게임 상태가 깨지지 않는지 확인

---

## 4. 개인정보처리방침 URL 연결 (Play Console)

1. 브라우저에서 **https://ryanlee1973-mole.github.io/New-repository/privacy.html** 이 열리는지 확인합니다(HTTP 200).
2. Play Console → 내 앱 → **앱 콘텐츠 → 개인정보처리방침** → 위 URL을 입력하고 저장합니다.
3. 게임 안에도 링크가 있습니다: 하트 모달 하단 **개인정보처리방침** 링크(`privacy.html`).
4. **앱 콘텐츠 → 데이터 보안** 설문은 `privacy.html` 내용과 맞춰 답합니다.

| 데이터 보안 질문 | 권장 답변 |
| --- | --- |
| 앱이 사용자 데이터를 수집하거나 공유합니까? | **예** (AdMob 광고 식별자·기기 정보·광고 상호작용) |
| 어떤 데이터인가요? | **기기 또는 기타 ID**(광고 ID), **앱 활동**(광고 상호작용) — 필요 시 "대략적인 위치"는 AdMob의 IP 기반 추정 여부에 따라 선택 |
| 목적 | **광고 또는 마케팅**, **앱 기능**(랭킹), **분석**(선택) |
| 데이터가 암호화된 상태로 전송됩니까? | **예** (HTTPS) |
| 사용자가 데이터 삭제를 요청할 수 있습니까? | **예** — privacy.html 6항의 닉네임 변경·데이터 삭제·문의처 안내 |
| 아동 대상입니까? | **아니요** (만 14세 미만 대상 아님) |

> 랭킹 서버(`RANKING_CONFIG`)를 연결해 닉네임·점수를 저장하기 시작하면, 데이터 보안 설문에 "사용자 입력 텍스트/기타" 항목을 추가하고 `privacy.html`에도 실제 서버 정보를 반영하세요.

5. **앱 콘텐츠 → 광고** : "이 앱에 광고가 포함되어 있습니까?" → **예**.
6. **앱 콘텐츠 → 콘텐츠 등급** : IARC 설문 응답(폭력·성적 콘텐츠 없음, 광고 포함).
7. **앱 콘텐츠 → 타깃층/연령** : 아동 대상이 아닌 연령대로 설정.
8. **뉴스 앱 여부 · COVID-19 관련 여부** : 아니요.

---

## 5. 구글플레이 콘솔에 앱 만들기

1. [play.google.com/console](https://play.google.com/console) → **앱 만들기**.
2. 앱 이름 **황금 두더지**, 기본 언어 **한국어**, 앱 여부 **앱**, 무료 여부 **무료**.
3. **선언** : 개발자 프로그램 정책 동의, 미국 수출법 준수 체크.
4. 왼쪽 메뉴 **테스트 → 비공개 테스트**(또는 **내부 테스트**)에서 테스트 트랙을 만듭니다.

---

## 6. 스토어 등록정보(한국어 예시)

- **앱 이름**: 황금 두더지 (Golden Mole)
- **간단한 설명(80자)**: 60초 안에 황금 5개를 모으고 방해꾼을 피하는 도트 아케이드! 땅을 파서 광산을 탈출하세요.
- **자세한 설명**: README의 게임 소개(4층 광산, 31개 스테이지, 사다리·함정·보너스 아이템, 주간 랭킹, 보상형 광고로 하트 충전·이어하기·점수 2배)를 요약해 작성합니다.
- **앱 아이콘**: 512×512 PNG
- **그래픽 이미지**: 1024×500 기능 그래픽 1장, 휴대폰 스크린샷 2장 이상(390×844 화면 캡처 사용 가능)
- **개인정보처리방침 URL**: 4장의 URL

---

## 7. 비공개 테스트 — 12명 · 14일 (개인 개발자 계정 필수)

2023-11-13 이후 만든 **개인 개발자 계정**은 정식 출시 전에 아래 요건을 충족해야 합니다.

1. **비공개 테스트 트랙**에 **테스터 12명**을 등록하고, 그 12명이 **14일 연속**으로 테스트에 참여(앱 설치 후 열람)해야 합니다. (본인이 만든 다른 테스트 계정은 인정되지 않으니, 실제 지인 12명의 구글 계정 이메일을 받으세요.)
2. Play Console → **테스트 → 비공개 테스트 → 테스터** 에서 이메일 목록(또는 Google Group)을 추가합니다.
3. **테스터 참여 링크(opt-in URL)** 를 복사해 지인들에게 보냅니다. 지인은 링크를 열어 **테스터 참여 → Play 스토어에서 앱 설치** 순서로 참여합니다.
4. 테스트 기간 동안 앱을 최소 1회 이상 열어 보고, 피드백을 받아 버그를 고칩니다. 새 버전을 올리면 참여가 유지됩니다.
5. **14일이 지나면** Play Console에 "프로덕션 액세스 신청"이 열립니다. 설문(테스트 방법·피드백 반영 내용)을 작성해 제출하고 승인을 기다립니다(보통 며칠 소요).
6. 승인 후 **프로덕션 트랙**에 같은 `.aab`를 올려 출시 심사를 요청합니다. 심사는 보통 1~7일.

> 테스트용 `versionCode`와 프로덕션용 `versionCode`는 같아도 되지만, 새 빌드를 올릴 때는 항상 이전보다 큰 숫자로 올려야 합니다.
> 테스터 12명 요건은 정책이 바뀔 수 있으니 Play Console 상단의 안내 배너를 확인하세요.

---

## 8. 출시 전 최종 체크리스트

- [ ] `index.html` 의 `ADMOB_CONFIG` 에 **실제 보상형·전면 단위 ID**, `testMode: false`
- [ ] `AndroidManifest.xml` 에 **실제 AdMob 앱 ID**(`~` 포함)
- [ ] `capacitor.config.json` 의 `appId` 확정, 앱 아이콘·이름 확인
- [ ] `npm run android:bundle` 로 만든 **서명된 `.aab`** (release)
- [ ] 실기기에서 보상형 3종(+1 하트, +15초 이어하기, 점수 2배)·전면(3클리어) 실제 광고 또는 테스트 광고 동작 확인
- [ ] 백그라운드 전환 시 BGM 정지·복귀 확인, 음소거 상태 유지
- [ ] 개인정보처리방침 URL 200 확인, `privacy.html` 문의처가 실제로 연락 가능한 곳인지 확인
- [ ] (선택) 하트 모달의 `프로토타입: 하트 즉시 충전 (테스트용)` 버튼은 테스트 모드에서만 보입니다 — 일반 모드에서도 숨겨져 있는지 확인
- [ ] (선택) 친구 공유 시 하트 5개 즉시 충전 보상은 프로토타입 보상입니다. 출시 정책(광고 경제)에 맞게 문구·보상량을 조정할지 검토하세요.
- [ ] Play Console: 스토어 등록정보 · 앱 콘텐츠(개인정보처리방침·데이터 보안·광고·등급) · 비공개 테스트 12명/14일 완료

---

## 9. (선택) 실유저 주간 랭킹 서버 연결 — Supabase / Firebase

기본 상태에서는 랭킹이 **내 기기 기록 + 더미 라이벌**로 돕니다. 실제 이용자끼리 주간 순위를 겨루게 하려면 아래 중 하나를 준비해 `index.html` 의 `window.RANKING_CONFIG` 만 채우면 됩니다(게임 코드는 자동으로 서버 동기화로 전환).

### 9-1. Supabase (무료 플랜로 시작 가능)

1. [supabase.com](https://supabase.com) → 새 프로젝트 생성 → **Project URL** 과 **anon public key** 복사.
2. **SQL Editor** 에서 아래 실행:

```sql
create table if not exists public.weekly_rankings (
  nickname   text not null,
  week_key   text not null,
  score      integer not null default 0,
  stage      integer not null default 0,
  best_score integer not null default 0,
  updated_at timestamptz not null default now(),
  primary key (nickname, week_key)
);

alter table public.weekly_rankings enable row level security;

-- 프로토타입용 공개 읽기/쓰기 정책 (악용 방지를 위해 출시 후 Edge Function 등으로 강화 권장)
create policy "weekly_read"   on public.weekly_rankings for select using (true);
create policy "weekly_insert" on public.weekly_rankings for insert with check (true);
create policy "weekly_update" on public.weekly_rankings for update using (true) with check (true);
```

3. `index.html` 상단을 아래처럼 수정:

```js
window.RANKING_CONFIG = {
  provider: 'supabase',
  url: 'https://<프로젝트ID>.supabase.co',
  anonKey: '<anon public key>',
  table: 'weekly_rankings'
};
```

### 9-2. Firebase Realtime Database

1. [console.firebase.google.com](https://console.firebase.google.com) → 프로젝트 → Realtime Database 생성(테스트 규칙 허용).
2. `index.html` 상단:

```js
window.RANKING_CONFIG = {
  provider: 'firebase',
  url: 'https://<프로젝트ID>-default-rtdb.firebaseio.com',
  anonKey: '',       // firebase 는 비워도 됩니다
  table: 'weekly_rankings'
};
```

- 저장 경로: `{url}/weekly/{월요일날짜(YYYY-MM-DD)}/{닉네임}.json`
- 닉네임은 게임 로비의 내 순위 행 **✏️** 또는 랭킹 화면의 **✏️ 변경**에서 1~12자로 바꿀 수 있습니다.
- 서버를 설정하지 않거나 요청이 실패하면 자동으로 기존 로컬+더미 라이벌로 돌아갑니다.

---

## 10. 자주 겪는 문제

| 증상 | 해결 |
| --- | --- |
| `npx cap add android` 오류 | Node.js 22 이상인지 확인, `npm install` 먼저 실행. |
| 앱을 열면 흰 화면 | `npm run web:prepare` → `npx cap sync android` 후 다시 빌드. `www/`에 `index.html`이 복사됐는지 확인. |
| 광고가 안 뜸 | `ADMOB_CONFIG` 단위 ID·Manifest 앱 ID가 같은 AdMob 계정의 것인지, `testMode: true`로 테스트 광고가 뜨는지 확인. AdMob 신규 단위 ID는 활성화까지 수 시간 걸릴 수 있음. |
| 광고를 봤는데 보상이 안 들어옴 | 네이티브 `showRewardVideoAd` 가 보상 이벤트를 보내기 전에 닫은 경우입니다. 끝까지 시청해야 지급됩니다(웹 시뮬레이터도 2.5초 완료 시에만 지급). |
| GitHub Pages 게임이 바뀌지 않음 | `android/`·`www/`는 Pages와 무관합니다. 루트 `index.html`을 커밋·푸시했는지 확인하세요. |
| 개인정보처리방침 문의처 | 현재 GitHub 저장소 이슈 주소로 안내되어 있습니다. 이메일을 공개하고 싶다면 `privacy.html` 10항과 상단 메타의 문의 링크를 실제 이메일로 바꾸세요. |
