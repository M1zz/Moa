# 보내죠 todo

## 손끝의 작은 연출 (2026-12-31, LeeoKit 4.5.0 · iOS 빌드만 확인 · 화면 확인 안 함)
- [x] 담기 · 참여하기 · 사진 삭제 단추의 기다림 그림, 실패하면 단추 흔들림, 개수 숫자 굴림, QR · 큰 사진이 흐릿했다가 선명하게
- [ ] 실기기에서 눈으로 확인: 담기 · 참여하기 단추의 도는 표시, QR 이 나타나는 모습, 큰 사진 넘길 때

## 초대 카드 (2026-12-08, 시뮬레이터 빌드 · 화면 확인 · 실기기 확인 안 함)
- [x] 앨범 화면의 공유 단추 → 초대 카드 화면(`Moa/Views/InviteCardView.swift`): 앨범 이름 · 한마디 · QR 이 든 카드 그림을 한마디 · 링크 글과 함께 보낸다
- [x] 한마디는 비워 두면 기본 문구, 고치면 그 앨범에 남는다(`HostedEvent.inviteMessage`). 링크만 보내기는 같은 화면 아래 단추로
- [x] 문구 5개 24개 언어, 안 쓰게 된 옛 초대 문구 1개 제거. `-moa-open-invite` 로 카드 화면을 바로 띄운다(DEBUG)
- [x] 카드 배경 열 가지(기본 · 색종이 · 풍선 · 별빛 · 하트 · 꽃잎 · 가랜드 · 눈 · 바다 · 노을), 고른 것은 그 앨범에 남는다(`HostedEvent.inviteStyle`). 이름 24개 언어. `-moa-invite-style balloons` 로 그 배경으로 연다(DEBUG)
- [x] 화면에는 보낼 그림 그대로를 줄여 보여 준다 — 좁은 화면(확대 보기)에서 카드가 잘리지 않게
- [x] 앨범 목록 위 막대 왼쪽 단추들을 설정 하나로. 실기기에서 단추 일곱이 '…' 로 접혀 + 가 안 보였다
- [ ] 실기기에서 공유 시트 확인: 메시지 · 카카오톡에 그림과 글이 함께 가는지, 아이패드에서 시트가 제대로 뜨는지
- [ ] 릴리즈노트는 다음 배포 준비 때 (번호는 `DeployBar --todo`)

## 받기 전 확인 · 이건 받지 않기 · 모두 사진첩에 담기 (2026-12-05, 시뮬레이터 빌드 성공 · 실기기 확인 안 함)
- [x] 받은 사진(근거리 · iCloud 모두)은 바로 사진 앱에 넣지 않고 앱 안 확인 대기함에 둔다 (`Moa/Models/PendingPhoto.swift`, Application Support/pending/)
- [x] 앨범 화면 · 듀오 옆 판에 "확인할 사진" 격자(`Moa/Views/PendingPhotosView.swift`): 눌러 크게 보기(동영상 재생), 격자 모서리 단추나 큰 화면에서 "이건 받지 않기" 표시 · 되돌리기
- [x] "모두 사진첩에 담기": 표시 안 한 것만 사진 앱에 넣고, 표시한 것은 지운다. 단추 글이 몇 개 담고 몇 개 안 받는지 말한다
- [x] 백그라운드 알림 문구를 "도착했어요. 살펴보고 담아 주세요"로, 문구 10개 24개 언어, 안 쓰는 "넣었어요" 문구 5개 제거
- [x] `photos_received` 는 사진첩에 담을 때가 아니라 첫 장이 도착했을 때 센다 (내가 보낸 사진은 이제 세지 않는다)
- [x] 릴리즈노트 2026.49.3 (24개 언어). 프로젝트 버전 숫자는 올리지 않음 (DeployBar 몫)
- [ ] 실기기 두 대로 확인: 근거리 · iCloud 로 받기 → 표시 → 담기, Live Photo · 동영상, 앱을 껐다 켠 뒤 대기함 유지
- [ ] 받지 않기로 한 사진도 피드에는 남아 다른 멤버에게는 간다 (멤버마다 자기 대기함에서 거른다). 피드에서 지우는 것은 하지 않음
- [ ] 스토어 스크린샷 · 온보딩 문구에 "바로 사진 앱에 들어간다"는 표현이 있으면 손보기

## 이름 변경 · 앨범 토글 · 쓸어서 고르기 (2026-12-02, 시뮬레이터 빌드 성공 · 실기기 확인 안 함)
- [x] 앱 이름 보태줘/Botaejwo → 보내죠/SendMe (표시 이름, 24개 언어 문구, 스토어 문구, README, 사용 명세). 번들 ID · 폴더 · `/moa/` 경로는 그대로
- [x] "사진 보태기" 단추 → "사진 보내기" (옛 이름 말장난, 번역은 기존 "사진 보내기" 항목을 씀)
- [x] 사진 고르기(`Shared/Sending/MediaPicker.swift`): `.ordered` 를 빼서 사진 앱처럼 쓸어서 여러 장 고르기
- [x] 앨범 만들 때 "사진 앱에 앨범 따로 만들기" 토글(마지막 선택 기억). 끄면 보관함에만, 앨범 화면 격자는 `receivedAssetIDs` 로. 참여(Join)는 그대로 앨범을 만든다
- [x] 공개 페이지(m1zz.github.io/moa) 이름 바꿈 (m1zz.github.io 2d23caf)
- [x] 릴리즈노트 2026.49.2 (24개 언어)
- [ ] 스토어 스크린샷에 옛 이름(화면 제목)이 찍혀 있으면 다시 찍기. App Clip 카드는 글자가 없어 그대로
- [ ] 이 Mac 의 `Shared/CloudKitConfig.swift` 는 9월의 빈 사본이라 predeploy 가 막힌다. 배포는 키가 있는 Mac 의 DeployBar 로

## 아이폰 듀오 대응 (2026-10-30, 듀오 시뮬레이터 빌드 성공 · 실기기 확인 안 함)
- [x] 루트에 `.foldAware()`, 시트 · 알림창이 접힌 선을 비킨다
- [x] 펴면 왼쪽(세로면 아래) 이벤트 목록 · QR | 오른쪽(위) 그 이벤트에 받은 사진(`Views/FoldEventPhotos.swift`). 목록에 있으면 맨 위 이벤트
- [x] 펼쳐 있으면 이벤트 화면 안의 사진 격자는 빼고 오른쪽 판에만 (같은 것을 두 번 그리지 않는다)
- [x] 온보딩 · 사진 크게 보기는 `.foldConfined()`
- [x] 툴바의 글자만 있던 단추(닫기 · 취소 · 만들기)에 아이콘
- [ ] App Clip(MoaClip)은 LeeoKit 을 쓰지 않아 손대지 않음
- [ ] 기기 부하로 시뮬레이터 화면 캡처는 못 봄. `-FoldPretend -moa-screenshots -moa-open-first` 로 펼친 화면 확인
- [ ] 가로로 편 화면 · 실기기 확인 (⚠️ Xcode 27.1 로 빌드해야 듀오 배치가 켜진다)

## 1.0 심사 반려 대응 (2026-11-05)
- 반려 사유 원문은 레포 · DeployBar 로그 어디에도 없다 (App Store Connect API 로 Resolution Center 를 못 읽는다). 사람이 원문을 붙여 줘야 정확히 고친다.
- [x] 이벤트 화면의 "테스트용 링크 공유" → "초대 링크 보내기"(24개 언어), 개발용 IP:포트 표시 제거 — 출시 앱에 시험용 단추 · 디버그 정보가 보이지 않게
- [ ] 사람: App Store Connect ▸ 앱 클립 ▸ 고급 경험에 `https://m1zz.github.io/moa/c` 가 등록 · 승인됐는지 확인. 안 되어 있으면 QR 을 카메라로 찍어도 앱 클립 카드가 뜨지 않는다(심사자가 앱 클립을 못 연다)
- [ ] 사람: 앱 심사 정보 ▸ 메모에 아래 글 붙여넣기 (계정 없음 · 기기 두 대 필요)

```
No account or sign-in is needed.

SendMe needs two iPhones: one host and one guest.
1. On the host iPhone, open SendMe, tap Create Event, enter any name and tap Create. The event screen shows a QR code. Keep this screen open; photos arrive only while it is open.
2. On the guest iPhone, scan the QR code with the built-in Camera app and tap Open on the App Clip card. The App Clip (com.leeo.moa.Clip) opens. Nothing needs to be installed.
3. In the App Clip, tap Choose Photos and Videos, pick a few items and send them.
4. On the host iPhone they appear in the Photos app, in an album with the event name, at the time each photo was taken.

If the two iPhones are on the same Wi-Fi, photos go directly from phone to phone. Otherwise they are encrypted on the guest's iPhone with a key that exists only in the QR code, pass briefly through our CloudKit public database and are deleted once the host receives them.
If the guest cannot scan, tap Send Invite Link on the host's event screen and open the link on the guest iPhone.
App Clip experience URL: https://m1zz.github.io/moa/c
```

## 완료
- [x] 서버(Cloudflare Worker 릴레이) 제거, 같은 Wi-Fi 직접 전송만 남김
- [x] App Clip 엔타이틀먼트에서 가짜 도메인(associated domains) 제거
- [x] 촬영 시각과 위치를 함께 보내고 호스트가 사진 앱에 명시적으로 지정

- [x] App Clip 링크를 `appclip.apple.com`에서 FindMe와 같은 `m1zz.github.io` 도메인으로 변경

- [x] 근거리 실패 시 iCloud(CloudKit 공개 DB)로 자동 전환, 파일·메타데이터 암호화

- [x] 받은 사진마다 보낸 사람 이름 표시 (격자·전체 화면)
- [x] 첫 실행 온보딩 3장 추가 (한국어·영어)
- [x] GitHub Pages에 소개 페이지와 개인정보 처리방침 공개
- [x] App Store 스크린샷 5장 (6.5인치 1242×2688, `Screenshots/`), DEBUG 전용 샘플 데이터(`-moa-screenshots`, `MOA_DEMO_DIR`)
- [x] 심사 반려(2.3.8) 대응: 기기 표시 이름을 스토어 이름과 같은 "보태줘"로 변경 (앱·App Clip·화면 제목·권한 안내 문구)

- [x] 심사 반려(2.1(a)) 대응: App Clip이 초대 없이 열리면 오류 대신 QR 안내, 앱·App Clip 영어 지원, iCloud 원거리 전송 켬(Development)
- [x] 한국어·영어 스토어 문구(`APPSTORE.md`), 릴리즈노트, 언어별 스크린샷(`docs/screenshots/`)
- [x] CloudKit 원거리 전송 켬: 컨테이너·스키마(Production 배포)·서버 키(Development·Production), 두 환경 모두 올리기·조회·삭제 검증
- [x] 이름 통일: 공개 페이지(소개·개인정보·`/moa/c`)를 보내죠/SendMe로, 영어 페이지 `/moa/en/` 추가, 기본 App Clip 카드 작업 "열기"·부제목 변경

## 공유 앨범으로 탈바꿈 (2026-11-29, iOS 빌드 · 실기기 실행까지 확인, 기기 두 대 전송은 확인 안 함)
- [ ] 사람: 기기 두 대로 확인 — A 가 앨범 만들기 → B 가 앱의 QR 찍기로 참여 → 서로 사진 보내기 → 양쪽 사진 앱에 원본이 한 번씩만 들어오는지, 멤버 목록에 이름이 보이는지
- [ ] 피드 기록을 지우지 않으니 CloudKit 공개 DB 용량이 계속 는다. 사용량을 보고 보관 기한(예: 1년)이나 앨범 지우기 시 피드 정리를 정한다
- [ ] 앨범에서 사진을 지우면 내 기기에서만 빠진다. 모두에게서 빼기는 아직 없음
- [ ] 멤버 내보내기 없음 — 링크를 가진 사람은 계속 멤버. 필요하면 "새 링크로 바꾸기"(키 교체)
- [ ] 앱이 깔린 사람이 링크를 누르면 앱이 아니라 App Clip 이 열린다. applinks(AASA + 엔타이틀먼트)로 앱의 참여 화면을 열게 하기
- [ ] 스토어 문구 · 스크린샷 · 릴리즈노트를 "공유 앨범" 기준으로 다시 쓰기 (배포 준비 때)

## 다음
- [ ] App Store Connect에 개인정보 처리방침 URL(`https://m1zz.github.io/moa/privacy.html`)과 마케팅 URL(`https://m1zz.github.io/moa/`) 입력
- [x] 호스트가 앱을 닫아 둬도 멀리서 온 사진을 가져와 알림 (CloudKit 구독은 Production 에서 막혀 백그라운드 새로고침 + 로컬 알림으로)
- [x] 이벤트마다 QR 키 · 포트 고정 — 화면을 다시 열면 그 전 QR 로 iCloud 에 맡긴 사진을 못 풀던 유실 수정
- [ ] 사람: 실기기로 확인 — 화면 닫았다 다시 열어도 QR 그대로 / 앱 닫고 다른 망에서 보낸 뒤 알림이 오는지(설정 ▸ 앱 새로고침 켜짐)
- [x] 호스트에 Wi-Fi 네트워크가 없어도 QR 을 보여 준다 — 앱 사용자는 근처 전송, App Clip 은 iCloud
- [x] 앱끼리 인터넷 · 공유기 없이 근처 전송 (Bonjour + 기기 간 직접 Wi-Fi), 앱의 '사진 보내기'에서 QR 찍기
- [ ] 사람: 두 기기 모두 Wi-Fi 만 켜고(네트워크 연결 없이, 비행기 모드 + Wi-Fi 켬) 앱 → 앱 전송 확인
- [ ] 앱이 설치된 사람이 카메라 앱으로 QR 을 찍으면 앱이 열리는지 — 열리면 그 링크로 바로 보내기 화면을 띄우기 (applinks 연결 필요할 수 있음)
- [ ] 기기 두 대로 실제 전송 검증 (Live Photo, HEIC 사진, 동영상, 촬영 날짜 위치)
- [ ] Local Experience에 `https://m1zz.github.io/moa/c` 등록하고 카메라로 QR 찍어 App Clip 카드 뜨는지 확인
- [ ] App Store Connect에서 App Clip 고급 경험(`https://m1zz.github.io/moa/c`) 설정, 대한민국 판매 포함
- [ ] 고급 App Clip 경험 수정본(부제목·작업 "열기") "Apple로 전송" (사람이 직접)
- [ ] 작은 폰트(.caption, .footnote, .subheadline)를 .body 이상으로 바꾸기
