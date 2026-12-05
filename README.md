# 보내죠 (SendMe)

QR 하나로 게스트의 사진을 모아, **원본 그대로 · 찍은 시각 그대로** 호스트의 사진 앱에 넣어주는 앱.
서버가 없어요. 게스트 iPhone이 같은 Wi-Fi에 있는 호스트 iPhone으로 바로 보내요.

```
게스트 App Clip ── 같은 Wi-Fi, TCP ──▶ 호스트 보내죠 앱 (화면 켜 둠) ──▶ 사진 앱 → iCloud 사진
```

스토어 이름은 한국어 **보내죠**, 영어 **SendMe**예요. 폴더·스킴·번들 ID(`Moa`, `com.leeo.moa`)와 공개 페이지 경로(`/moa/`)는 처음 이름 "모아"에서 온 내부 이름이라 그대로 둬요. 바꾸면 QR 링크, App Clip 도메인 연결, CloudKit 컨테이너가 끊겨요.

## 공유 앨범 — 링크를 가진 사람이 멤버

애플 공유 앨범은 사람을 한 명씩 손으로 넣어야 해요. 보내죠는 **링크나 QR을 연 사람이 곧 멤버**예요.

- 앨범을 여러 개 만들어 두고(가족 · 여행 · 모임), 앱에서 QR을 찍거나 링크를 붙여 넣으면 남의 앨범에 참여해요(`Moa/Views/JoinAlbumView.swift`).
- 멤버 누구나 같은 링크로 또 초대할 수 있어요. 참여할 때 적은 이름이 멤버 목록에 보여요.
- 앨범의 사진은 iCloud 공개 DB의 **피드**(`MoaItem`, `eventID` = 앨범 ID)에 QR 키로 암호화돼 남고, 지우지 않아요. 멤버의 앱은 아직 안 받은 기록만 받아 자기 사진 앱의 앨범에 원본으로 넣어요(`RemoteInbox`, `HostedEvent.syncedRecords`).
- 내가 올린 사진은 내려받지 않아요. 기록의 `holders`(이미 가진 기기)에 내 `DeviceID`가 있으면 건너뛰고, 내 사진은 보관함의 원본을 앨범에 넣기만 해요.
- 앨범을 만든 iPhone이 근처에서 직접 받은 사진(같은 Wi-Fi · 앱끼리)은 그 iPhone이 피드에 올려 다른 멤버에게도 가요(`DirectReceiver.share`).
- App Clip 으로 보낸 사람은 다 보낸 뒤 앱 배너를 보고, 앱에서 같은 링크로 참여하면 모두의 사진을 받아요.

[소개 페이지](https://m1zz.github.io/moa/) · [개인정보 처리방침](https://m1zz.github.io/moa/privacy.html)

## 비용

Apple Developer Program 멤버십 말고는 드는 비용이 없어요.

| 구성 요소 | 쓰는 것 | 비용 |
|---|---|---|
| 게스트 앱 | App Clip (설치 없이 실행) | 무료 |
| QR 링크 | GitHub Pages `m1zz.github.io/moa/c` (FindMe와 같은 도메인) | 무료 |
| 전송 (근거리) | 같은 Wi-Fi(또는 개인용 핫스팟) 안의 TCP 직접 연결 | 무료, 서버 없음 |
| 전송 (원거리) | CloudKit 공개 DB에 잠깐 맡겼다가 호스트가 가져감 | 무료 한도 안, 서버 없음 |
| 저장 | 호스트의 사진 보관함 → iCloud 사진 | 호스트의 기존 iCloud 용량 |

## 폴더 구성

| 경로 | 내용 |
|---|---|
| `Moa/` | 호스트 앱. 이벤트 생성, QR 표시, 직접 받기, PhotoKit 가져오기 |
| `MoaClip/` | App Clip. QR 로 열려서 보내는 화면(`Shared/Sending/`)을 보여줘요 |
| `Shared/` | 두 타깃이 함께 쓰는 전송 규약, 모델, 설정, 보내는 화면(`Sending/` — PHPicker로 원본을 골라 보냄) |
| `Config/` | App Clip 엔타이틀먼트와 Info.plist |

Xcode 16 이상의 폴더 동기화 그룹을 쓰기 때문에, 폴더에 파일을 추가하면 자동으로 타깃에 포함돼요.

## 동작 방식

- QR은 `https://m1zz.github.io/moa/c?host=…&port=…&key=…&name=…` 이에요. 사진은 이 도메인을 거치지 않아요. iOS가 어떤 App Clip을 열지 아는 데만 써요.
- 도메인 연결은 FindMe와 같은 방식이에요. [m1zz.github.io](https://github.com/M1zz/m1zz.github.io) 레포의 `.well-known/apple-app-site-association`에 있는 `appclips.apps`에 `QGAQ3AY3R3.com.leeo.moa.Clip`이 들어 있고, `/moa/c/index.html`은 브라우저로 열었을 때 보이는 안내 페이지예요.
- 처음에는 Apple 기본 링크(`appclip.apple.com`)를 썼어요. 그런데 출시 전에는 카메라로 찍으면 "This App Clip is not currently available in your country"가 떠서 자체 도메인으로 바꿨어요.
- App Clip에서는 Bonjour를 쓸 수 없어서, QR에 호스트의 IP·포트·키를 담아요. 키와 포트는 이벤트마다 하나로 고정이라, 먼저 찍은 QR이나 공유한 초대 링크도 이벤트 내내 통해요(포트가 이미 쓰이고 있으면 그때만 바뀌어요). 예전처럼 화면마다 키가 바뀌면 그 전 QR로 iCloud에 맡긴 사진을 풀 수 없었어요.
- 받는 도중 앱을 내려도 그 사진 하나는 끝까지 받아요(백그라운드 작업).
- 전송 형식과 규칙은 `Shared/DirectTransfer.swift` 맨 위에 있어요.

## 인터넷 · 공유기 없이 앱끼리 (근처 전송)

보내죠 앱이 있는 사람은 네트워크가 전혀 없어도 보낼 수 있어요. 두 iPhone 모두 Wi-Fi만 켜져 있으면 돼요(어느 네트워크에 연결돼 있지 않아도 돼요).

```
보내는 사람 앱 ── 사진 보내기 → 호스트 QR 찍기(카메라, 오프라인)
              └─ Bonjour 로 이벤트 ID 를 찾아 iPhone 끼리 직접 Wi-Fi(AirDrop 과 같은 길)로 연결
                                        ▼
                         호스트 앱 (이벤트 화면 켜 둠) ──▶ 사진 앱
```

- 호스트는 이벤트 화면을 여는 동안 이벤트 ID 를 이름으로 `_moa._tcp` 를 알려요(`includePeerToPeer`). Wi-Fi 네트워크가 없어도 받을 준비가 돼요.
- 전송 규약과 키 확인은 같은 Wi-Fi 전송(`DirectTransfer`)과 같아요. 키는 QR 에만 있어서, 근처에 있다는 것만으로는 보낼 수 없어요.
- 찾지 못하면 QR 의 주소로, 그것도 안 되면 iCloud 로 보내요. App Clip 은 Bonjour 를 쓸 수 없어서 근처 전송을 쓰지 않아요.
- 보내는 코드(`Shared/Sending/`)는 App Clip 과 앱이 같이 써요. 코드는 `Shared/NearbyTransfer.swift`, `Moa/Views/SendPhotosView.swift`.

## 멀리 있는 사람이 보낼 때 (원거리 전송)

같은 Wi-Fi에 없거나 호스트가 앱을 닫아 두면 근거리 전송이 실패해요. 그때 App Clip이 **자동으로 iCloud를 거쳐** 보내요.

```
게스트 App Clip ──① 근거리 시도 ──▶ 실패
               └─② iCloud(CloudKit 공개 DB)에 암호화해서 올림
                                        ▼
                     멤버마다 앱을 열면 안 받은 것만 가져와 확인 대기함에 둠 → 살펴보고 사진첩에 담기
```

- **사진과 메타데이터는 QR에 담긴 키로 암호화해서 올려요.** 공개 DB에는 암호문만 있고, QR을 찍은 사람만 풀 수 있어요.
- 게스트는 App Clip을 열 때 원거리 전송이 가능한지 미리 확인해 둬요. 안 되면 근거리 실패 메시지를 그대로 보여줘요.
- 앱은 앨범 화면을 열어 둔 동안 30초마다, 앱을 열 때마다 모든 앨범을 확인해요. 기록은 다른 멤버도 받아야 하니 지우지 않아요.
- 앱을 닫아 두면 백그라운드 새로고침(`Moa/Services/RemoteRefresh.swift`)으로 iOS가 앱을 깨울 때 가져와서 로컬 알림으로 알려요. CloudKit 공개 DB 구독(푸시)은 Production에서 만들 수 없어서 쓰지 않아요. 언제 깨울지는 iOS가 정해서 실시간은 아니에요.
- 한 파일 60MB까지만 원거리로 보내요. App Clip은 메모리가 적어서 큰 영상은 근거리로만 보내요.

### 설정 (한 번만, 사람이 직접)

**1번은 빌드에 꼭 필요해요.** `Shared/CloudKitConfig.swift`가 없으면 컴파일이 안 돼요. 값을 비워 두면 빌드는 되고 원거리 전송만 꺼져요. 근거리 전송은 그대로 돼요.

1. `Config/CloudKitConfig.example.swift`를 `Shared/CloudKitConfig.swift`로 복사해요. 이 경로는 gitignore에 있어서 키가 공개 레포로 가지 않아요.
2. [CloudKit Console](https://icloud.developer.apple.com)에서 컨테이너 `iCloud.com.leeo.moa`를 만들어요.
3. 키 쌍을 직접 만들고(`openssl ecparam -name prime256v1 -genkey -noout -out eckey.pem`), 공개키를 Tokens & Keys → Server-to-Server Keys에 **Development와 Production 양쪽에** 등록해요. 키는 환경마다 따로라서 key ID도 두 개예요(`developmentKeyID`, `productionKeyID`).
4. Schema → Record Types에 `MoaItem`(필드 `eventID`·`meta`는 String, `a0`·`a1`은 Asset)을 만들고, Indexes에서 `eventID`와 `recordName`을 **Queryable**로 걸어요. 서버 키로는 스키마가 자동으로 생기지 않아요.
5. 출시할 때 CloudKit Console에서 스키마를 Production으로 배포해요.

키는 App Clip 안에 들어가기 때문에 마음먹으면 꺼낼 수 있어요. 그래서 공개 DB를 못 믿을 곳으로 보고 전부 암호화해서 올려요. 키가 새면 남이 멘토님 공개 DB에 쓰레기 기록을 쓸 수 있으니, 그때는 Console에서 키를 폐기하고 새로 만들면 돼요.

## 기기 두 대로 테스트하기

1. 두 iPhone을 같은 Wi-Fi에 연결해요. 기기끼리 통신을 막는 Wi-Fi(클라이언트 격리)면 호스트의 개인용 핫스팟을 써요.
2. 호스트 iPhone에서 `Moa` 스킴을 실행하고 이벤트를 만든 뒤 그 이벤트를 열어요. 사진 권한과 로컬 네트워크 권한을 허용하면 QR이 나와요.
3. **테스트용 링크 공유**로 URL을 Mac에 보내요.
4. 게스트 iPhone에서 `MoaClip` 스킴 → Edit Scheme → Run → Environment Variables에 `_XCAppClipURL` = 그 URL을 넣고 실행해요. 로컬 네트워크 권한을 허용한 뒤 사진을 보내요.
   - 카메라로 QR을 찍는 흐름: 게스트 iPhone에 `MoaClip`을 한 번 설치한 뒤, 설정 → 개발자 → App Clips Testing → Local Experiences → Register에서 URL 접두사 `https://m1zz.github.io/moa/c`, Bundle ID `com.leeo.moa.Clip`을 등록하고 QR을 찍어요.
   - TestFlight에 올리면 App Clip 호출 URL을 등록해 두고 테스터가 TestFlight 앱에서 App Clip을 실행해 볼 수 있어요.
5. 확인할 것: 호스트 화면의 숫자가 올라가는지, 사진 앱의 이벤트 앨범에 **촬영 날짜 자리**로 들어갔는지, Live Photo가 살아 있는지.

## 공개 페이지

GitHub Pages(`m1zz.github.io`)에 있어요. 소스는 [M1zz/m1zz.github.io](https://github.com/M1zz/m1zz.github.io)의 `moa/` 폴더예요.

| 주소 | 쓰임새 |
|---|---|
| [`/moa/`](https://m1zz.github.io/moa/) | 앱 소개. App Store "마케팅 URL"에 넣어요 |
| [`/moa/privacy.html`](https://m1zz.github.io/moa/privacy.html) | 개인정보 처리방침. App Store Connect 제출에 필요해요 |
| [`/moa/c`](https://m1zz.github.io/moa/c) | QR이 가리키는 App Clip 호출 주소. 브라우저로 열면 안내 카드가 떠요 |

## 출시 전 체크리스트

- App Store Connect에서 App Clip **고급 경험**을 추가해요. URL은 `https://m1zz.github.io/moa/c`예요. 도메인 검증은 위 AASA 파일로 통과해요.
- 가격 및 사용 가능 여부에서 **대한민국**이 들어 있는지 확인해요. 빠져 있으면 출시한 뒤에도 "your country"에서 사용할 수 없다는 메시지가 떠요.
- 앱 심사 메모에 "두 기기가 같은 Wi-Fi에 있어야 동작함"과 테스트 방법을 적어 두세요.

## 설계 메모

- **왜 서버가 없나:** App Clip은 CloudKit에 쓸 수 없어요(공개 DB 읽기만 가능). 외부 서버 대신 호스트 iPhone이 직접 받는 쪽을 택했어요.
- **원본 보존:** PHPicker를 `preferredAssetRepresentationMode = .current`로 써서 HEIC와 EXIF(촬영 시각, 위치)를 그대로 보내요. 호스트는 파일 그대로 `PHAssetCreationRequest`에 넣기 때문에 Photos가 메타데이터를 직접 읽어 타임라인 제자리에 배치해요.
- **Live Photo:** `com.apple.live-photo-bundle` 표현을 받아 사진과 `.pairedVideo`를 함께 보내요. 이 표현을 못 받으면 정지 사진으로 대체해요.
- **저장 확인:** 호스트는 받은 파일을 앱 안 확인 대기함에 둔 뒤에야 성공 응답을 보내요. 게스트의 "완료"는 호스트 iPhone에 도착했다는 뜻이에요.
- **받기 전 확인:** QR만 있으면 누구나 보낼 수 있어서, 받은 사진은 바로 사진 앱에 들어가지 않아요. 앨범 화면의 "확인할 사진"에서 살펴보고, 실수나 악의로 온 것은 "이건 받지 않기"로 표시한 뒤 "모두 사진첩에 담기"를 누르면 나머지만 사진 앱에 들어가고 표시한 것은 지워져요 (`PendingPhoto`, `PendingPhotosView`).

## 알려진 한계

- 근거리 전송은 호스트와 게스트가 **같은 네트워크**에 있고, 호스트가 이벤트 화면을 열어 둬야 해요.
- 멀리 있으면 iCloud를 거쳐요. 다만 호스트가 앱을 열어야 사진 앱에 들어가요. 백그라운드 가져오기와 알림은 아직 없어요.
- 원거리 전송은 `Shared/CloudKitConfig.swift`를 채워야 켜져요.
- 게스트도 다 보낼 때까지 화면을 켜 둬야 해요.
- 보낸 사람 이름은 앱이 따로 기억해요(사진 앱에는 적을 수 있는 API가 없어요). 이벤트를 지우면 같이 사라지고, 사진 앱에서만 보면 이름은 보이지 않아요.
