# 팝업 상세 v2 개선

- 프로젝트: PopPang-iOS
- 브랜치: `feat/popup-detail-v2` (`origin/develop` `21ebbd9`에서 땀). 스펙은 `dd54a45`에서 쓰기 시작했어요
- 상태: 구현 중 (2026-12-22, 13/14단계 완료). 9단계 Figma 시안 반영(D-16 · D-17), 데모 화면 스택(D-19), 10단계 Noto Sans KR 글자 맞추기(D-20 · D-21 · D-22)에 이어 11단계 Figma 배치 통일(D-23 · D-25)과 "운영 중" 배지 숨김(D-24), 12단계 화면 코드 구조체 분리(D-26), 13단계 전체 화면 사진 보기 옮기기(Q8 · D-27)까지 커밋했고 #168로 develop에 들어갔어요. 14단계 시안 순서 · 마커 맞추기(D-28)는 `feature/#174` 브랜치에서 구현해 커밋했어요. 7단계는 실기기 확인만 남았어요
- 작성일: 2026-12-08
- 출처: 사용자 요청(2026-12-08) "global planning2스킬로 기획해서 spec라는폴더를 이플젝루트에두고 그폴더에 기획만들어줄래", 첨부 디자인 "팝업 상세 v2 (개선안)", 팀 슬랙 대화(서버 · Android 답변)
- 같은 내용: `tech-spec.html`

팝업 상세 화면을 디자인 "팝업 상세 v2 (개선안)" 순서로 다시 배치하는 기능이에요. 사진 번호, 지도 미리보기와 네이버지도 길찾기, 출처에 맞는 SNS 버튼(인스타그램 · X · 홈페이지), 이 근처 다른 팝업과 더보기 목록을 더해요. "운영 중" 판정 규칙도 넣지만, 휴무일을 알 수 없어 배지는 지금 숨겨 둬요(D-24).

## 한눈에 보기: 바뀌는 섹션 · 운영 중 판정 · 근처 팝업 · 응답에 없는 값

develop `dd54a45`와 Android main `7cef3a8` 기준이에요.

### ① 상세 화면이 디자인 순서로 바뀌고 방문 정보와 추천 목록이 늘어요

![① 상세 화면이 디자인 순서로 바뀌고 방문 정보와 추천 목록이 늘어요](images/overview-1.svg)

```text
대표 이미지          + 사진 번호 (현재 / 전체)
장소 · 기간          ~ 주소 줄 · 기간 ~ 표기
운영 시간            + 운영 중 판정 (배지는 숨김)
지도                 + 미리보기 · 네이버지도 길찾기
SNS · 홈페이지       ~ 출처 버튼 1개
팝업 소개            + 추천 대상 카드 (값이 올 때만)
이런 팝업은 어때요?  + 더보기
이 근처 다른 팝업    + 섹션 · 더보기
공유 · 찜            그대로
```

- 공유 · 찜 · 조회 기록과 로딩 방식(스켈레톤, 실패 시 자동 재시도)은 그대로예요. 스켈레톤 모양만 새 배치에 맞춰요.
- 크기 · 아이콘 · 하단 공유 막대 모양은 Figma 시안 「팝업 상세 v2 (개선안)」(2432:8829)을 따라요(D-16). 글자도 시안과 같은 Noto Sans KR이고, 크기 · 굵기 · 행간 · 자간 · 색이 시안 값이에요(D-20 · D-21 · D-22). 여백 · 모서리 · 테두리 · 띠 색까지 시안 값이에요(D-23). 섹션 순서와 지도 마커는 2026-12-22 시안을 따라요(D-28).
- 추천 대상 카드는 서버가 값을 줄 때만 보여요. 지금 상세 응답에는 이 값이 없어서 처음에는 안 보여요.

### ② "운영 중"은 서울 시간으로 판정하지만, 배지는 지금 숨겨요

![② "운영 중"은 서울 시간으로 판정하지만, 배지는 지금 숨겨요](images/overview-2.svg)

```text
예: 운영 시간 19:00 – 21:30 (서울 시간, 매 분)
배지 없음 ──┃ 운영 중 ┃── 배지 없음
       19:00 포함    21:30 제외
24:00        = 자정
종료 < 시작  → 자정 넘김 (전날 기간으로 판정)
시작 = 종료  → 배지 없음 (24:00 제외)
읽지 못함    → 배지 없음
기간         첫날 · 마지막 날 포함
지금 배지를 숨겨요 (D-24) · 휴무일은 판정하지 못해요
```

- 판정은 기간과 시작 · 종료 시각만 봐요. 휴무일 · 브레이크타임에도 "운영 중"이 뜰 수 있어서 배지를 숨겨 뒀어요(D-24).
- 판정 규칙과 배지 모양은 코드에 남아 있어요. 휴무 정보를 받으면 배지를 다시 켜고, 켜면 화면을 켜 둔 동안 매 분 다시 판정해요.
- 운영 시작 · 종료 시각 중 하나라도 없으면 운영 시간 줄이 없어요.

### 그림: 지금 iOS 상세와 바뀐 뒤 상세의 섹션

![지금 iOS 상세와 바뀐 뒤 상세의 섹션](images/wide-sections.svg)

```text
지금 iOS 상세와 바뀐 뒤 상세의 섹션

열: 지금 iOS · 바뀐 뒤

- 대표 이미지 (맨 위): 조회수 배지 → *+ 사진 번호 (현재 / 전체) (관리자 버튼은 오른쪽 위)
- 장소 (주소 줄): 도로명 한 줄 + 복사 → *지번 + 다르면 도로명 (Q3) (복사는 도로명 그대로)
- 기간 · 시간 (아이콘 줄): yy.MM.dd - yy.MM.dd → *yy.MM.dd ~ yy.MM.dd (HH:mm – HH:mm, 운영 중 배지는 숨김)
- 지도 (장소 아래): 없음 → *지도 미리보기 + 길찾기 (네이버지도)
- SNS (구분 띠 아래): SNS / 홈페이지 · 인스타 버튼 → *SNS · 홈페이지 · 출처 버튼 1개 (인스타그램 · X · 홈페이지)
- 소개 (SNS 아래): 본문만 → *팝업 소개 + 추천 대상 카드 (카드는 값이 올 때만)
- 비슷한 팝업 (가로 카드): 이런 팝업은 어때? → *이런 팝업은 어때요? + 더보기 (카드에 칩 · 기간)
- 근처 팝업 (가로 카드): 없음 → *이 근처 다른 팝업 + 더보기 (최대 10개)

* 굵은 테두리: 줄끼리 다른 곳

기준: PopupDetailFeatureView.swift (develop dd54a45) · 디자인 팝업 상세 v2 (개선안)
```

지도 · 추천 대상 카드 · SNS 줄 · 두 카드 목록은 보여 줄 값이 없으면 그 칸을 통째로 숨겨요. 그래서 좌표나 링크가 없는 팝업은 지금 화면과 거의 같게 보여요.

### ③ 근처 팝업은 비슷한 팝업과 같은 길로 받고, 없으면 그 섹션만 숨겨요

![③ 근처 팝업은 비슷한 팝업과 같은 길로 받고, 없으면 그 섹션만 숨겨요](images/overview-3.svg)

```text
상세 받음 ─→ 근처 팝업 요청
GET /api/v2/mobile/user/popups/{popupUuid}/nearby
앱은 좌표를 보내지 않음 · 가까운 순 최대 10개 · 반경 제한 없음
 ├─ 1개 이상   → 이 근처 다른 팝업 + 더보기 · 더보기 → 2열 목록
 └─ 0개 · 실패 → 섹션 숨김 (본문 · 비슷한 팝업 그대로)
```

- 반경 제한이 없어서 멀리 있는 팝업도 "이 근처 다른 팝업"에 나올 수 있어요.
- 카드를 누르면 그 팝업 상세가 쌓여요. 검색에서 연 상세도 똑같이 동작해요.

### ④ 응답에 없는 값은 그리지 않고 출처 버튼은 하나만 보여요

![④ 응답에 없는 값은 그리지 않고 출처 버튼은 하나만 보여요](images/overview-4.svg)

```text
instaPostUrl 하나 → 출처 버튼 1개
  instagram.com                 → 인스타그램
  x.com · twitter.com · x_+숫자 → X
  그 밖의 http(s)               → 홈페이지
  판별 못 함 · 빈 값            → SNS 줄 숨김
응답에 없는 값
  장소명 필드 없음              → 주소 줄 (Q3)
  recommendedAudience 없음      → 추천 대상 카드 숨김 (Q2)
```

- 디자인은 인스타그램과 지구본 버튼을 함께 그리지만, 응답에는 링크가 하나뿐이라 버튼도 하나예요(Q1). 홈페이지 버튼은 지구본 대신 집 모양 아이콘이에요(D-16).
- 전체 화면 사진 보기는 처음 범위에서 뺐어요(Q5). 그 뒤 develop의 기존 상세 모듈에 들어와서(#166) 13단계에서 V2로 옮겼어요(Q8 · D-27).

## 요약

지금 iOS 상세 화면은 운영 시간은 보여 주지만 지금 운영 중인지는 알려 주지 않아요. 지도 미리보기와 길찾기, 근처 팝업도 없어요. 지난달부터 서버가 X 게시물도 모으는데, iOS는 X 링크를 인스타 링크와 구분하지 못해요. Android는 같은 디자인을 먼저 구현했어요. 이번에 iOS도 상세 화면을 디자인 순서로 다시 배치하고, 서버가 운영에 올린 근처 팝업 API를 연결해요.

사용자가 상세를 열면 앱은 상세 정보를 먼저 받고, 이어서 조회 기록 · 비슷한 팝업 · 근처 팝업을 함께 요청해요. 근처 팝업이나 비슷한 팝업을 받지 못하거나 0개면 그 섹션만 숨겨요. 좌표가 없으면 지도 상자를 숨기고 길찾기 버튼을 주소 검색으로 바꿔요. 네이버지도가 깔려 있지 않으면 App Store의 네이버지도 페이지를 열어요.

### 범위

이번에 해요.

- 대표 이미지에 사진 번호를 넣고, 관리자 비활성화 버튼을 오른쪽 위로 옮겨요.
- 뒤로가기 버튼을 디자인처럼 흰 원형으로 바꿔요(위치는 Q7).
- 주소 줄, 기간 · 운영 시간 표기를 맞춰요. "운영 중" 판정 규칙을 넣고, 배지는 숨겨 둬요(D-24).
- 지도 미리보기와 네이버지도 길찾기를 넣어요.
- "팝업 소개" 제목과 추천 대상 카드를 넣어요. 카드는 서버가 값을 줄 때만 보여요.
- 출처에 맞는 SNS 버튼 하나(인스타그램 · X · 홈페이지)를 넣어요.
- 비슷한 팝업 카드 모양을 바꾸고, 근처 팝업 섹션과 더보기 목록 화면을 만들어요. 탭에서 연 상세와 검색에서 연 상세 모두예요.
- 스켈레톤 모양을 새 배치에 맞추고, 새 문구를 ko · en · ja로 넣어요.
- 새 상세 화면은 새 모듈 `PopupDetailFeatureV2`에 두고 앱은 이 모듈을 써요. 기존 `PopupDetailFeature`는 develop 상태 그대로 남겨요(D-15).
- 화면 모양은 Figma 시안(2432:8829)을 따르고, 시안의 선 아이콘을 V2 모듈에 넣어요. 지구본만 쓰지 않아요(D-16).
- 상세 화면 글자는 시안과 같은 Noto Sans KR로 그리고, 크기 · 굵기 · 행간 · 자간 · 색을 시안 값으로 맞춰요(D-20 · D-21 · D-22). 다른 화면 글자는 그대로예요.
- 여백 · 모서리 · 테두리 · 띠 색도 시안 값으로 맞추고, 팝업 이름은 두 줄이어도 줄 높이가 시안(36)과 같게 그려요(D-23).
- SNS 섹션을 소개 위로 옮기고, 지도 마커를 시안의 가게 동그라미와 이름표로 바꿔요(D-28).

이번에 하지 않아요.

- 공유 · 찜 · 조회 기록 동작과 실패 시 자동 재시도는 바꾸지 않아요.
- 전체 화면 사진 보기는 처음에 넣지 않았어요(Q5). develop의 기존 모듈에 들어온 뷰어(#166)를 13단계에서 V2로 옮겼어요(Q8 · D-27).
- 동영상 · 여러 장 게시물을 따로 보여 주지 않아요. 지금처럼 모두 사진으로 보여요.
- 네이버지도가 아닌 지도 앱은 넣지 않아요.
- 더보기 목록에 광고를 넣지 않아요.
- 응답에 없는 장소명과 홈페이지 링크를 따로 보여 주지 않아요.
- 휴무일 · 브레이크타임은 판정하지 않아요. 그래서 "운영 중" 배지를 화면에 그리지 않아요(D-24).
- 서버 · DB는 바꾸지 않아요.

### 남은 결정

Q1~Q7은 2026-12-08 체크리스트를 승인할 때 모두 추천대로 정했어요. Q8은 2026-12-09에 사용자가 옮기기로 정했어요. 남은 결정은 없어요.

- **Q8**: develop에 들어온 전체 화면 사진 보기(#166)를 V2 상세로 옮겼어요. 사진을 누르면 전체 화면에서 좌우로 넘기고 확대해 볼 수 있어요(D-27).

- **Q1**: SNS 줄에는 링크 종류에 맞는 버튼 하나만 보여요.
- **Q2**: 추천 대상 값을 미리 받을 수 있게 해 뒀어요. 서버가 `recommendedAudience`로 값을 넣는 날부터 카드가 보여요.
- **Q3**: 지번 주소를 첫 줄에, 도로명이 다르면 둘째 줄에 보여요. 복사는 도로명이에요.
- **Q4**: 카테고리 칩은 첫 값 하나만 보여요.
- **Q5**: 전체 화면 사진 보기는 이번 범위에서 빼고 후속 작업으로 남겨요.
- **Q6**: 앱 설정에 네이버지도 설치 확인 항목(`nmap`)을 더했어요.
- **Q7**: 흰 원형 뒤로가기 버튼은 화면 위에 고정돼요.

### 확인 못 한 것

- **X 링크 모양**: `x_` 값이 `x_https://x.com/...`인지 `x_<숫자>`인지 서버 계약을 확인하지 못했어요. 두 모양 다 처리하지만 다른 모양이면 SNS 줄이 숨겨져요. X에서 모은 팝업 한 건의 상세 응답을 서버에 요청해 확인해요.
- **추천 대상 필드 이름과 형식**: 상세 응답에 들어갈 때의 키 이름과 문구 형식을 몰라요. 이름이 다르면 카드가 안 보이고, 형식에 따라 디자인의 글머리표 모양과 달라질 수 있어요. 서버에 키 이름과 예시 문구를 받아요.
- **날짜 형식**: iOS 테스트 값은 `26.05.01`이고 Swagger는 `date` 형식이에요. iOS는 날짜를 읽지 못하면 오늘 날짜로 바꿔요. 형식이 다르면 기간이 오늘로 보이고, 배지를 다시 켰을 때 "운영 중"이 잘못 켜질 수 있어요. 운영 서버 상세 응답 한 건의 `startDate` · `openTime` 값을 확인해요.
- **스크롤 안 지도 뷰 성능**: 스크롤 안에 지도 뷰를 둘 때의 성능 자료를 찾지 못했어요. 라이트 모드는 iOS 문서에서 권장하지 않는다고 표시돼 있어요. 7단계 실기기에서 스크롤과 메모리를 확인해요.
- **본 앱의 지도 미리보기**: V2 Demo는 앱과 같은 지도 키 · 번들 ID로 시뮬레이터에서 지도와 마커가 그려지는 것을 봤어요. 본 앱은 로그인해야 상세에 갈 수 있어서 화면으로 보지 못했어요. 7단계 기기 확인에서 봐요.
- **좌표 범위**: Android는 위도 -90~90, 경도 -180~180, (0,0) 제외로 검사해요. 네이버 문서는 위도 31.43~44.35, 경도 122.37~132.00이라고 적었어요. 범위 밖 좌표면 네이버지도 길찾기가 실패할 수 있어요.
- **시안 아이콘의 출처**: Figma 시안(2432:8829)의 선 아이콘은 오픈소스 Lucide 아이콘(ISC 라이선스)과 모양이 같아요. 디자이너가 다른 출처에서 가져왔다면 라이선스가 달라질 수 있어요. 디자이너에게 출처를 확인해요.
- **시안과 다른 값**: 글자 · 여백 · 모서리 · 테두리 · 색은 시안과 같아요(D-20 · D-21 · D-22 · D-23). 시안을 따르지 않은 곳은 네 군데예요. SNS 줄은 시안 프레임 폭이 370이라 버튼이 화면 오른쪽 끝에서 40 떨어져 있는데, 다른 섹션처럼 20만 띄워요. 대표 이미지 · 포스터 자리의 색과 "[팝업 대표 이미지]" 글자는 시안의 자리표시라 그리지 않아요. 뒤로가기 버튼은 상단 바 왼쪽에 있어 가로 위치(16)는 같지만, 시안 프레임에는 상태 표시줄이 없어 세로 위치(24)는 맞출 수 없어요. 시안의 "운영 중" 배지는 D-24로 숨겨요. 12월 22일에 폭 390으로 그려 시안과 재 보니 상자 크기는 같고, 소수점 높이가 아래로 쌓여 맨 아래 카드 목록이 1.7pt 내려가 있어요. 글자 위치는 가장 큰 차이가 2.3pt예요.
- **시안 글자 상자의 행간 설정**: 시안에서 행간이 "auto"인 글자 상자는 글자 크기의 약 1.2배 높이예요. Figma 설정 화면은 직접 보지 못했어요. 고정 행간 글자는 시안 그림과 앱 화면의 글자 위치가 0.5pt 안에서 같았어요. "auto" 글자는 같은 상자 안에서 앱 글자가 시안보다 아래에 있어요. 소개 제목(20pt)이 1.0pt, 추천 상자 제목(13pt)이 0.7pt예요. Figma가 "auto" 상자 안에 글자를 놓는 기준을 확인하지 못해 아직 맞추지 않았어요(11단계 남은 항목).
- **앱 용량**: Noto Sans KR 가변 글꼴 파일(10.4MB)이 앱에 한 번 들어가요. zip 최고 압축으로 5.3MB여서 App Store 내려받기 크기는 그보다 적게 늘 것으로 봐요. 실제 App Store 크기는 재지 않았어요. 글꼴을 쓰는 글자만 남겨 줄이는 일은 후속 작업이에요(D-20).
- **지도 미리보기를 눌렀을 때**: 디자인 의도를 몰라요. Android는 동작이 없어서 iOS도 동작을 두지 않아요. 디자이너에게 확인해요.
- **동영상 응답**: 동영상 응답이 어떤 모양인지 확인하지 못했어요. 대표 이미지는 사진만 그려요. 서버 응답 예로 확인해요. 기본 페이지 점은 숨기고, 시뮬레이터 데모에서 점이 없는 것을 봤어요.
- **서버 경로 정리본**: 근처 팝업 경로는 서버가 공유한 모바일 API 정리본(40건)에 없어요. 경로 테스트의 기준 목록에 직접 더해요. 서버 정리본을 고칠지 서버에 알려요.

## 개념 정리

상세 화면이 쓰는 응답 값과 새로 생기는 판단 규칙이에요. 코드나 데이터 모양이 있는 개념은 표 아래에 실제 모양을 보여요.

| 개념 | 한 줄 뜻 | 이 기능에서 왜 필요한가 | 자세한 곳 |
| --- | --- | --- | --- |
| 상세 응답 | 팝업 하나를 감싸지 않고 바로 주는 응답이에요. 장소명 · 홈페이지 · 추천 대상 필드는 없어요 | 화면에 그릴 수 있는 값의 한계를 정해요 | 아래 코드 · 근거 3 |
| 출처 링크 (Android `PopupSource`) | `instaPostUrl` 하나(없으면 `instaPostId`)를 보고 인스타그램 · X · 홈페이지 중 하나로 정해요 | SNS 줄 버튼을 고르고, 판별하지 못하면 줄을 숨겨요 | 아래 코드 · 근거 2 |
| `x_` 접두사 | 서버가 X에서 모은 게시물의 post_url 앞에 붙여요. 최근 3개월 X 비율은 3.3%예요 | DB를 바꾸지 않고 X를 구분해요 | 근거 3 |
| 비슷한 팝업 (related) | `GET /api/v2/mobile/user/popups/{popupUuid}/related`가 주는 팝업 배열이에요 | "이런 팝업은 어때요?" 섹션이에요 | 근거 1 |
| 근처 팝업 경로 | `GET /api/v2/mobile/user/popups/{popupUuid}/nearby`예요. 앱은 좌표를 보내지 않고, 서버가 가까운 순으로 최대 10개를 줘요 | "이 근처 다른 팝업" 섹션이에요 | 아래 코드 · 근거 3 |
| 추천 대상 (`recommendedAudience`, DB `recommend_audience`) | null일 수 있는 문자열이에요. ETL이 `POST /api/v1/popup`으로 보내지만 아직 상세 응답에는 없어요 | 추천 대상 카드("이런 분께 추천해요")에 써요 | 근거 3 |
| 운영 중 | 서울 시간으로 기간 · 운영 시간 안인지 매 분 판정해요(D-4) | 운영 시간 줄의 배지에 써요. 배지는 지금 숨겨 둬요(D-24) | 근거 2 |
| 네이버지도 URL Scheme | `nmap://route/public`, `nmap://search`로 네이버지도를 열어요. `appname`에는 번들 ID를 넣어요 | 길찾기 버튼에 써요 | 아래 코드 · 근거 4 |
| 앱 설치 확인 목록 (`LSApplicationQueriesSchemes`) | 앱이 설치 여부를 물을 수 있는 스킴 목록이에요. 지금은 카카오 3개뿐이에요 | 여기에 `nmap`이 없으면 네이버지도 설치 확인이 안 돼요 | 아래 코드 · 근거 1 |
| 지도 미리보기 (`NMFMapView`) | 네이버 지도 SDK 뷰예요. 제스처를 끌 수 있어요 | 장소 아래 지도 상자에 써요 | 근거 4 |
| 더보기 목록 (Android `PopupCollectionList`) | 섹션 목록 전체를 2열로 보는 화면이에요 | 더보기를 누르면 열려요 | 근거 2 |
| 탭 공통 스택 (MainTab `Path`) | 탭에서 공통으로 쌓는 화면 종류예요. 검색은 따로 자기 스택을 가져요 | 더보기 목록을 쌓는 자리예요 | 아래 코드 · 근거 1 |
| 카테고리 칩 (`recommendList`) | 서버가 주는 카테고리 이름 목록이에요. 칩에는 첫 값을 써요(Q4) | 이름 위 칩과 카드 칩에 써요 | 근거 1 |

### 코드로 보는 개념

표의 개념 중 코드나 데이터 모양이 있는 것은 실제 모양을 아래에 보여요.

#### 상세 응답

상세 단건 조회가 감싸지 않고 바로 주는 팝업 하나예요.

```json
{
  "popupUuid": "popup-1", "name": "성수 팝업",
  "startDate": "26.05.01", "endDate": "26.05.31",
  "openTime": "10:00", "closeTime": "20:00",
  "address": "서울 성동구", "roadAddress": null, "region": "서울",
  "latitude": 37.544, "longitude": 127.055,
  "instaPostId": null, "instaPostUrl": null,
  "captionSummary": "요약", "imageUrlList": [], "mediaType": null,
  "favoriteCount": 12, "viewCount": 34, "isFavorited": true, "recommendList": null
}
```

- 값은 저장소의 테스트 값(`PopupRepositoryTests.swift:380`)이에요. 필드 목록은 Swagger `V2UserPopupResponseDto`와 같아요.
- 장소명 · 홈페이지 · `recommendedAudience` 필드가 없어요. 날짜 문자열의 실제 형식은 확인 못 한 것에 남겨요.

#### 출처 링크 (Android `PopupSource`)

링크 문자열 하나를 셋 중 하나로 바꿔요. 판별하지 못하면 결과가 없어요.

```swift
// 구현안 (Domain)
public enum PopupSourceLink: Hashable, Sendable {
    case instagram(URL)
    case x(URL)
    case website(URL)
}
```

```text
"https://www.instagram.com/p/abc"   → instagram
"https://x.com/poppang/status/1"    → x
"x_1234567890"                      → x  (https://x.com/i/web/status/1234567890)
"https://popup.example.com"         → website
"" · "abc" · "x_abc"                → 없음 (SNS 줄 숨김)
```

- 값은 예시예요. 판정 순서는 Android `PopupSourceLink.kt`를 따라요.
- 순서: 앞뒤 공백을 빼고 `x_`를 떼요 → 사용자 정보가 든 URL은 없음 → 호스트가 x.com · twitter.com이면 X → `x_`+숫자면 X → URL이 아니면 없음 → `x_`로 시작했는데 X가 아니면 없음 → 호스트가 instagram.com이면 인스타그램 → 그 밖의 http(s)면 홈페이지예요.

#### 근처 팝업 경로

비슷한 팝업과 같은 모양의 경로예요. 쿼리 값은 없어요.

```swift
// 지금 (V2PopupAPI.swift:16-17, 51-52)
case related(popupUuid: String)
case .related(let popupUuid):
    return "/user/popups/\(popupUuid)/related"

// 구현안
case nearby(popupUuid: String)
case .nearby(let popupUuid):
    return "/user/popups/\(popupUuid)/nearby"
```

- 실제 호출 주소 앞에는 `/api/v2/mobile`이 붙어요(`BaseAPI.swift:5-9`).
- 서버는 기준 좌표를 지금 팝업에서 잡고, 좌표가 없으면 빈 배열을 줘요(Swagger 설명).

#### 네이버지도 URL Scheme

좌표가 있으면 길찾기, 없으면 주소 검색 URL을 만들어요.

```text
nmap://route/public?dlat=37.544&dlng=127.055&dname=%EC%84%B1%EC%88%98%20%ED%8C%9D%EC%97%85&appname=kr.co.poppang.PopPang
nmap://search?query=%EC%84%9C%EC%9A%B8%20%EC%84%B1%EB%8F%99%EA%B5%AC&appname=kr.co.poppang.PopPang
```

- 값은 예시예요. 좌표와 이름은 테스트 값, 번들 ID는 `localization.md:132`에서 가져왔어요.
- `dname`과 `query`는 URL 인코딩해요. 출발지를 빼면 현재 위치에서 출발해요. 미설치일 때는 App Store `id311867728`을 열어요.

#### 앱 설치 확인 목록 (`LSApplicationQueriesSchemes`)

앱 Info.plist 설정이에요. 지금 목록에 한 줄을 더해요.

```swift
// Projects/App/Project.swift:49-53 (지금) + 구현안 한 줄
"LSApplicationQueriesSchemes": [
    "kakaokompassauth",
    "kakaolink",
    "kakaoplus",
    "nmap", // 구현안 (Q6)
],
```

- Info.plist 변경이라 승인 대상이에요(`AGENTS.md` 4장).

#### 탭 공통 스택 (MainTab `Path`)

탭에서 공통으로 쌓는 화면 종류에 더보기 목록을 더해요.

```swift
// MainTabFeature.swift:198-207 (지금, 일부) + 구현안
@Reducer
public enum Path {
    case popupRequestManagement(PopPangRNFeature)
    case homeComingPopupDetail(HomeComingPopupDetailDestinationFeature)
    case popupDetail(PopupDetailDestinationFeature)
    case reviewDetail(ReviewFeature)
    // ...
    case popupCollection(PopupCollectionFeature) // 구현안
}
```

- 검색 스택(`SearchDestinationFeature.Path`)에도 같은 case를 더해요. 두 곳 모두 상태 비교 함수(`pathStatesEqual`)에 새 case를 넣어야 해요(`MainTabFeature.swift:124-140, 557-569`).

## 요구사항과 동작

상세 화면의 섹션마다 언제 보이고 무엇을 하는지예요. 결정 칸은 그 동작을 정한 결정이나 남은 질문이에요.

<details>
<summary>요구사항 표 보기 (R1~R18)</summary>

| 번호 | 조건 | 결과 | 예외 · 비고 | 결정 |
| --- | --- | --- | --- | --- |
| R1 | 사진이 1장 이상이에요 | 대표 이미지 오른쪽 아래에 "현재 / 전체" 번호가 보이고 넘기면 바뀌어요. 왼쪽 아래 "N명이 봤어요" 배지는 그대로예요 | 1장이어도 "1 / 1"이에요. 0장이면 번호가 없어요. 기본 페이지 점은 숨겨요 | D-10 |
| R2 | 관리자 계정이에요 | 비활성화 버튼이 대표 이미지 오른쪽 위에 있어요. 비활성화하면 상세가 닫혀요 | 일반 사용자에게는 버튼이 없어요 | D-9, D-8 |
| R3 | 상세를 받았어요 | 이름 위에 카테고리 칩이 보여요 | 카테고리 목록이 비면 칩이 없어요 | Q4, D-11 |
| R4 | 주소가 있어요 | 위치 아이콘, 주소 줄, 복사 버튼이 보여요. 복사하면 도로명(없으면 지번)이 복사되고 "복사되었습니다."가 1.5초 보여요 | 장소명 필드가 없어요. 줄 구성은 Q3을 따라요. 주소가 비면 줄과 복사 버튼이 없어요 | Q3 |
| R5 | 상세를 받았어요 | 달력 아이콘과 "yy.MM.dd ~ yy.MM.dd"가 보여요 | 구분자는 "~"예요 | D-12 |
| R6 | 운영 시작 · 종료 시각이 둘 다 있어요 | 시계 아이콘과 "HH:mm – HH:mm"이 보여요. "운영 중" 배지는 숨겨 둬서 보이지 않아요 | 판정 규칙(D-4)은 남겨 둬요. 배지를 다시 켜면 서울 시간으로 매 분 판정해 운영 중일 때만 줄 오른쪽에 붙어요. 시각이 하나라도 없으면 줄이 없어요 | D-4, D-24 |
| R7 | 좌표가 유효해요(위도 -90~90, 경도 -180~180, (0,0)이 아님) | 지도 미리보기 상자가 보여요. 마커 하나, 줌 15이고 움직이지 않아요 | 좌표가 무효면 상자를 숨겨요. 눌러도 동작이 없어요 | D-5 |
| R8 | 길찾기 버튼을 눌렀어요 | 좌표가 유효하면 네이버지도 대중교통 길찾기를 열어요(목적지 = 팝업 이름). 좌표가 무효하고 주소가 있으면 "지도 앱에서 주소 검색"으로 네이버지도 검색을 열어요 | 좌표와 주소가 다 없으면 버튼이 없어요. 네이버지도가 없으면 App Store 네이버지도 페이지를 열어요 | D-6, Q6 |
| R9 | 소개 본문이나 추천 대상이 있어요 | "팝업 소개" 제목과 본문이 보여요 | 둘 다 비면 섹션을 숨겨요 | D-13 |
| R10 | 추천 대상에서 앞뒤 공백을 뺀 값이 있어요 | 소개 아래에 "이런 분께 추천해요" 테두리 카드와 문구가 보여요 | 지금 응답에는 없어서 카드가 안 보여요. 줄바꿈은 그대로 둬요 | Q2, D-13 |
| R11 | 출처 링크를 판별했어요 | "SNS · 홈페이지" 제목 오른쪽에 출처 버튼 하나(인스타그램 · X · 홈페이지)가 보여요. 누르면 링크를 열어요 | 값이 비었거나 판별하지 못하면 섹션을 숨겨요. X는 글자 "X" 버튼이에요 | Q1, D-3 |
| R12 | 비슷한 팝업이 1개 이상이에요 | "이런 팝업은 어때요?", "더보기", 가로 카드(포스터, 칩, 이름, "MM.dd ~ MM.dd")가 보여요 | 0개거나 실패하면 숨겨요. 비슷한 팝업이나 근처 팝업이 하나라도 있으면 그 위에 구분 띠를 하나 둬요 | D-12 |
| R13 | 상세를 받았어요 | 근처 팝업 목록을 받아 비슷한 팝업 아래에 "이 근처 다른 팝업"과 "더보기"로, 같은 카드 모양으로 보여요 | 서버는 지금 팝업을 빼고 오늘 진행 중인 팝업을 가까운 순으로 최대 10개 줘요. 반경 제한이 없어서 멀리 있는 팝업도 나올 수 있어요. 기준 좌표가 없으면 빈 배열이에요. 0개거나 실패하면 숨겨요 | D-1, D-2 |
| R14 | 비슷한 팝업 · 근처 팝업 · 더보기 목록의 카드를 눌렀어요 | 그 팝업 상세가 스택에 쌓여요 | 상세 → 카드 → 상세를 반복할 수 있어요 | D-8 |
| R15 | "더보기"를 눌렀어요 | 새 목록 화면이 열려요. 제목은 섹션 제목이고, 2열 격자에 서버가 준 순서 그대로 보여요. 뒤로 가면 상세로 돌아와요 | 다시 요청하지 않고 상세가 받은 목록을 써요 | D-7 |
| R16 | 검색 화면에서 상세를 열었어요 | R14 · R15가 검색 스택 안에서 똑같이 동작해요 | 탭에서 연 상세는 탭 공통 스택, 검색에서 연 상세는 검색 스택을 써요 | D-7 |
| R17 | 새 문구를 넣어요 | ko · en · ja로 넣어요 | en · ja는 검토 전(needs_review)으로 표시해요 | D-14 |
| R18 | 상세를 열었어요 | 왼쪽 위에 흰 원형 뒤로가기 버튼이 보이고, 누르면 이전 화면으로 돌아가요 | 스크롤할 때 고정할지 함께 사라질지는 Q7을 따라요 | Q7 |

</details>

길찾기 버튼은 좌표와 주소에 따라 문구와 여는 곳이 달라요.

![길찾기 버튼이 네이버지도를 여는 순서](images/wide-directions.svg)

```text
길찾기 버튼이 네이버지도를 여는 순서

1. 상세를 받음 (좌표 · 주소 확인)
   → 좌표가 유효하면
2. 길찾기 URL 만들기 (nmap://route/public)
   → 버튼 보임
3. 길찾기 버튼 탭 (지도 앱으로 길찾기)
   → 탭
4. 설치 확인 (nmap 스킴을 열 수 있나)
   → 설치됨
5. 네이버지도 열림 (목적지 = 팝업 이름)
①에서 갈라짐: 좌표 무효 · 주소 있음 — 주소 검색 URL(nmap://search)로 만들어요
②에서 갈라짐: 좌표 · 주소 둘 다 없음 — URL이 없어 버튼을 그리지 않아요
④에서 갈라짐: 설치 안 됨 — App Store 네이버지도 id311867728을 열어요

기준: Android PopupDetailLinks.kt (main 7cef3a8) · 네이버 지도 URL Scheme 문서
```

좌표가 무효하고 주소만 있으면 버튼 문구가 "지도 앱에서 주소 검색"으로 바뀌어요. 설치 확인은 앱 설정에 `nmap`이 있어야 동작해요(Q6). 위도 · 경도 유효 범위는 Android와 네이버 문서가 달라서 확인 못 한 것에 남겨요.

## 화면 · 흐름

![팝업 상세 v2 개선 화면 흐름](images/popup-detail-v2-improvement-flow-board.png)

- **S1. 팝업 상세 (위)**: 대표 이미지, 카테고리 칩, 이름, 주소 줄, 기간, 운영 시간과 "운영 중" 배지(지금은 D-24로 숨김), 지도 미리보기, 길찾기 버튼이에요. 색은 `UIConstants.swift:13-35`, 칩은 `PopupCategoryTag.swift`, 조회수 배지는 `PopupDetailFeatureView.swift:242-251` 값을 따랐어요.
- **S2. 팝업 상세 (아래로 스크롤)**: 팝업 소개와 추천 대상 카드, SNS 줄, 비슷한 팝업과 근처 팝업 카드 목록, 하단 공유 · 찜이에요. 보드는 D-16 전에 그려서 하단 막대가 옛 모양이에요. 지금 하단 막대는 Figma 시안(2432:8946)의 높이 60 주황 버튼과 30pt 하트예요.
- **S3. 더보기 목록 (새 화면)**: 뒤로가기와 가운데 제목, 2열 격자예요. 카드를 누르면 그 팝업 상세(S1)가 쌓여요.
- **S4. 네이버지도 (외부 앱)**: 앱 밖 화면이라 모양은 예시예요. 미설치면 App Store가 열려요.
- 팝업 이름 · 주소 · 문구 값은 예시예요. 원본은 `images/flow-board/`(명세와 화면 조각)이고, 디자인 캔버스는 만들지 않았어요.

## 구현 설계

![팝업 상세 v2 개선 구현 아키텍처 변경(안)](images/popup-detail-v2-improvement-arch-plan.svg)

```text
범례 (안): + 추가   ~ 변경   - 삭제   (그대로) 바꾸지 않고 씀   지운 멤버는 [-…-]

App                          ~ Project.swift (App)  LSApplicationQueriesSchemes에 nmap (Q6)
Features MainTabFeature      ~ MainTabFeature · View  탭 공통 Path에 popupCollection · pathStatesEqual · 목록 destination
                             ~ SearchDestinationFeature  검색 Path에 popupCollection · pathStatesEqual · reducePathAction
                             ~ PopupDetailDestinationFeature  상세 delegate → push · 닫기 · [-relatedPopupSelected-]
Features PopupDetailFeature  ~ PopupDetailFeature · View  근처 목록 · 카드 선택 · 더보기 delegate · [-화면 전환 closure 3개-]
                             + 상세 섹션 뷰 · PopupPosterCard  대표 이미지 · 방문 정보 · 소개 · SNS · 카드 목록
                             + PopupLocationMapView  NMFMapView, 제스처 끔, 마커 1
                             + PopupOpenStatus · NaverMapLink  운영 중 판정 · nmap URL
                             + PopupCollectionFeature · View  더보기 2열 목록
                             + PopupCollectionKind  related · nearby
                             ~ PopupDetailClient  + getNearbyPopupList
                             ~ PopupDetailSkeletonView  새 배치에 맞춤
                             ~ Localizable.xcstrings  새 문구 ko · en · ja
                             ~ PopupDetailFeatureDemoApp.swift  closure 인자 삭제, 근처 데모 값
Domain                       ~ PopupUsecaseProtocol · Impl  + getNearbyPopupList
                             ~ PopupRepositoryProtocol  + getNearbyPopupList
                             ~ PopupDetail  + sourceLink · + recommendedAudience (Q2)
                             + PopupSourceLink  instagram · x · website
Data                         ~ PopupRepositoryImpl  + getNearbyPopupList
                             ~ V2PopupAPI  + nearby /user/popups/{uuid}/nearby
                             ~ PopupDetailDTO · PopupFieldMapping  출처 판별 매핑 · + recommendedAudience (Q2)
Shared                       ~ PPColor (DSKit)  필요할 때 배지 배경 토큰 추가
                             (그대로) NMapsMap (ThirdParty)  Project.swift 그대로
                             (그대로) PopPangListKit (ThirdParty)  VerticalGridLayout 2열
테스트                       ~ MobileAPIRouteTests · PopupRepositoryTests  nearby 경로(40 → 41건) · 응답
                             + PopupDetailMappingTests  출처 판별 · 추천 대상
                             ~ PopupDetailFeatureTests  근처 · 카드 선택 · 더보기 · 비활성화
                             + PopupOpenStatusTests · NaverMapLinkTests  운영 중 · 길찾기 URL
                             + PopupCollectionFeatureTests  카드 선택 delegate
                             ~ MainTabFeatureTests  더보기 · 카드 선택 push (탭 · 검색)

흐름: MainTabFeature · View → PopupDetailDestinationFeature(path delegate), MainTabFeature · View → PopupCollectionFeature · View(push), SearchDestinationFeature → PopupCollectionFeature · View(push), PopupDetailDestinationFeature → PopupDetailFeature · View(Scope), PopupDetailFeature · View → 상세 섹션 뷰 · PopupPosterCard(배치), 상세 섹션 뷰 · PopupPosterCard → PopupLocationMapView(지도 상자), 상세 섹션 뷰 · PopupPosterCard → PopupOpenStatus · NaverMapLink(판정 · URL), PopupDetailFeature · View → PopupDetailClient(근처 · 연관), PopupDetailClient → PopupUsecaseProtocol · Impl(근처 조회), PopupUsecaseProtocol · Impl → PopupRepositoryProtocol(위임), PopupRepositoryImpl → PopupRepositoryProtocol(채택), PopupRepositoryImpl → V2PopupAPI(asyncRequest), PopupDetailDTO · PopupFieldMapping → PopupDetail(toEntity), PopupDetailDTO · PopupFieldMapping → PopupSourceLink(출처 판별), PopupLocationMapView → NMapsMap (ThirdParty)(지도), PopupCollectionFeature · View → PopPangListKit (ThirdParty)(격자)
```

- 새 상세 화면은 새 모듈 `PopupDetailFeatureV2`에 있고, MainTab은 이 모듈에 의존해요(D-15). 기존 `PopupDetailFeature`는 develop 상태 그대로이고 어느 모듈도 의존하지 않아요.
- 새 모듈도 기존 상세 모듈처럼 ThirdParty를 거쳐 네이버 지도 SDK와 PopPangListKit을 링크해요(`ThirdParty/Project.swift:26,28`). 외부 SDK 의존성은 그대로예요.
- 근처 팝업은 비슷한 팝업이 지나는 길(API → Repository → Usecase → 상세 Client → reducer)을 그대로 따라요.
- 출처 판별은 Data 계층의 매핑에서 하고, Domain에는 결과 타입만 둬요. 운영 중 판정과 길찾기 URL은 상세 모듈 안의 순수 함수로 두고 테스트해요.
- 더보기 목록은 상세 모듈 안의 새 reducer예요. 쌓는 일은 탭 공통 스택과 검색 스택이 해요.

<details>
<summary>레이어별 변경 파일 보기</summary>

| 레이어 | 추가 | 변경 | 그대로 씀 |
| --- | --- | --- | --- |
| App | — | `Project.swift`의 `LSApplicationQueriesSchemes`에 `nmap`(Q6) | `AppSDKInitializer`의 지도 인증(`0. AppSDKInitializer.swift:30`) |
| Features · MainTabFeature | — | `MainTabFeature`(Path `popupCollection`, `reducePathAction`, `pathStatesEqual`), `SearchDestinationFeature`(Path `popupCollection`, `pathStatesEqual`, `reducePathAction`), `PopupDetailDestinationFeature`(새 delegate 연결, `relatedPopupSelected` 삭제), `MainTabFeatureView`(목록 destination 두 곳, 상세 호출의 closure 인자 삭제), `Project.swift` · `MainTabFeatureDependencies`(의존성 · import를 `PopupDetailFeatureV2`로, D-15) | `MainTabFeatureDependencies`의 `.live` 모양(`:38,55`) |
| Features · PopupDetailFeatureV2 (D-15) | `PopupCollectionFeature` · View, `PopupPosterCard`, 섹션 뷰(대표 이미지 · 방문 정보 · 소개 · SNS · 카드 목록), `PopupLocationMapView`, `PopupOpenStatus`, `NaverMapLink`, `PopupCollectionKind`(모두 구현안 이름) | `PopupDetailFeature`(근처 상태, 카드 선택 · 더보기 · 비활성화 · 리뷰 delegate), `PopupDetailFeatureView`(배치 교체, 화면 전환 closure 삭제), `PopupDetailClient`(`getNearbyPopupList`), `PopupDetailSkeletonView`, `Localizable.xcstrings`, Demo 앱 | `KakaoShareManager`, 찜 · 조회 기록 · 자동 재시도 |
| Domain | `PopupSourceLink`(구현안) | `PopupDetail`(`sourceLink`, `recommendedAudience`), `PopupRepositoryProtocol`, `PopupUsecaseProtocol` · `Impl`(`getNearbyPopupList`) | `Popup` |
| Data | — | `V2PopupAPI`(`.nearby`), `PopupRepositoryImpl`, `PopupDetailDTO`(`recommendedAudience`), `PopupFieldMapping`(`PopupDTO.swift` 안, 출처 판별) | `PopupDTO.toEntity()` |
| Shared | — | DSKit `PPColor.swift`(필요할 때 배지 배경 토큰), `design-system.md` | ThirdParty(NMapsMap, PopPangListKit), `PopupCategoryTag`, Core `DateFormatter.popupDateFormat` |
| 테스트 | `PopupDetailMappingTests`, `PopupOpenStatusTests`, `NaverMapLinkTests`, `PopupCollectionFeatureTests` | `MobileAPIRouteTests`, `PopupRepositoryTests`, `PopupDetailFeatureTests`, `MainTabFeatureTests` | — |
| 문서 | — | `api-v2-migration.md`, `architecture.md`, `tca-navigation.md`, `poppang-listkit.md`, `design-system.md`, `testing.md`, `Tuist/Package.swift` 주석 | — |

D-15에 따라 PopupDetailFeatureV2 줄의 파일은 모두 새 모듈에 있어요. 변경 칸의 파일은 기존 모듈 파일을 복사해 고친 것이고, 기존 모듈 파일은 그대로예요.

</details>

<details>
<summary>되돌리기 어려운 선택과 대안 보기</summary>

**D-2 근처 팝업 함수 모양** (Domain 공개 계약)

- A(추천): `getNearbyPopupList(popupUuid:) async throws -> [Popup]`를 Repository · Usecase · Client에 따로 둬요. 비슷한 팝업(`getRelatedPopupList`, `PopupRepositoryImpl.swift:144`)과 같은 모양이고 실패가 섞이지 않아요.
- B: `getPopupCollection(kind:popupUuid:)` 하나로 합쳐요. 멤버는 줄지만 종류 enum이 Domain 계약에 들어가고 경로 분기가 Data로 내려가요.
- C: Client가 비슷한 팝업과 근처 팝업을 한 번에 묶어 돌려줘요. 한쪽이 실패하면 다른 쪽도 숨겨져요. Android는 따로 처리해요(`ContentDetail.kt:47-52`).

**D-3 출처 판별 자리** (Domain 모델 모양)

- A(추천): Data `PopupFieldMapping`에서 판별해 `PopupDetail.sourceLink`로 넘겨요. 도로명 대체 · mediaType 변환과 같은 자리(`PopupDTO.swift:59-75`)이고, CI가 도는 Data 테스트로 검사해요.
- B: Domain의 계산 프로퍼티로 둬요. Domain에는 테스트 타깃이 없어요.
- C: 상세 모듈 안 helper로 둬요. feature 테스트는 CI에서 돌지 않아요.

**D-5 지도 미리보기**

- A(추천): 상세 모듈 안에 `NMFMapView` 래퍼를 둬요. SDK와 인증이 이미 있고, 모듈 설정을 바꾸지 않으며, 키와 요금이 늘지 않아요. 스크롤 안 성능은 확인하지 못했어요.
- B: 네이버 Static Map API 이미지를 써요. 가볍지만 API 키를 헤더로 보내야 해서 키가 앱에 들어가요. 무료 한도와 과금 조건은 검색 요약으로만 봤고 원문은 확인하지 못했어요.
- C: `MKMapSnapshotter`를 써요. 키가 필요 없지만 Apple 지도라 길찾기(네이버)와 지도 모양이 다르고, 국내 데이터 품질 자료가 없어요.
- 뺀 안: MapFeatureV2의 `NaverMapView`는 그 모듈 안에서만 쓰는 싱글턴이고, feature끼리는 서로 의존하지 않아요(`NaverMapSupport.swift:8,28`).

**D-7 더보기 화면 띄우는 방식**

- A(추천): 탭 공통 스택 · 검색 스택에 `popupCollection`을 쌓아요. 화면 전환은 상위 화면의 스택으로만 하고, 같은 화면이 쌓이면 스택 방식이에요(`tca-navigation.md`).
- B: Android처럼 상세 화면 안에서 목록으로 바꿔 그려요. 뒤로가기와 스크롤 복원을 상세 상태가 떠안아요. Android도 이 방식에서 뒤 화면이 비치는 문제를 고쳤어요(`ff99580`).
- C: 시트로 띄워요. 카드를 누르면 시트를 닫고 상세를 쌓는 두 단계 전환이 필요해요.

**Q2의 데이터 모양**

- A(추천): DTO와 Domain에 `recommendedAudience: String?`를 두고, 앞뒤 공백을 뺀 값이 비면 `nil`로 둬요.
- B: 줄 단위 `[String]`으로 나눠요. 문구 형식을 몰라서 아직 일러요.
- C: 응답에 생길 때 추가해요. 그때 앱 업데이트가 필요해요.

</details>

<details>
<summary>데이터 · API · 상태 설계 보기</summary>

```swift
// PopupDetailFeature (구현안)
// State
var nearbyPopupList: [Popup] = []
// Action
case nearbyPopupListLoaded([Popup])
case popupTapped(popupUuid: String)
case moreTapped(PopupCollectionKind)
// Delegate
case popupSelected(popupUuid: String)
case moreTapped(kind: PopupCollectionKind, popups: [Popup])
case deactivated
case reviewsTapped([Review])

// PopupCollectionFeature (구현안)
// State: kind, popups / Action: popupTapped(popupUuid:), delegate(.popupSelected(popupUuid:))

// PopupDetailDestinationFeature.Delegate (구현안 추가)
case showPopupCollection(kind: PopupCollectionKind, popups: [Popup])
```

- `detailLoaded`가 합쳐 보내는 요청에 근처 팝업 불러오기를 더해요(`PopupDetailFeature.swift:81-89`). 실패하면 비슷한 팝업과 똑같이 `errorMessage`에만 담고 목록은 비워 둬요(`:199-207`).
- `PopupDetailClient` 생성자의 `getNearbyPopupList`에는 기본값 `{ _ in [] }`를 둬요. 생성하는 곳은 client, Demo, 테스트 세 곳뿐이에요(`PopupDetailClient.swift:69`, `PopupDetailFeatureDemoApp.swift:73`, `PopupDetailFeatureTests.swift:237`).
- 비활성화가 끝나면 지금은 화면이 `didDeactivate` 변화를 보고 closure를 불러요(`PopupDetailFeatureView.swift:109-112`). reducer가 성공할 때 `delegate(.deactivated)`를 보내고 상위 화면이 닫아요.
- 운영 중 날짜 비교에 주의해야 해요. `popupDateFormat`은 시간대를 정하지 않아 기기 시간대로 날짜를 읽어요(`DateFormatter+Core.swift:4-9`). 그래서 시작일 · 종료일은 기기 달력으로 연 · 월 · 일을 꺼내고, 현재 시각은 서울 달력으로 꺼내 비교해요.
- 길찾기는 화면에서 `canOpenURL`로 설치를 확인한 뒤 열어요. 지금 인스타 링크는 설치 확인 없이 SwiftUI `openURL`로만 열어요(`PopupDetailFeatureView.swift:411`). URL 만들기는 `NaverMapLink`가 맡고 테스트로 검사해요. `appname`은 `Bundle.main.bundleIdentifier`예요.
- 사진 번호와 운영 중 갱신은 화면 안 상태로 처리해요(`TabView(selection:)`, `TimelineView(.everyMinute)`).
- 뒤로가기 · 조회수 · 주소 · 기간 · 운영 시간 · 복사 · 길찾기 · 더보기 · 인스타그램 아이콘은 Figma 시안(2432:8829)의 선 아이콘이에요. V2 모듈 에셋(`Resources/Assets.xcassets/Icon`, 템플릿 이미지)에 두고 `PopupDetailIcon`으로 그려요(D-16). 웹 주소 출처는 DSKit `homepage`(집 모양)이고 지구본은 쓰지 않아요. X는 Android처럼 글자 "X"예요.
- PopPangListKit은 같은 id가 두 번 오면 Debug assertion이 날 수 있어요(`poppang-listkit.md:335`). 그래서 목록 화면에 넣기 전에 `popupUuid`가 겹치면 처음 것만 남겨요.
- 목록 화면의 탭바 처리는 상세와 같은 `hidesSystemTabBar` 값을 따라요. 탭 공통 스택은 false, 검색 스택은 true예요(`MainTabFeature.swift:458-475, 611-622`).
- 새 파일은 Tuist glob(`Sources/**`, `Tests/**`)으로 잡혀서 `make regen` 뒤에야 빌드에 들어가요.

</details>

더보기와 카드 선택은 상세 화면이 직접 화면을 열지 않고, 상위 화면이 스택을 바꿔요.

![더보기와 카드 선택이 화면 사이에 넘기는 값](images/wide-more.svg)

```text
더보기와 카드 선택이 화면 사이에 넘기는 값

- PopupDetailFeature (팝업 상세)
- PopupDetailDestination (Feature · 상세 감싸개)
- MainTabFeature (탭 공통 Path)
- PopupCollectionFeature (더보기 목록 (새 화면))

① PopupDetailFeature → PopupDetailDestination: moreTapped
   kind · popups
② PopupDetailDestination → MainTabFeature: showPopupCollection
   kind · popups
③ MainTabFeature → PopupCollectionFeature: push popupCollection
   목록을 다시 받지 않아요
④ PopupCollectionFeature → MainTabFeature: popupSelected
   popupUuid
⑤ MainTabFeature ⇢ PopupDetailDestination: push popupDetail
   popupUuid

기준: MainTabFeature.swift (develop dd54a45) · tca-navigation.md
```

검색에서 연 상세는 MainTabFeature 대신 SearchDestinationFeature가 같은 일을 해요. 목록은 다시 요청하지 않고 상세가 받은 배열을 그대로 넘겨서, 네트워크가 끊겨도 더보기 화면은 열려요.

## 결정과 질문

### 결정

| 번호 | 결정 | 이유 |
| --- | --- | --- |
| D-1 | 근처 팝업은 상세를 받은 뒤 조회 기록 · 비슷한 팝업과 함께 따로 요청해요. 실패하거나 0개면 그 섹션만 숨겨요 | 한쪽 실패가 본문이나 다른 섹션에 번지지 않아요. Android도 같아요 |
| D-2 | 근처 팝업은 비슷한 팝업과 같은 길로 따로 받아요 | 이미 있는 길을 따라서 계약 · 테스트 · 의존성 주입 변경이 가장 작아요 |
| D-3 | 링크 종류는 앱이 응답을 받을 때 한 번 판별하고, 화면은 결과(인스타그램 · X · 홈페이지 · 없음)만 받아요. 판별 규칙은 Android와 같아요 | `x_` 접두사는 서버의 전달 형식이라 데이터를 받는 쪽에서 풀고, CI가 도는 테스트로 지켜요 |
| D-4 | "운영 중"은 서울 시간으로 매 분 판정해요. 기간 첫날 · 마지막 날을 포함하고, 시작 시각은 포함 · 종료 시각은 제외해요. 종료 24:00은 자정, 종료가 시작보다 이르면 자정을 넘긴 운영이에요. 시작과 종료가 같거나(24:00 제외) 시각을 읽지 못하면 운영 중이 아니에요 | 두 앱이 같은 순간에 같은 배지를 보여 줘요. 다만 날짜를 읽지 못하는 응답이면 두 앱 결과가 달라질 수 있어요(확인 못 한 것) |
| D-5 | 지도 미리보기는 앱이 이미 쓰는 네이버 지도로 그리고, 움직이지 않게 마커 하나와 줌 15로 보여요. 눌러도 동작이 없어요 | 지도 키와 요금이 늘지 않아요. 지도 탭의 지도는 그 화면 전용이라 가져다 쓸 수 없어요 |
| D-6 | 길찾기는 네이버지도 하나만 열어요. 좌표가 유효하면 대중교통 길찾기, 아니면 주소 검색이고, 둘 다 없으면 버튼을 숨겨요. 네이버지도가 없으면 App Store를 열어요 | 팀이 네이버지도로 정했고, Android와 네이버 공식 예시가 같은 순서예요 |
| D-7 | 더보기는 상세를 연 쪽의 스택(탭 공통 또는 검색)에 새 목록 화면을 쌓고, 상세가 받은 목록을 2열로 보여요 | 화면 전환은 상위 화면의 스택으로만 한다는 프로젝트 규칙과 맞아요. 근처 팝업은 최대 10개라 다시 요청할 필요가 없어요 |
| D-8 | 상세 화면의 화면 전환(카드 선택, 비활성화 뒤 닫기, 리뷰 보기)은 모두 상위 화면에 알리고, 상위 화면이 화면을 바꿔요. 리뷰 섹션은 지금 꺼져 있어서 보이는 동작은 같아요 | 남은 화면 전환 closure는 그 화면을 고칠 때 바꾼다는 프로젝트 규칙이에요 |
| D-9 | 관리자 비활성화 버튼을 대표 이미지 오른쪽 위로 옮기고, 오른쪽 아래에는 사진 번호를 둬요 | 디자인의 사진 번호 자리와 지금 버튼 자리가 겹쳐요. Android도 옮겼어요 |
| D-10 | 사진 번호는 1장 이상이면 "현재 / 전체"로 보이고 0장이면 숨겨요. 기본 페이지 점은 숨겨요 | Android와 같고, 같은 정보를 두 번 보여 주지 않아요 |
| D-11 | 고치는 섹션은 디자인 시스템 토큰과 기존 칩 모양으로 그려요. 토큰에 없는 색은 DSKit에 토큰을 먼저 더하고, DSKit에 없는 아이콘은 시스템 아이콘을 써요. 아이콘 부분은 대체됨: D-16 | 새로 쓰거나 고치는 화면은 토큰을 쓰는 디자인 시스템 규칙이에요 |
| D-12 | 기간은 "yy.MM.dd ~ yy.MM.dd", 운영 시간은 "HH:mm – HH:mm", 카드 기간은 "MM.dd ~ MM.dd"로 보여요 | 디자인 표기와 Android 형식이 이 모양이에요 |
| D-13 | 추천 대상 문구는 받은 그대로 한 덩어리로 보여 주고 줄바꿈만 살려요. 한 덩어리 부분은 대체됨: D-23 | 문구 형식(글머리표 포함 여부)을 아직 몰라요. Android도 같아요 |
| D-14 | 새 문구는 상세 화면 문구 목록에 ko · en · ja로 넣고, en · ja는 검토 전으로 표시해요 | 다국어 문구 규칙이에요 |
| D-15 | 새 상세 화면은 새 모듈 `PopupDetailFeatureV2`에 두고 MainTab이 이 모듈을 써요. 기존 `PopupDetailFeature`는 develop 상태로 되돌려 남기고 앱에서 쓰지 않아요. 타입 이름은 그대로이고 타깃 · 번들 ID에만 V2(`.v2`)를 붙여요 | 정한 사람: 사용자(2026-12-08 요청 "팝업상세모듈 지금꺼 두고 v버전 높인 새로운 모듈 하나만들어서 진행해"). 홈 · 달력 · 지도 · 인증 · 온보딩의 V2 모듈과 같은 방식이라, 문제가 생기면 MainTab 의존성만 되돌리면 돼요 |
| D-16 | 상세 화면 모양은 Figma 시안 「팝업 상세 v2 (개선안)」(2432:8829)을 따라요. 아이콘은 시안의 선 아이콘 9개를 V2 모듈 에셋으로 넣고, 지구본은 쓰지 않아요(웹 주소 출처는 DSKit 집 모양 `homepage`). 색은 앱 브랜드 색(#FF7A00)을 그대로 쓰고, DSKit 토큰에 없는 값은 가장 가까운 토큰으로 그려요. 지도 미리보기는 임시 주황 핀을 쓰고 핀 몸통이 지도 한가운데에 오게 맞춰요. 색 부분은 대체됨: D-17. 지도 핀 부분은 대체됨: D-28 | 정한 사람: 사용자(2026-12-09 요청 "피그마 확인해서 상세페이지 디자인 다른부분 이걸로 참고해서 반영해 … 지구본만없게", "아이콘들도 다르고 … 더보기모양도 다르고", "지도에서 마커가 가운데가야하는데"). 계획의 Q1~Q3(홈페이지 아이콘, 브랜드 색, 가까운 토큰)은 승인 때 추천을 채택했어요. DSKit을 바꾸지 않아 다른 화면에 영향이 없어요 |
| D-17 | 공유 버튼 배경과 주소 · 기간 · 운영 시간 아이콘은 시안의 진한 주황(#E8590C)으로 칠해요. 이 색은 DSKit 토큰 `PPColor.brandStrong`으로 더하고, 다른 화면의 `brand`(#FF7A00)는 그대로 둬요 | 정한 사람: 사용자(2026-12-09 "친구한테 공유하기 색상이 피그마는 더진한주황인데 시뮬은 조금 밝은 주황같은이유" 뒤 계획 승인, 범위는 추천대로 버튼과 아이콘). 화면 코드에 hex 색을 쓰지 않는 규칙이라 토큰을 먼저 더했어요. 값만 더해서 다른 화면 색은 바뀌지 않아요 |
| D-18 | 상세 화면 글자는 앱 글꼴(S-Core Dream)과 DSKit 글자 크기 · 굵기를 그대로 쓰고, 행간과 자간만 시안 값으로 맞춰요. 자간은 글자 크기의 -1%(팝업 이름만 -2%)예요. 행간은 시안에 pt 값이 있는 글자(팝업 이름 36, 주소 · 기간 · 시간 23, 보조 주소 · 카드 기간 20, 소개 본문 26, 추천 항목 22, 카드 이름 24)는 그 값을, "auto"인 글자는 글꼴 고유 줄 높이를 써요. V2 모듈의 `PopupDetailText`에 모으고 DSKit 기본값(행간 1.4배, 자간 +2%)은 바꾸지 않아요. 대체됨: D-20 · D-21 · D-22 | 정한 사람: 사용자(2026-12-09 "자간행간 폰트도 피그마랑 같은지봐" 뒤 계획 승인, Q1 글꼴은 추천대로 S-Core Dream 유지). DSKit 기본값을 바꾸면 앱 모든 화면 글자가 함께 바뀌어서 V2 안에만 뒀어요 |
| D-19 | 데모 앱은 데모 전용 스택(`PopupDetailDemoFeature`)으로 상세의 더보기 · 카드 선택 delegate를 받아 더보기 목록과 카드 상세를 쌓아요. 가짜 client는 데모 전체가 하나를 함께 써서 `-demoDetail failed`는 처음 연 상세의 첫 요청만 실패해요 | 정한 사람: 사용자(2026-12-09 "더보기 누르면 왜아무반응없니" 뒤 계획 승인). 앱의 탭 공통 스택(`MainTabFeature`)과 같은 delegate를 받아 상세 모듈 코드는 바꾸지 않아요 |
| D-20 | 상세 화면 글자는 시안과 같은 Noto Sans KR(Regular · Medium · Bold)로 그려요. 굵기 축이 있는 가변 글꼴 파일 하나(10.4MB, SIL OFL 1.1)를 DSKit 글꼴 폴더에 넣고 `UIFont.notoSansKR(_:size:)`로 굵기 400 · 500 · 700을 골라요. 글꼴에 없는 일본 한자(営 · 読 · 込 · 戻)는 시스템 글꼴로 채워서 일본어 "営業中" 배지는 두 글꼴이 섞여요. 시안에 없는 글자(복사 토스트 · 없는 팝업 화면 · 출처 버튼의 "X" · 관리자 버튼)와 다른 화면은 S-Core Dream 그대로예요 | 정한 사람: 사용자(2026-12-09 "Noto Sans KR로 피그마랑 똑같이 맞추는 계획 세워줘" 뒤 "진행해"). 계획의 Q3(앱 용량 10.4MB 증가 수용, 글꼴 줄이기는 후속)과 Q4(일본어 글꼴 섞임 수용)는 추천을 채택했어요. 다른 화면이 같은 글꼴을 쓰게 되어도 파일이 한 번만 들어가도록 DSKit에 뒀어요 |
| D-21 | 글자 줄 높이는 시안 글자 상자 높이와 같게 맞춰요. 시안 값이 Noto 고유 줄 높이(크기의 1.448배)보다 작으면 위아래 여백을 음수로 줘서 줄이고, 시안에 pt 값이 없는 "auto" 글자는 시안 상자 높이(크기의 약 1.2배)를 써요. SwiftUI가 음수 줄 간격을 무시해서, 두 줄로 넘어가는 팝업 이름은 74pt로 시안(72pt)보다 2pt 높아요 | 정한 사람: 사용자(계획 Q2 "SwiftUI로 줄일 수 없으면 그대로 둬요" 추천 채택). 줄 간격까지 맞추려면 제목을 UIKit 글자 뷰로 바꿔 줄바꿈 · 말줄임 · VoiceOver를 다시 맞춰야 해서 비용이 커요. 한 줄 글자는 시안과 같은 높이예요 두 줄 팝업 이름 부분은 대체됨: D-23 |
| D-22 | 시안에만 있는 글자색 12개(바탕색 포함), 주소 · 기간 · 운영 시간 16pt와 "이 근처 다른 팝업" 21pt, 이름 위 칩(#D9530B 글자, #FDEFE6 바탕, 모서리 8)과 카드 칩 여백은 V2 모듈 `PopupDetailStyle.swift`(`PopupDetailColor` · `PopupDetailText` · `PopupDetailLayout`)에 두고 DSKit 토큰으로 더하지 않아요. `design-system.md`의 화면 코드 규칙에 이 예외를 적어요 | 정한 사람: 사용자(계획 Q1 추천 채택). #111 · #1A1A1A · #222처럼 비슷한 회색을 앱 전체 토큰에 더하면 다른 화면이 고를 색만 늘어요. 진한 주황(D-17)은 다른 화면도 쓸 브랜드 색이라 토큰으로 더한 것과 달라요 |
| D-23 | 상세 화면의 여백 · 모서리 · 테두리 · 띠 색도 시안 값으로 맞춰요. DSKit 토큰에 없는 값은 D-22처럼 V2 `PopupDetailLayout` · `PopupDetailColor`에 둬요. 시안은 테두리 두께도 크기에 넣으므로 테두리는 안쪽으로 그리고, 테두리 안 여백에 두께를 더해요. 팝업 이름은 UILabel을 감싼 `PopupDetailLabel`로 그려 두 줄이어도 줄 높이가 36이에요. 추천 대상은 받은 글자를 그대로 두고 줄마다 항목 하나로 나눠 시안처럼 8씩 띄워요. 하단 공유 막대는 시안처럼 화면 아래 끝에서 30 위에 버튼을 둬요. SNS 줄의 시안 프레임 폭(370)과 자리표시 색 · 글자는 따르지 않아요 | 정한 사람: 사용자(2026-12-09 "다 대조해서 완벽히 통일시키도록 수정해 승인", "uiviewrepresentable같은 uikit을 래핑하던가 그런식으로 하면 다 되지않을까 스유로안되는거"). SwiftUI로 안 되는 줄 높이만 UIKit으로 그려서 범위가 이름 한 곳이에요. SNS 프레임 폭은 다른 섹션과 오른쪽 끝이 어긋나는 시안 실수로 보고 따르지 않았어요 |
| D-24 | "운영 중" 배지는 화면에 그리지 않아요. 판정 규칙(`PopupOpenStatus`, D-4)과 배지 모양은 남겨 두고 `PopupVisitInfoSection.showsOpenBadge`(지금 `false`)만 바꿔 다시 켜요 | 정한 사람: 사용자(2026-12-09 "운영중 태그 숨기는거도커밋헤", "운영중은 제거"). 판정이 기간과 시작 · 종료 시각만 봐서 휴무일 · 브레이크타임에도 배지가 떠요. 서버가 휴무 정보를 주면 다시 켜요 |
| D-25 | 시안에서 행간이 "auto"인 글자(섹션 제목 · 칩 · 배지 · 더보기 · 길찾기 · 공유 · 찜 수 등 11개 역할)는 크기의 약 5.6%만큼 위로 옮겨 그려요(`PopupDetailText.glyphOffset`). 글상자 크기는 그대로예요. 고정 행간 글자는 옮기지 않아요 | 정한 사람: 사용자(2026-12-09 "글자크기, 자간, 행간, 폰트, 버튼크기 등등 정확히 일치하지 않는 부분이있어서 … 맞추고"). Figma는 auto 글자를 글꼴의 OS/2 typo 지표(위 0.88, 아래 0.12)로, iOS는 hhea 지표(위 1.16, 아래 0.288)로 글상자에 놓아요. 그래서 "팝업 소개"(20pt)가 약 1pt, 공유 버튼 글자(18pt)가 0.9pt, "이런 분께 추천해요"(13pt)가 0.7pt 시안보다 아래에 있었어요. 고정 행간인 소개 본문 · 주소 줄은 시안과 같은 높이였어요 |
| D-26 | 상세 화면을 그리는 코드는 섹션 · 줄 · 버튼 · 배지까지 모두 `struct ...: View`로 나눠요. `some View`를 돌려주는 계산 프로퍼티 · 함수와 `@ViewBuilder` 프로퍼티는 쓰지 않아요. 하위 view는 `body`에서 읽는 값과 `onXxx` closure만 받아요. 아이콘 함수도 `PopupDetailIconImage` 구조체로 바꿨어요. 화면 모양은 그대로예요 | 정한 사람: 사용자(2026-12-09 "버튼같은거 따로 구조체로 만들고 섹션별로 구조체로분리하고. 변수나 함수로 뷰를 만드는건금지야", 아이콘 함수 · 문서 기록은 추천대로 승인). 같은 기준을 팀 문서(`tca-feature.md` "하위 view 나누기", `swiftstyle.md`, `AGENTS.md`)에 적었어요. 근거는 [SwiftUI Diffing 글](https://indextrown.github.io/SwiftUI-diff/)이에요 |
| D-27 | 기존 상세 모듈의 전체 화면 사진 보기(#166, `PopupPhotoViewer` · `ZoomableRemoteImage`)를 V2 모듈로 옮겨요. 대표 이미지 사진을 누르면 `fullScreenCover`로 열고, 사진 위치(`selectedIndex`)는 대표 이미지와 뷰어가 함께 써요. 열림 상태는 화면 전용이라 대표 이미지 섹션의 `@State`에 둬요. 뷰어 위쪽 막대 · 닫기 버튼은 D-26에 맞춰 구조체로 나눴어요. 기존 모듈은 그대로 두고, 사진 보기 브랜치(`feature/popup-detail-photo-viewer`)와 그 워크트리는 지웠어요 | 정한 사람: 사용자(2026-12-09, Q8). Reducer · 화면 전환(Path · Destination)을 바꾸지 않으려고 섹션 안에서 열어요. 기존 모듈과 같은 방식이라 좌우 넘기기와 사진 누르기가 함께 동작해요 |
| D-28 | 12월 22일에 다시 받은 시안(2432:8829)과 달랐던 곳을 시안대로 바꿔요. 섹션 순서는 방문 정보 → SNS → 소개 → 카드 목록이에요. 회색 띠는 방문 정보 아래 16, SNS 아래 8이고, 소개와 카드 목록 사이에는 없어요. 지도 마커는 시안 마커(2623:5528: 테두리 #F04438 동그라미 30, 가게 아이콘, 이름표)로 바꾸고, 동그라미 가운데가 팝업 위치를 가리켜요. 동그라미와 이름표를 합친 마커 전체는 지도 한가운데에 둬요. 뒤로가기 아이콘은 #1A1A1A, 복사 아이콘은 #555555, 빈 하트는 시안 아이콘이에요. 채운 하트는 시안에 없어서 DSKit 이미지를 그대로 써요. 이름표 최대 너비 160은 시안에 없는 값이고, 넘치면 "…"로 줄여요 | 정한 사람: 사용자(2026-12-22 "피그마 있는 그대로해라고 팝업상세화면", 계획 승인 "응 진행해"). 노드 번호로 보면 시안에서 소개 섹션이 SNS 아래로 옮겨졌고, 마커는 뒤에 더해졌어요. 띠 두 개가 붙은 것은 섹션을 옮기고 남은 것일 수 있지만, 시안 그대로 그려요. "운영 중" 배지 숨김(D-24), 집 모양 홈페이지 아이콘(D-16), SNS 줄 오른쪽 여백 20(D-23)은 그대로예요 |

### 질문

| 번호 | 질문 | 추천과 이유 | 답 |
| --- | --- | --- | --- |
| Q1 | SNS · 홈페이지 줄에 링크 종류에 맞는 버튼 하나만 보여 줄까요? 인스타그램이면 인스타 아이콘, X면 글자 "X", 그 밖의 웹 주소면 지구본이에요 | 네. 응답에 링크가 하나뿐이고 홈페이지 필드가 없어서 디자인처럼 두 버튼을 함께 채울 값이 없어요. Android도 버튼 하나예요. "아니요"면 서버에 홈페이지 필드를 요청해야 해요 | 네(승인 때 추천 채택, 2026-12-08) |
| Q2 | 추천 대상 값을 지금 상세 응답의 선택 값으로 미리 받아 둘까요? | 네. 값이 없으면 카드가 숨겨져 지금 화면은 그대로이고, 서버가 같은 이름으로 넣는 날부터 앱 업데이트 없이 카드가 보여요. 다른 이름으로 넣으면 카드가 안 보여요 | 네(승인 때 추천 채택, 2026-12-08) |
| Q3 | 응답에 장소명이 없으니, 디자인의 장소명 자리에 지번 주소를 쓰고 도로명이 다르면 그 아래 회색 줄로 보여 줄까요? | 네. Android가 같은 방식이라 두 앱이 같게 보여요. "아니요"면 지금처럼 도로명 한 줄이에요 | 네(승인 때 추천 채택, 2026-12-08) |
| Q4 | 카테고리 칩은 지금처럼 첫 값 하나만 보여 줄까요? | 네. 디자인에도 칩이 하나이고 카드도 첫 값만 써요. Android 상세는 모든 칩을 보여 줘서 두 앱이 달라져요 | 네(승인 때 추천 채택, 2026-12-08) |
| Q5 | 사진을 눌러 전체 화면으로 크게 보는 기능은 이번 범위에서 뺄까요? | 네. 디자인과 iOS 요청에 없고 새 화면이 하나 더 생겨요. Android에는 있어서 후속 작업으로 남겨요 | 네(승인 때 추천 채택, 2026-12-08) |
| Q6 | 네이버지도 설치를 확인하려고 앱 Info.plist의 설치 확인 목록에 `nmap`을 더할까요? | 네. 네이버 공식 문서의 방식이에요. 더하지 않으면 설치 확인이 동작하지 않아 깔려 있어도 App Store로 가요. Info.plist 변경이라 승인이 필요해요 | 네(승인 때 추천 채택, 2026-12-08) |
| Q7 | 흰 원형 뒤로가기 버튼을 화면 위에 고정할까요? | 네. 스크롤해도 바로 뒤로 갈 수 있고, 흰 원 배경이라 흰 본문 위에서도 보여요. 툴바를 바꾸므로 Release 빌드로 확인해야 해요. "아니요"면 Android처럼 대표 이미지와 함께 스크롤되어 사라져요 | 네(승인 때 추천 채택, 2026-12-08) |
| Q8 | develop에 들어온 전체 화면 사진 보기(#166, 기존 `PopupDetailFeature`의 `PopupPhotoViewer` · `ZoomableRemoteImage`)를 V2 상세에도 옮길까요? | 네. 옮기지 않고 합치면 앱이 V2를 쓰는 순간 사진을 눌러도 전체 화면이 열리지 않아요. 두 파일과 문구를 V2로 복사하고 대표 이미지 섹션에서 열면 돼서 범위가 작아요. "아니요"면 이 기능이 앱에서 빠진 채로 출시돼요 | 네, 옮겨요. 사용자(2026-12-09 "상세화면에서 사진눌러서 사진 좌우스크롤, 확대축소되는기능인데 … 이 브랜치에서 기능 그대로가져오고싶어"). D-27 |

## 개발 체크리스트

<details>
<summary>구현 단계와 검증 명령 보기</summary>

검증 명령: `make regen` (`Docs/development/tuist.md` "생성물을 지우고 다시 만들 때"), Data `xcodebuild test -workspace PopPang.xcworkspace -scheme Data -destination 'platform=iOS Simulator,id=<시뮬레이터 UDID>'` (`Docs/development/testing.md:12-13`), 상세 `xcodebuild test -workspace PopPang.xcworkspace -scheme PopupDetailFeature -destination 'id=<시뮬레이터 UDID>' -only-testing:PopupDetailFeatureTests` (`testing.md:16`), MainTab `xcodebuild test -workspace PopPang.xcworkspace -scheme MainTabFeature -destination 'id=<시뮬레이터 UDID>' -only-testing:MainTabFeatureTests` (`testing.md:16`), Demo `xcodebuild build -workspace PopPang.xcworkspace -scheme PopupDetailFeatureDemo -destination 'id=<시뮬레이터 UDID>'` (`PopupDetailFeature/Project.swift:65-72`), 앱 `tuist build PopPangApp` (`tuist.md` 자주 쓰는 명령). 린터는 없어요.

1~7단계의 "상세 테스트 명령" · "Demo 빌드 명령"은 옮기기 전 모듈(`PopupDetailFeature`)에서 돌린 결과예요. 8단계부터는 V2 상세 테스트 `-scheme PopupDetailFeatureV2 -only-testing:PopupDetailFeatureV2Tests`, V2 Demo `-scheme PopupDetailFeatureV2Demo`(`PopupDetailFeatureV2/Project.swift`)를 써요. 기존 모듈은 같은 명령에서 이름의 V2만 뺀 것으로 확인해요.

### 1. 근처 팝업 API 연결 (R13)

대상: Data `V2PopupAPI.swift`, `PopupRepositoryImpl.swift` / Domain `PopupRepositoryProtocol.swift`, `PopupUsecaseProtocol.swift`, `PopupUsecaseImpl.swift` / 테스트 `MobileAPIRouteTests.swift`, `PopupRepositoryTests.swift` / 문서 `Docs/architecture/api-v2-migration.md`

건드리지 않을 것: Features 모듈, `PopupDTO.swift`, `PopupDetailDTO.swift`, App

완료 조건: Data 테스트 명령 종료 코드 0

- [x] 검사 먼저: 테스트를 더해요. 지금은 `.nearby`가 없어 컴파일에 실패해요. 확인: 구현 전 Data 테스트가 `type 'V2PopupAPI' has no member 'nearby'`로 실패하고 `** TEST FAILED **`가 나왔어요. 종료 코드 값은 기록하지 못했어요(xcodebuild가 이 출력과 함께 내는 종료 코드 65로 봐요)
  - `MobileAPIRouteTests`: `mobileRoutes`에 `GET /api/v2/mobile/user/popups/popup-1/nearby`를 더하고 기대 개수를 40에서 41로 바꿔요(`MobileAPIRouteTests.swift:9-13, 62`). 요청 목록에 `.nearby`를 넣어요.
  - `PopupRepositoryTests`: 요청 경로 · GET · Access Token(`resolvedAuthorization`, `:115`), `[PopupDTO]` → `[Popup]` 변환, 빈 배열
- [x] `V2PopupAPI.nearby(popupUuid:)` case를 더해요. 확인: Data 테스트 명령(`-derivedDataPath` 스크래치 폴더, iPhone 16 Pro 시뮬레이터) 종료 코드 0, 126개 통과 (커밋 전)
- [x] `PopupRepositoryProtocol` · `PopupRepositoryImpl.getNearbyPopupList(popupUuid:)`를 더해요. 비슷한 팝업과 같은 `popupRequest`를 써요(`PopupRepositoryImpl.swift:144-149`). 확인: Data 테스트 명령(`-derivedDataPath` 스크래치 폴더, iPhone 16 Pro 시뮬레이터) 종료 코드 0, 126개 통과 (커밋 전)
- [x] `PopupUsecaseProtocol` · `PopupUsecaseImpl.getNearbyPopupList(popupUuid:)`를 더해요. 확인: Data 테스트 명령(`-derivedDataPath` 스크래치 폴더, iPhone 16 Pro 시뮬레이터) 종료 코드 0, 126개 통과 (커밋 전)
- [x] `MobileAPIRouteTests` 머리 주석과 `api-v2-migration.md`의 "AFTER 40건"을 41건(정리본 밖 근처 경로 포함)으로 고치고, 상세 절에 근처 경로 한 줄을 더해요. 확인: Data 테스트 명령(`-derivedDataPath` 스크래치 폴더, iPhone 16 Pro 시뮬레이터) 종료 코드 0, 126개 통과 (커밋 전)

### 2. 상세 응답 해석: 출처 링크와 추천 대상 (R10, R11)

대상: Domain `PopupDetail.swift`, 새 파일 `PopupSourceLink.swift` / Data `PopupDetailDTO.swift`, `PopupDTO.swift`(`PopupFieldMapping`) / 테스트 새 파일 `Projects/Data/Tests/PopupDetailMappingTests.swift`

건드리지 않을 것: `Popup`, `PopupDTO.toEntity()`, `V2PopupAPI`, Features

완료 조건: Data 테스트 명령 종료 코드 0

- [x] 검사 먼저: `PopupDetailMappingTests`를 더해요. 지금은 컴파일에 실패해요. 확인: 구현 전 Data 테스트가 `PopupFieldMapping`에 `sourceLink`가 없다는 컴파일 오류로 실패했어요(종료 코드 65)
  - 출처 판별: 인스타 · 하위 도메인 / x.com · twitter.com · 하위 도메인 / `x_`+숫자(`instaPostUrl` 먼저, 없으면 `instaPostId`) / `x_`+URL / 그 밖의 http(s) / 빈 값 · 공백 · URL 아님 · 사용자 정보 포함 · `x_`인데 판별 불가 → `nil` (근거: Android `PopupSourceLink.kt`)
  - 추천 대상(Q2가 "네"일 때): 키 없음 · 공백뿐 → `nil`, 값 있음
- [x] Domain `PopupSourceLink`를 더해요. 확인: Data 테스트 명령 종료 코드 0, 135개 통과 (커밋 전)
- [x] `PopupDetail`에 `sourceLink`와 `recommendedAudience`를 더해요. 생성자 기본값을 `nil`로 둬서 지금 생성 코드가 그대로 컴파일되게 해요. 확인: Data 테스트 명령 종료 코드 0, 135개 통과 (커밋 전)
- [x] `PopupFieldMapping.sourceLink(instaPostUrl:instaPostId:)`, `PopupDetailDTO.recommendedAudience: String?`를 더하고 `toEntity()`에 연결해요. 확인: Data 테스트 명령 종료 코드 0, 135개 통과 (커밋 전)
- [x] `make regen` 확인: Data 테스트 명령 종료 코드 0, 135개 통과 (커밋 전)

### 3. 운영 중 판정과 길찾기 링크 규칙 (R6, R7, R8)

대상: PopupDetailFeature 새 파일 `PopupOpenStatus.swift`, `NaverMapLink.swift` / 테스트 새 파일 `PopupOpenStatusTests.swift`, `NaverMapLinkTests.swift`

건드리지 않을 것: `PopupDetailFeature.swift`, `PopupDetailFeatureView.swift`, Data · Domain, App `Project.swift`

완료 조건: 상세 테스트 명령 종료 코드 0

- [x] 검사 먼저: 두 테스트 파일을 더해요. 지금은 컴파일에 실패해요. 확인: 구현 전 상세 테스트가 `cannot find 'PopupOpenStatus' in scope`로 실패했어요(종료 코드 65)
  - 운영 중: 19:00 포함, 21:30 제외, 시작 = 종료면 아님, 종료 24:00은 자정, 22:00–02:00 운영의 01:00은 전날 기간으로 판정, 기간 첫날 · 마지막 날 포함, 시각을 읽지 못하면 아님, 서울 시간 기준 (근거: Android `PopupVisitInfo.kt:103-114`)
  - 길찾기 URL: 좌표가 유효하면 `route/public`, (0,0) · 범위 밖 · nil이면 `search`, 주소도 비면 `nil`, 이름 · 주소 퍼센트 인코딩, `appname` (근거: Android `PopupDetailLinks.kt:33-47`, 네이버 URL Scheme 문서)
- [x] `PopupOpenStatus`를 만들어요. 현재 시각과 달력을 인자로 받는 순수 함수예요. 확인: 상세 테스트 명령 종료 코드 0, 22개 통과 (커밋 전)
- [x] `NaverMapLink`를 만들어요. 좌표 유효 판정, URL 만들기, App Store URL(`id311867728`)을 맡아요. 확인: 상세 테스트 명령 종료 코드 0, 22개 통과 (커밋 전)
- [x] `make regen` 확인: 상세 테스트 명령 종료 코드 0, 22개 통과 (커밋 전)

### 4. 상세 reducer: 근처 목록과 화면 전환 알림 (R13, R14, R15)

대상: `PopupDetailClient.swift`, `PopupDetailFeature.swift`, 새 파일 `PopupCollectionKind.swift`, 테스트 `PopupDetailFeatureTests.swift`

건드리지 않을 것: `PopupDetailFeatureView.swift`, Demo 앱, MainTabFeature, Data · Domain

완료 조건: 상세 테스트 명령 종료 코드 0

- [x] 검사 먼저: TestStore 테스트를 더해요. 지금은 컴파일에 실패해요. 확인: 구현 전 상세 테스트가 `Delegate`에 `popupSelected` · `moreTapped` · `deactivated`가 없다는 컴파일 오류로 실패했어요(종료 코드 65)
  - 상세를 받은 뒤 근처 목록을 요청하고(넘긴 `popupUuid` 검증) 받은 목록이 상태에 들어가요.
  - 근처 팝업이 실패해도 본문과 비슷한 팝업은 그대로예요.
  - `popupTapped`를 보내면 `delegate(.popupSelected)`가 나가요.
  - `moreTapped(.nearby)`를 보내면 지금 목록 그대로 `delegate(.moreTapped(kind:popups:))`가 나가요.
  - 비활성화에 성공하면 `delegate(.deactivated)`가 나가요.
- [x] `PopupDetailClient.getNearbyPopupList`를 더해요. `live`, `liveValue`(기본 `[]`), 테스트 mock에 넣고, 생성자에는 기본값을 둬요. 확인: 상세 테스트 명령 종료 코드 0, 27개 통과 (커밋 전)
- [x] State `nearbyPopupList`, Action · Delegate(`popupSelected`, `moreTapped`, `deactivated`, `reviewsTapped`)를 더하고, `detailLoaded`의 합친 요청에 근처 불러오기를 더해요. 확인: 상세 테스트 명령 종료 코드 0, 27개 통과 (커밋 전)
- [x] 상세 받기 · 재시도 뒤 받기 테스트에 근처 목록 응답 받기를 더해요. 확인: 상세 테스트 명령 종료 코드 0, 27개 통과 (커밋 전)
- [x] `PopupCollectionKind`(`.related`, `.nearby`)를 만들고 `make regen`을 실행해요. 확인: 상세 테스트 명령 종료 코드 0, 27개 통과 (커밋 전)

### 5. 새 화면 조각과 더보기 목록 화면 (R1, R2, R3, R4, R5, R6, R7, R8, R9, R10, R11, R12, R15)

대상: PopupDetailFeature 새 파일(대표 이미지 · 방문 정보 · 소개 · SNS · 카드 목록 섹션 뷰, `PopupLocationMapView`, `PopupPosterCard`, `PopupCollectionFeature` · View) / 테스트 새 파일 `PopupCollectionFeatureTests.swift` / Shared DSKit `PPColor.swift`(토큰에 없는 색이 필요할 때만) / 문서 `Docs/architecture/poppang-listkit.md`, `Docs/architecture/design-system.md`(토큰을 더했을 때)

건드리지 않을 것: `PopupDetailFeatureView.swift`(아직 연결하지 않아요), `PopupDetailFeature.swift`, `Localizable.xcstrings`, MainTabFeature, App

완료 조건: 상세 테스트 명령 종료 코드 0

눈 확인: 새 파일의 `#Preview`에서 섹션이 디자인 순서와 모양으로 보여야 해요. 문구 키는 한국어로 보여요. 지도 상자는 Demo에 지도 인증이 없어 7단계 기기 확인으로 넘겨요.

- [x] 검사 먼저: `PopupCollectionFeatureTests`를 더해요. 카드를 누르면 `delegate(.popupSelected(popupUuid:))`가 나가야 해요. 지금은 컴파일에 실패해요. 확인: 구현 전 상세 테스트가 `PopupCollectionFeature`가 없다는 컴파일 오류로 실패했어요(종료 코드 65)
- [x] `PopupCollectionFeature` · View: PopPangListKit 2열 격자(`VerticalGridLayout`, `poppang-listkit.md:137`), 제목은 종류 제목, `ppBackNavigationBar`, `popupUuid` 중복 제거 확인: 상세 테스트 명령 종료 코드 0, 29개 통과 (커밋 전). 화면 모양은 6단계 시뮬레이터에서 함께 봐요
- [x] `PopupPosterCard`: 포스터, 칩(첫 값), 이름(한 줄), "MM.dd ~ MM.dd" 확인: 상세 테스트 명령 종료 코드 0, 29개 통과 (커밋 전). 화면 모양은 6단계 시뮬레이터에서 함께 봐요
- [x] 대표 이미지: 사진 번호, 조회수 배지, 관리자 버튼 오른쪽 위, 페이지 점 숨김 확인: 상세 테스트 명령 종료 코드 0, 29개 통과 (커밋 전). 화면 모양은 6단계 시뮬레이터에서 함께 봐요
- [x] 방문 정보: 주소 줄(Q3)과 복사, 기간, 운영 시간과 "운영 중" 배지(`TimelineView(.everyMinute)`), 지도 상자, 길찾기 버튼(`NaverMapLink`) 확인: 상세 테스트 명령 종료 코드 0, 29개 통과 (커밋 전). 화면 모양은 6단계 시뮬레이터에서 함께 봐요
- [x] `PopupLocationMapView`: `NMFMapView`, 이동 · 줌 · 기울기 · 회전 제스처 끔, 마커 하나, 줌 15 확인: 상세 테스트 명령 종료 코드 0, 29개 통과 (커밋 전). 화면 모양은 6단계 시뮬레이터에서 함께 봐요 고친 점(2026-12-08): 위치를 정하기 전에 마커를 지도에 붙여 마커가 그려지지 않았고, 크기 0일 때 카메라를 옮겨 가운데가 어긋났어요. 위치를 먼저 정한 뒤 붙이고, 크기가 정해지면 카메라를 다시 옮겨요(`PopupLocationMapContainerView`). 확인: V2 Demo 빌드 명령 종료 코드 0, V2 상세 테스트 명령 종료 코드 0, 29개 통과, `mise exec -- tuist build PopPangApp` 종료 코드 0 (커밋 전). 눈 확인: 지도 키를 넣은 V2 Demo(Orca 에뮬레이터, iPhone 17 · iOS 27)에서 마커가 더현대서울 위, 상자 가운데에 보여요
- [x] 소개: "팝업 소개"와 추천 대상 카드 확인: 상세 테스트 명령 종료 코드 0, 29개 통과 (커밋 전). 화면 모양은 6단계 시뮬레이터에서 함께 봐요
- [x] SNS 줄: 출처 버튼 하나와 접근성 라벨(인스타그램 / X에서 보기 / 홈페이지, Android `PopupDetailLinks.kt:87-89`) 확인: 상세 테스트 명령 종료 코드 0, 29개 통과 (커밋 전). 화면 모양은 6단계 시뮬레이터에서 함께 봐요
- [x] 카드 목록 섹션: 제목, 더보기, 가로 카드 확인: 상세 테스트 명령 종료 코드 0, 29개 통과 (커밋 전). 화면 모양은 6단계 시뮬레이터에서 함께 봐요
- [x] D-11에 따라 토큰과 `PopupCategoryTag`를 쓰고, 없는 아이콘은 SF Symbols로 그려요. 배지 배경처럼 토큰에 없는 색이면 `PPColor`에 토큰을 더하고 `design-system.md` 표를 고쳐요. 확인: 상세 테스트 명령 종료 코드 0, 29개 통과 (커밋 전). 화면 모양은 6단계 시뮬레이터에서 함께 봐요
- [x] `poppang-listkit.md`의 "사용하는 곳"에 PopupDetailFeature를 더하고 `make regen`을 실행해요. 확인: 상세 테스트 명령 종료 코드 0, 29개 통과 (커밋 전). 화면 모양은 6단계 시뮬레이터에서 함께 봐요

### 6. 상세 화면 교체와 탭 · 검색 스택 연결 (R1, R2, R12, R13, R14, R15, R16, R17, R18)

대상: `PopupDetailFeatureView.swift`, `PopupDetailSkeletonView.swift`, `Localizable.xcstrings`, Demo `PopupDetailFeatureDemoApp.swift` / MainTab `MainTabFeature.swift`, `MainTabFeatureView.swift` / 테스트 `MainTabFeatureTests.swift` / 문서 `Docs/architecture/tca-navigation.md`

건드리지 않을 것: Data · Domain, `PopupDetailFeature.swift`, `PopupDetailClient.swift`, `MainTabFeatureDependencies.swift`, App

완료 조건: MainTab 테스트 명령 종료 코드 0, Demo 빌드 명령 종료 코드 0

눈 확인: 시뮬레이터에서 아래를 확인해요.

- 탭(홈 · 캘린더 · 찜 · 지도 · 알림)에서 연 상세가 디자인 순서대로 보여요.
- 비슷한 팝업 · 근처 팝업 카드를 누르면 그 상세가 열려요.
- 더보기 → 2열 목록 → 카드 → 상세 → 뒤로가 동작해요. 검색에서 연 상세도 같아요.
- 관리자 비활성화 후 상세가 닫혀요. 스켈레톤이 새 배치와 맞아요.
- 흰 원형 뒤로가기 버튼이 Q7 답대로 동작해요.

- [x] 검사 먼저: `MainTabFeatureTests`에 테스트를 더해요. 지금은 컴파일에 실패해요. 확인: 구현 전 MainTab 테스트 명령 종료 코드 65(`popupCollection` · `showPopupCollection` 없음으로 컴파일 실패), 구현 뒤 종료 코드 0, 14개 통과 (커밋 전)
  - `popupDetail(.delegate(.showPopupCollection))`를 보내면 탭 공통 스택에 `popupCollection`이 쌓여요.
  - `popupCollection(.delegate(.popupSelected))`를 보내면 `popupDetail`이 쌓여요.
  - 상세가 `deactivated`를 알리면 상세가 닫혀요.
  - 검색 스택 안에서도 위 세 가지가 같아요.
- [x] `MainTabFeature.Path`에 `popupCollection`을 더하고 `reducePathAction`, `pathStatesEqual`(`MainTabFeature.swift:124-140`)을 고쳐요. 확인: MainTab 테스트 명령 종료 코드 0, 14개 통과 (커밋 전)
- [x] `SearchDestinationFeature.Path`에 `popupCollection`을 더하고, 검색 쪽 `pathStatesEqual`(`:557-569`)과 `reducePathAction`(`:625-646`)에 더보기 · 카드 선택 · 비활성화 처리를 더해요. 확인: MainTab 테스트 명령 종료 코드 0, 14개 통과 (커밋 전)
- [x] `PopupDetailDestinationFeature`: `.content(.delegate(.popupSelected))`는 `pushPopupDetail`, `.content(.delegate(.moreTapped))`는 `showPopupCollection`, `deactivated` · `reviewsTapped`는 지금 하는 일로 이어요. `relatedPopupSelected`를 지워요. 확인: MainTab 테스트 명령 종료 코드 0, 14개 통과 (커밋 전)
- [x] `PopupDetailFeatureView`: 5단계 섹션으로 바꾸고 카드는 `store.send(.popupTapped)`로 보내요. 화면 전환 closure 세 개(`onSelectRelatedPopup`, `onDeactivateComplete`, `onShowReviews`)와 옛 private 하위 뷰를 지워요. 뒤로가기 버튼을 흰 원형으로 바꿔요(Q7). 확인: Demo 빌드 명령 종료 코드 0, 상세 테스트 명령 종료 코드 0, 29개 통과 (커밋 전). 눈 확인: 시뮬레이터 데모에서 대표 이미지 → 칩 · 이름 → 방문 정보 → 소개 · 추천 카드 → SNS → 두 카드 목록 순서와 흰 원형 뒤로가기 고정을 봤어요
- [x] `MainTabFeatureView`: destination 두 곳(`:42-52`, `:134-147`)에 목록 화면을 연결하고, 상세 호출의 closure 인자를 지워요(`:115-123`). 확인: MainTab 테스트 명령 종료 코드 0, 14개 통과 (커밋 전)
- [x] Demo: closure 인자를 지우고 근처 목록 데모 값을 더해요. 데모 안 카드 이동은 빠지므로 파일 머리 주석을 고쳐요. 확인: Demo 빌드 명령 종료 코드 0 (커밋 전)
- [x] `PopupDetailSkeletonView`를 새 배치에 맞춰요. 확인: Demo 빌드 명령 종료 코드 0 (커밋 전). 눈 확인: 데모 `-demoDetail failed`로 띄운 스켈레톤이 새 배치와 같아요
- [x] 문구를 ko · en · ja로 넣어요. "팝업 소개", "이런 분께 추천해요", "SNS · 홈페이지", "이런 팝업은 어때요?", "이 근처 다른 팝업", "더보기", "운영 중", "지도 앱으로 길찾기", "지도 앱에서 주소 검색", "%@ ~ %@", 접근성 라벨을 넣어요. "운영 장소 · 날짜 · 시간" 키는 아이콘의 접근성 라벨로 계속 써요. 안 쓰는 키("SNS / 홈페이지", "이런 팝업은 어때?", "%@ - %@")는 지워요. 확인: 카탈로그 JSON 파싱 성공, Demo 빌드 명령 종료 코드 0 (커밋 전). 화면 문구 ko는 데모에서 봤고 en · ja는 7단계 기기 확인으로 넘겨요
- [x] `tca-navigation.md`의 Path 표, 래퍼 표, Closure 구분 표를 고쳐요. 확인: 눈 확인: 문서 diff를 읽어 Path 표에 `popupCollection`, 래퍼 표에 새 delegate, Closure 표에서 상세 closure 삭제를 확인했어요 (커밋 전)

눈 확인 결과: 시뮬레이터(iPhone 16 Pro, iOS 18.3) 데모에서 섹션 순서, 구분 띠, 추천 카드, SNS 버튼, 두 카드 목록, 스켈레톤, 고정된 흰 원형 뒤로가기를 봤어요. 데모에는 상세를 쌓는 스택이 없어서 카드 · 더보기 이동, 관리자 비활성화 뒤 닫힘, 검색에서 연 상세는 화면으로 보지 못했어요. 이 동작은 MainTab 테스트로 확인했고, 로그인한 앱 화면은 7단계 기기 확인에서 봐요.

### 7. 앱 설정과 통합 확인 (R8, R13, R17, R18)

대상: App `Projects/App/Project.swift`(Q6) / 문서 `Docs/development/testing.md`(테스트 타깃 표)

건드리지 않을 것: 기능 코드

완료 조건: `tuist build PopPangApp`, Data · 상세 · MainTab 테스트 명령, Demo 빌드 명령 모두 종료 코드 0

눈 확인(실기기): 아래를 확인해요.

- 네이버지도가 깔린 기기에서 길찾기를 누르면 대중교통 길찾기가 열리고 목적지가 팝업이에요.
- 네이버지도가 없으면 App Store 네이버지도 페이지가 열려요.
- 지도 상자가 있어도 스크롤이 끊기지 않아요.
- 근처 팝업이 최대 10개예요. "운영 중" 배지 확인은 배지를 숨겨서(D-24) 빼요.
- ko · en · ja 문구가 맞아요.
- 툴바를 바꿨으니 Release 구성 기기용 빌드가 링크까지 성공해요(`architecture.md`의 툴바 규칙). 명령 형식은 저장소 문서에 없어서 실행할 때 확인해요.

- [ ] 검사 먼저(기기): `nmap`이 없는 지금 빌드에서는 네이버지도가 깔려 있어도 길찾기가 App Store로 가는 것을 확인해요. 못 함: 이 환경에는 연결된 기기와 네이버지도 앱이 없어요. 재개 지점: `nmap`을 넣기 전 커밋으로 기기 빌드를 만들어 확인하거나, 넣은 뒤 빌드에서 바로 네이버지도가 열리는지만 봐요
- [x] `LSApplicationQueriesSchemes`에 `nmap`을 더해요(Q6이 "네"일 때, 승인 대상). 확인: `mise exec -- tuist generate --no-open` 종료 코드 0, `mise exec -- tuist build PopPangApp` 종료 코드 0, 빌드된 `PopPangApp.app/Info.plist`의 `LSApplicationQueriesSchemes`에 `nmap`이 있어요(`PlistBuddy -c "Print LSApplicationQueriesSchemes"` 출력: kakaokompassauth, kakaolink, kakaoplus, nmap) (커밋 전). 기기에서 네이버지도 열림은 아직 못 봤어요
- [x] `testing.md` 테스트 타깃 표를 고쳐요. 확인: 눈 확인: 문서 diff를 읽었어요, 표의 `@Test` 수는 `grep -c '@Test'`와 테스트 실행 수(Data 135 · 상세 29 · MainTab 14)로 맞췄어요 (커밋 전)
- [ ] 전체 빌드와 테스트를 돌리고 기기에서 확인해요. 빌드 · 테스트: `mise exec -- tuist build PopPangApp` 종료 코드 0, Data 테스트 명령 종료 코드 0(135개), 상세 테스트 명령 종료 코드 0(29개), MainTab 테스트 명령 종료 코드 0(14개), Demo 빌드 명령 종료 코드 0 (커밋 전). Release 기기용 빌드(서명 끔) 종료 코드 0. 못 함: 위 눈 확인(실기기) 목록. 재개 지점: 기기에 앱을 올려 눈 확인 목록을 차례로 봐요

### 8. 새 모듈 `PopupDetailFeatureV2`로 옮기기 (D-15)

대상: 새 모듈 `Projects/Features/PopupDetailFeatureV2/`(1~7단계의 상세 모듈 파일 전체, 타깃 · 번들 ID · import · Demo 앱 이름) / 기존 `Projects/Features/PopupDetailFeature/`(develop `dd54a45` 상태로 되돌림) / MainTab `Project.swift` · `MainTabFeature.swift` · `MainTabFeatureView.swift` · `MainTabFeatureDependencies.swift`(의존성 · import) / 문서 `architecture.md` · `tca-navigation.md` · `poppang-listkit.md` · `design-system.md` · `testing.md` / `Tuist/Package.swift` 주석

건드리지 않을 것: 화면 동작, Data · Domain, App, 기존 모듈의 코드(develop과 같게 둠)

완료 조건: V2 상세 테스트, 기존 상세 테스트, MainTab 테스트, 두 Demo 빌드, `tuist build PopPangApp` 모두 종료 코드 0이고, `git diff --exit-code dd54a45 -- Projects/Features/PopupDetailFeature` 종료 코드 0

- [x] 새 모듈을 만들어요. 1~7단계의 상세 모듈 파일을 복사해 `diff -r`로 같은지 본 뒤, 타깃(`PopupDetailFeatureV2`, `PopupDetailFeatureV2Demo`, `PopupDetailFeatureV2Tests`) · 번들 ID(`com.poppang.features.popupdetail.v2`, `com.poppang.demo.popupdetail.v2`, `com.poppang.features.popupdetail.v2.tests`) · `import` · Demo 앱 이름(`PopupDetailFeatureV2DemoApp`)만 바꿔요. 확인: `mise exec -- tuist generate --no-open` 종료 코드 0, V2 상세 테스트 명령 종료 코드 0, 29개 통과, V2 Demo 빌드 명령 종료 코드 0 (커밋 전)
- [x] 기존 `PopupDetailFeature`를 develop 상태로 되돌려요. 고친 파일은 `git restore --source=HEAD`로, 새로 만든 파일은 지워요. 확인: `git diff --exit-code dd54a45 -- Projects/Features/PopupDetailFeature` 종료 코드 0, 추적하지 않는 파일 0개, 기존 상세 테스트 명령(`-scheme PopupDetailFeature -only-testing:PopupDetailFeatureTests`) 종료 코드 0, 8개 통과, 기존 Demo 빌드 명령(`-scheme PopupDetailFeatureDemo`) 종료 코드 0 (커밋 전)
- [x] MainTab의 의존성과 `import`를 `PopupDetailFeatureV2`로 바꿔요. 확인: MainTab 테스트 명령 종료 코드 0, 14개 통과, `mise exec -- tuist build PopPangApp` 종료 코드 0. `Project.swift`에서 상세 모듈에 의존하는 줄은 MainTab의 `PopupDetailFeatureV2` 한 줄뿐이에요 (커밋 전)
- [x] 문서와 `Tuist/Package.swift` 주석의 모듈 이름을 고쳐요. `architecture.md`에는 모듈 지도와 의존성 표에 V2 줄을, `testing.md`에는 V2 줄과 develop 내용의 기존 모듈 줄(1파일 8개)을 둬요. 확인: 눈 확인: 문서 diff를 읽어 Path 표 · 래퍼 표 · 사용하는 곳 · 테스트 표 · 실행 명령이 V2 모듈을 가리키는 것을 봤어요 (커밋 전)
- [x] V2 Demo를 시뮬레이터에서 띄워요. 확인: `xcrun simctl install` · `xcrun simctl launch`(`com.poppang.demo.popupdetail.v2`) 종료 코드 0. 눈 확인: 사진 번호 "1 / 2", 조회수 배지, 고정된 흰 원형 뒤로가기, 칩 · 이름, 주소 두 줄과 복사, 기간 · 운영 시간, 지도 상자, 하단 공유 · 찜이 보였어요. 찍은 시각(23:13 KST)이 운영 시간 10:00 – 22:00 밖이라 "운영 중" 배지가 없는 것도 맞았어요
- [x] V2 Demo에 네이버 지도 키를 넣어요. MapFeatureV2Demo처럼 `Info.plist`에 `NMFClientID = $(NMFClientID)`, 설정 파일로 앱의 `Secrets.xcconfig`, 번들 ID로 앱과 같은 `kr.co.poppang.PopPang`을 쓰고(키가 앱 번들 ID에 묶여 있어요), 시작할 때 `NMFAuthManager.ncpKeyId`를 넣어요. 확인: `mise exec -- tuist generate --no-open` 종료 코드 0, V2 Demo 빌드 명령 종료 코드 0, 빌드된 `Info.plist`의 `NMFClientID`가 채워져 있어요(값은 적지 않아요). 눈 확인: Orca 에뮬레이터(iPhone 17 · iOS 27)에서 지도 그림이 보여요

### 9. Figma 시안 반영 (D-16)

대상: `Projects/Features/PopupDetailFeatureV2/`의 `PopupDetailFeatureView.swift`, `Sections/`(대표 이미지 · 방문 정보 · 소개 · SNS · 카드 목록 · 포스터 카드 · 지도 미리보기, 새 `PopupDetailStyle.swift`), 새 `Resources/Assets.xcassets`(아이콘 9개), Demo 데이터와 데모 화면 스택(D-19) / 문서 `design-system.md`

건드리지 않을 것: 상세 모듈의 Reducer · State · Action, API · Domain · Data, 앱의 화면 전환, DSKit 구성 요소(`PopupCategoryTag` · `favorite` · `MainOrangeButton`)와 `brandStrong` 밖의 토큰(D-17), 기존 `PopupDetailFeature`

완료 조건: V2 상세 테스트 · V2 Demo 빌드 · `PopPangApp` 빌드 종료 코드 0이고, Orca 에뮬레이터에서 섹션마다 시안과 나란히 비교해 아이콘 · 더보기 · 카드 모양이 같고, 지도 핀 몸통의 가운데와 지도 상자 가운데의 차이가 가로 · 세로 모두 2pt 이하

- [x] 시안의 선 아이콘 9개(뒤로 · 눈 · 핀 · 달력 · 시계 · 복사 · 길찾기 · › · 인스타)를 SVG로 받아 V2 모듈 에셋(템플릿 이미지, 벡터 유지)으로 넣고 `PopupDetailIcon`으로 그려요. 지구본은 넣지 않아요. 확인: `mise exec -- tuist generate --no-open` 종료 코드 0, V2 Demo 빌드 명령 종료 코드 0 (커밋 전)
- [x] 대표 이미지(높이 340, 어두운 조회수 · 사진 번호 배지와 눈 아이콘), 뒤로가기(흰 원 44pt), 제목(26pt), 방문 정보(선 아이콘 · 테두리 복사 버튼 · 줄 끝 "운영 중" 배지), 소개(제목 20pt, 본문 행간), 추천 상자, SNS, 카드 목록(제목 20pt, "더보기 ›", 회색 칩, 이름 17pt), 하단 막대(높이 60 버튼, 30pt 하트, 위쪽 선), 좌우 여백 20을 시안에 맞춰요. 확인: V2 상세 테스트 명령 종료 코드 0, 29개 통과, `PopPangApp` 빌드 명령 종료 코드 0. 눈 확인: Orca 에뮬레이터(iPhone 17 · iOS 27)에서 섹션마다 찍은 화면을 시안과 나란히 봤어요 (커밋 전)
- [x] 지도 미리보기에 임시 주황 핀(28×36)을 넣고, 카메라 pivot을 핀 높이 절반만큼 내려 핀 몸통이 가운데에 오게 해요. 확인: V2 Demo 빌드 명령 종료 코드 0. 눈 확인: 스크린샷 픽셀을 재 보니 지도 상자 614~732pt(가운데 673pt) · 가로 가운데 201pt, 핀 몸통 655~688pt(가운데 671.5pt) · 가로 가운데 200.8pt예요. 차이는 세로 1.5pt, 가로 0.2pt예요 (커밋 전)
- [x] 데모의 "이런 팝업은 어때요?" · "이 근처 다른 팝업"에 팝업을 5개씩 넣어요. 확인: V2 Demo 빌드 명령 종료 코드 0. 눈 확인: 카드 줄을 끝까지 넘겨 다섯째 카드 "을지로 사진관 팝업"까지 봤어요 (커밋 전)
- [x] 공유 버튼과 주소 · 기간 · 운영 시간 아이콘을 시안의 진한 주황으로 칠해요. DSKit에 `PPColor.brandStrong`(#E8590C)을 더하고 `design-system.md` 색 표에 적어요(D-17). 확인: V2 Demo 빌드 명령 `** BUILD SUCCEEDED **`, V2 상세 테스트 명령 종료 코드 0, 29개 통과, `PopPangApp` 빌드 명령 종료 코드 0. 눈 확인: Orca 에뮬레이터 스크린샷 픽셀이 공유 버튼 세 곳 모두 #E8590C, 세 아이콘의 주된 색도 #E8590C예요 (커밋 전)
- [x] `design-system.md`에 상세 화면이 시안 2432:8829를 따르고 아이콘이 V2 모듈 에셋에 있다고 적어요. 확인: 눈 확인: 문서 diff를 읽었어요 (커밋 전)
- [x] 글자 행간 · 자간을 시안 값으로 맞춰요(D-18). `PopupDetailStyle.swift`에 글자 역할 `PopupDetailText` 16개와 `popupDetailText(_:)`를 두고, 섹션 뷰와 하단 막대의 `ppTextStyle`을 바꿔요. 복사 토스트 · X 글자 · 관리자 버튼은 그대로예요. 확인: V2 Demo 빌드 명령 종료 코드 0, V2 상세 테스트 명령 종료 코드 0, 29개 통과, `PopPangApp` 빌드 명령 `** BUILD SUCCEEDED **`. 눈 확인: Orca 에뮬레이터 스크린샷에서 소개 본문 줄 간격 25.8pt(시안 26), 추천 항목 21.8pt(시안 22), 조회수 배지 높이 약 32pt(계산 31.5pt, 전 36.7pt, 시안 30pt)예요 (커밋 전)
- [x] 데모에 화면 스택(`PopupDetailDemoFeature`, D-19)을 넣어 더보기 목록과 카드 상세가 쌓이게 해요. 확인: V2 Demo 빌드 명령 종료 코드 0, V2 상세 테스트 명령 종료 코드 0, 29개 통과. 눈 확인: Orca 에뮬레이터에서 "이 근처 다른 팝업"의 더보기 → 2열 목록, 목록 카드 → 상세, 뒤로 → 목록, 뒤로 → 처음 상세(스크롤 위치 유지)를 차례로 봤어요 (커밋 전)

### 10. Noto Sans KR 글자 맞추기 (D-20 · D-21 · D-22)

대상: DSKit 새 `Resources/Fonts/NotoSansKR-Variable.ttf` · `NotoSansKR-OFL.txt` · `Sources/Font/UIFont+NotoSansKR.swift` / V2 모듈 `Sections/PopupDetailStyle.swift`, 섹션 뷰 6개(대표 이미지 · 방문 정보 · 소개 · SNS · 카드 목록 · 포스터 카드), `PopupDetailFeatureView.swift`, 새 `Tests/PopupDetailTextTests.swift` / 문서 `design-system.md` · `localization.md`

건드리지 않을 것: DSKit의 S-Core Dream 글꼴 · `ppTextStyle` · `ppStyleFont` · 토큰 · `PopupCategoryTag`, 다른 화면, 상세 모듈의 Reducer · State · Action, 여백 · 간격(이름 위 칩과 카드 칩만 예외), 기존 `PopupDetailFeature`

완료 조건: `mise exec -- tuist generate --no-open`, V2 상세 테스트(글자 역할 테스트 포함), V2 Demo 빌드, `PopPangApp` 빌드가 모두 종료 코드 0이고, Orca 에뮬레이터 화면의 글자 위치를 12/8에 받은 시안 그림과 기준선으로 비교해 차이를 기록해요. 앱 용량은 글꼴을 넣기 전후로 재요

- [x] 시험 작업(커밋 안 함)으로 글꼴 파일을 Mac CoreText 스크래치 도구로 열어 봐요. 확인: 눈 확인: 도구 출력을 읽었어요. 가변 글꼴 하나에 굵기 이름(Regular · Medium · Bold 등)이 들어 있고, 20pt 기본 줄 높이가 28.96pt(1.448배)예요. V2 일본어 문구 중 이 글꼴에 없는 글자는 営 · 読 · 込 · 戻였어요. iOS에서 굵기가 유지되는지와 SwiftUI의 음수 줄 간격은 아래 글자 역할 테스트로 확인했어요
- [x] DSKit에 Noto Sans KR 가변 글꼴과 라이선스를 넣고 `UIFont.notoSansKR(_:size:)`를 더해요. 글꼴을 처음 쓸 때 등록하고, 굵기는 wght 축 값으로 고르고, 시스템 글꼴 대체 목록을 붙여요. 확인: `mise exec -- tuist generate --no-open` 종료 코드 0, 생성된 `TuistFonts+DSKit.swift`에 `NotoSansKR`이 생겼어요. 글꼴 파일 sha256은 google/fonts `ofl/notosanskr/NotoSansKR[wght].ttf`와 같아요 (`2e3b4aa`)
- [x] `PopupDetailStyle.swift`에 시안 전용 색 `PopupDetailColor` 12개, 글자 역할 `PopupDetailText` 18개(글꼴 · 크기 · 행간 · 자간 · 색), 칩 값을 두고(D-22), `popupDetailText(_:)`가 줄 높이를 시안 상자 높이로 맞추게 해요(D-21). 이름 위 칩은 V2 전용 칩으로 그리고, 섹션 뷰의 따로 준 글자색을 지워요. 확인: V2 Demo 빌드 명령 종료 코드 0 (`2e3b4aa`)
- [x] 글자 역할 테스트 `PopupDetailTextTests`를 더해요. 모든 역할이 Noto Sans KR · 시안 크기 · 굵기 축 값인지, "営"이 글리프가 있는 다른 글꼴로 채워지는지, 한 줄 높이가 시안 값인지, 굵기가 실제로 다르게 그려지는지 봐요. 확인: 첫 실행에서 두 줄 제목 높이 74pt(시안 72pt)로 1개 실패를 본 뒤, D-21대로 기대값을 "줄 사이만 글꼴 기본 간격이 남는다"로 바꿨어요. V2 상세 테스트 명령(iPhone 16 Pro) 종료 코드 0, `** TEST SUCCEEDED **`, 5개 묶음 34개 통과 (`2e3b4aa`)
- [x] 앱과 데모를 빌드하고 시안과 비교해요. 확인: V2 Demo 빌드 명령(iPhone 17 · iOS 27) `** BUILD SUCCEEDED **`, `PopPangApp` 빌드 명령(iPhone 17) 종료 코드 0. 눈 확인: Orca 에뮬레이터 스크린샷을 시안 그림과 픽셀로 쟀어요. 시안 2배 그림과 비교한 기간 줄 · 카드 칩 · 카드 이름 · 카드 기간, 1배 그림과 비교한 추천 상자 제목 · 항목은 글자 위치 차이가 0.5pt 이하예요. 소개 본문 줄 간격은 26pt로 시안과 같아요. 소개 제목은 시안보다 3pt 위에 있는데, 섹션 위 여백(24pt, 시안 28pt) 차이 때문이에요. 1배 그림이라 1pt 안팎은 잴 수 없어요 (`2e3b4aa`)
- [x] 앱 용량을 재요. 확인: `du -sk` · `find` · `zip -9` 명령 종료 코드 0. 시뮬레이터 Debug `PopPangApp.app`이 147,256KB이고 그 안에 글꼴 파일이 하나(10,414,588바이트, `DSKit.framework`)만 들어가요. 글꼴을 넣기 전 앱은 이 파일만큼 작아요. zip 최고 압축으로는 5,337,309바이트예요 (`2e3b4aa`)
- [x] `design-system.md`(Noto 글꼴, 상세 전용 값의 예외, 운영 중 글자색)와 `localization.md`(일본 한자 대체)를 고쳐요. 확인: 눈 확인: 문서 diff를 읽었어요 (`2e3b4aa`)

### 11. Figma 배치 통일 (D-23 · D-24 · D-25)

대상: V2 모듈 `Sections/PopupDetailStyle.swift`(`PopupDetailLayout` · `PopupDetailColor` · `PopupDetailLabel` · `glyphOffset`), `PopupDetailFeatureView.swift`, 섹션 파일 6개, `Tests/PopupDetailTextTests.swift`, Demo 앱 주석 / 문서 `design-system.md` · 이 테크 스펙

건드리지 않을 것: DSKit 토큰 · 글꼴, 다른 화면, 상세 모듈의 Reducer · State · Action, 운영 중 판정 규칙(`PopupOpenStatus`)

완료 조건: V2 상세 테스트, V2 Demo 빌드, `PopPangApp` 빌드가 모두 종료 코드 0이고, 에뮬레이터 스크린샷을 시안 그림과 픽셀로 재서 차이를 기록해요

- [x] 여백 · 모서리 · 테두리 · 띠 색을 시안 값으로 바꾸고 `PopupDetailLayout` · `PopupDetailColor`에 모아요(D-23). 테두리는 안쪽으로 그려요. 확인: V2 상세 테스트 명령 종료 코드 0. 눈 확인: iPhone 17 스크린샷에서 칩 362 · 구분선 458.3 · 지도 610.3~728.3 · 길찾기 위 742.3(시안 362 · 458 · 610~728 · 742), SNS 16 / 48 / 25, 띠 8, 소개 아래 32, 카드 목록 위 28 · 두 섹션 사이 56, 공유 버튼 60이 화면 아래 끝에서 30 위로 시안과 같았어요
- [x] 두 줄 팝업 이름을 `PopupDetailLabel`(UILabel)로 그려 줄 높이 36을 지켜요(D-23). 확인: V2 상세 테스트 명령 종료 코드 0, `팝업_이름은_줄마다_시안_행간이다` · `팝업_이름_글자_높이가_SwiftUI_글자와_같다` 통과. 첫 실행에서 UILabel 글자가 0.75pt 아래로 1개 실패한 뒤 `baselineOffset` 보정을 지워 통과했어요
- [x] 추천 대상을 줄마다 항목 하나로 나눠요(D-23). 확인: V2 상세 테스트 명령 종료 코드 0, `추천_대상은_줄마다_항목_하나로_나눈다` 통과. 눈 확인: 추천 상자 높이 110.3, 항목 간격 29.5(시안 30)
- [x] "운영 중" 배지를 숨겨요(D-24). 확인: V2 상세 테스트 명령 종료 코드 0(운영 중 판정 테스트는 그대로 통과). 눈 확인: diff에서 배지가 `showsOpenBadge`가 `true`일 때만 그려지는 것을 읽었어요
- [x] auto 행간 글자를 시안 높이로 옮겨요(D-25). 확인: `auto_행간_글자만_시안_높이로_옮긴다`(18개 역할) · `섹션_제목_글자가_시안_높이에_그려진다` 통과, V2 상세 테스트 명령(iPhone 17) 종료 코드 0, `** TEST SUCCEEDED **`, 38개 통과. 눈 확인: 옮기기 전 스크린샷에서 띠 아래 "팝업 소개" 글자 중심이 41.5(시안 40.5), 공유 버튼 글자 중심이 버튼 가운데보다 1.17 아래(시안 0.25)였어요
- [x] 앱과 데모를 빌드해요. 확인: V2 Demo 빌드 명령(iPhone 17) `** BUILD SUCCEEDED **` 종료 코드 0, `PopPangApp` 빌드 명령(iPhone 17) 종료 코드 0. 눈 확인: 보정 뒤 Demo 스크린샷에서 "팝업 소개" 글자 중심이 띠 아래 40.2(시안 40.5), 소개 본문 첫 줄 위가 띠 아래 75.3(시안 75), 공유 버튼 글자 중심이 버튼 가운데보다 0.17 위(시안 0.25 아래)였고, "운영 중" 배지는 보이지 않았어요
- [x] `design-system.md`에 시안 전용 배치 값 · 안쪽 테두리 · `PopupDetailLabel` · auto 행간 글자 위치를 적어요. 확인: 눈 확인: 문서 diff를 읽었어요
- [x] 글자 위치를 옮긴 뒤 나머지 버튼 · 칩 · 배지를 다시 재요. 확인: 눈 확인: Device Hub 시뮬레이터(iPhone 17) 스크린샷을 시안 2배 · 1배 그림과 픽셀로 쟀어요. 크기는 공유 버튼 60(오른쪽 끝에서 62) · 복사 버튼 34 · 길찾기 버튼 46 · SNS 버튼 48 · 이름 위 칩 26 · 카드 칩 20 · 포스터 200이 시안과 같아요. 글자 위치 차이는 하트 · 찜 수 0.3, 공유 버튼 글자 0.4, 길찾기 글자 0.6, 카드 칩 글자 0.2, 더보기 · › 0.35, 카드 이름 · 기간 0.5, 추천 상자 제목 · 항목 0.5, SNS 제목 0.5, 조회수 배지 글자 0.7 이하예요. 시안 2배 그림은 0.5pt 단위라 이보다 작은 차이는 잴 수 없어요

</details>

### 12. 화면 코드 구조체 분리 (D-26)

대상: V2 모듈 `PopupDetailFeatureView.swift`, `PopupDetailSkeletonView.swift`, `Sections/PopupDetailStyle.swift` · `PopupVisitInfoSection.swift` · `PopupHeroImageSection.swift` · `PopupSourceSection.swift` · `PopupCardListSection.swift` / 문서 `AGENTS.md` · `tca-feature.md` · `swiftstyle.md` · 이 테크 스펙

건드리지 않을 것: Reducer · State · Action, 화면 전환, DI, 모듈 의존성, 여백 · 크기 · 색 값, 새 파일(Tuist 다시 생성이 필요해서 기존 파일 안에 둬요)

완료 조건: V2 상세 테스트, V2 Demo 빌드, `PopPangApp` 빌드가 모두 종료 코드 0이고, 바꾸기 전과 뒤 시뮬레이터 스크린샷이 픽셀로 같아요

- [x] 변수 · 함수로 만든 뷰 13곳과 구조체가 아닌 버튼 7개, 복사 알림을 구조체로 나눠요(D-26). 확인: V2 상세 테스트 명령(iPhone 17) 종료 코드 0, `** TEST SUCCEEDED **`, 38개 통과. 눈 확인: `rg`로 `some View` 계산 프로퍼티 · 함수와 `@ViewBuilder`를 찾아 `ViewModifier.body(content:)` · `popupDetailText(_:)` · `popupDetailBackButton(onBack:)` 수정자만 남은 것을 봤어요
- [x] 앱과 데모를 빌드하고 화면이 그대로인지 봐요. 확인: V2 Demo 빌드 명령(iPhone 17) `** BUILD SUCCEEDED **` 종료 코드 0, `PopPangApp` 빌드 명령(iPhone 17) 종료 코드 0. 눈 확인: 바꾸기 전 코드로 지은 Demo와 바꾼 뒤 Demo를 같은 위치에서 찍어 픽셀로 비교했어요. 첫 화면(상태 막대 아래)과 스크롤 끝 화면은 같았고, 중간 화면(소개 · 추천 상자)은 스크롤이 1pt 다르게 멈춘 것을 빼면 스크롤 내용과 하단 막대가 같았어요
- [x] 뷰 작성 기준을 팀 문서에 적어요. 확인: 눈 확인: `AGENTS.md` 아키텍처 규칙, `tca-feature.md` "하위 view 나누기", `swiftstyle.md` "SwiftUI view" diff를 읽었어요

### 13. 전체 화면 사진 보기 옮기기 (Q8 · D-27)

대상: V2 모듈 `PopupPhotoViewer.swift`(새 파일), `ZoomableRemoteImage.swift`(새 파일), `Sections/PopupHeroImageSection.swift`, `Resources/Localizable.xcstrings` / 이 테크 스펙

건드리지 않을 것: 기존 상세 모듈 `PopupDetailFeature`, Reducer · State · Action, 화면 전환(Path · Destination), 모듈 의존성, Tuist 설정

완료 조건: V2 상세 테스트, V2 Demo 빌드, `PopPangApp` 빌드가 모두 종료 코드 0이고, 시뮬레이터에서 사진 누르기 · 넘기기 · 확대 · 닫기가 동작해요

- [x] 기존 모듈의 뷰어 두 파일과 문구 2개를 V2로 옮기고, 대표 이미지 사진을 누르면 열어요(D-27). 뷰어 위쪽 막대 · 닫기 버튼은 구조체로 나눠요(D-26). 확인: `mise exec -- tuist generate` 성공, V2 상세 테스트 명령(iPhone 17) 종료 코드 0, `** TEST SUCCEEDED **`, 38개 통과
- [x] 앱과 데모를 빌드하고 시뮬레이터에서 눌러 봐요. 확인: V2 Demo 빌드 명령(iPhone 17) `** BUILD SUCCEEDED **` 종료 코드 0, `PopPangApp` 빌드 명령(iPhone 17) 종료 코드 0. 눈 확인: Device Hub 시뮬레이터(iPhone 17)에서 대표 이미지를 누르면 검은 전체 화면 뷰어가 "1 / 2"로 열렸고, 왼쪽으로 밀면 "2 / 2"로 넘어갔고, 두 번 탭하면 확대됐어요. 닫으면 대표 이미지가 "2 / 2"에 남았고, 사진 위에서 시작한 세로 스크롤도 그대로 됐어요
- [x] 사진 보기 브랜치를 지워요. 확인: `orca worktree rm --worktree branch:feature/popup-detail-photo-viewer --delete-branch` 결과 `removed: true`, `git push origin --delete feature/popup-detail-photo-viewer` 결과 `[deleted]`, `git ls-remote --heads origin feature/popup-detail-photo-viewer` 결과 0줄, 세 명령 모두 종료 코드 0. 지우기 전에 그 브랜치에 미커밋 변경이 없고 내용이 `21ebbd9`(#166)와 같은 것을 `git diff 21ebbd9 HEAD`로 봤어요

### 14. 시안 순서 · 지도 마커 맞추기 (D-28)

대상: V2 모듈 `PopupDetailFeatureView.swift`, `PopupDetailSkeletonView.swift`, `Sections/PopupDetailStyle.swift`, `Sections/PopupLocationMapView.swift`, `Sections/PopupVisitInfoSection.swift`, `Resources/Assets.xcassets/Icon`(아이콘 2개), `Resources/Localizable.xcstrings`(찜 버튼 라벨), `Tests/PopupDetailTextTests.swift` / `Docs/architecture/design-system.md`, `Docs/development/testing.md`, 이 테크 스펙

건드리지 않을 것: 기존 상세 모듈 `PopupDetailFeature`, Reducer · State · Action, 화면 전환(Path · Destination), API · DTO, 모듈 의존성, Tuist 설정

완료 조건: V2 상세 테스트, V2 Demo 빌드, `PopPangApp` 빌드가 모두 종료 코드 0이고, 폭 390으로 그린 화면의 섹션 순서와 띠가 시안과 같아요

- [x] 섹션을 방문 정보 → SNS → 소개 → 카드 목록 순서로 바꾸고 띠를 방문 정보 아래 16, SNS 아래 8로 둬요(D-28). 눈 확인: 시안과 같은 내용을 넣어 폭 390으로 그린 그림에서 띠가 852.3~868.3, 957.3~965.3이에요(시안 852~868, 957~965)
- [x] 임시 주황 핀을 시안 마커로 바꾸고 마커 뒤 지도 기호를 숨겨요(D-28). 확인: `지도_마커는_이름_길이와_상관없이_시안_높이다` · `지도_마커_이름표는_글자_너비에_맞춘다` · `지도_마커는_동그라미_가운데가_팝업_위치를_가리킨다` 통과. 첫 실행은 배율 2에서 그림 높이가 73.5로 올림돼 실패했고, 배율 3으로 재서 통과했어요. push 전 리뷰에서 뷰가 화면에 붙기 전 배율로 그린 마커가 흐리게 남을 수 있다고 해서, 배율을 SwiftUI 환경값으로 받고 바뀌면 다시 그려요(`지도_마커는_화면_배율이_바뀌면_다시_그린다` 통과). 눈 확인: Demo 지도에서 마커가 가운데에 있고 뒤로 지도 기호가 비치지 않아요
- [x] 뒤로가기 · 복사 아이콘 색과 빈 하트 아이콘을 시안대로 바꿔요(D-28). 눈 확인: Demo 화면에서 세 아이콘을 봤어요
- [x] 찜 버튼에 VoiceOver 라벨("찜하기" · "찜 해제")을 ko · en · ja로 넣어요. 눈 확인: 임시 테스트로 화면의 접근성 요소를 읽어, 고치기 전 `detail_heart` · `favorite_fill`이던 이름이 "찜하기" · "찜 해제"로 바뀐 것을 봤어요. 임시 테스트는 지웠어요
- [x] 로딩 자리 화면을 새 배치에 맞춰요. 눈 확인: 폭 390으로 그린 그림에서 사진 340, 주소 두 줄, 띠 16, SNS 줄 순서를 봤어요
- [x] 테스트와 빌드를 돌려요. 확인: V2 상세 테스트(iPhone 17e) 종료 코드 0, `** TEST EXECUTE SUCCEEDED **`, 42개 통과. V2 Demo 빌드와 `PopPangApp` 빌드 종료 코드 0

## 근거 1. iOS 코드 (develop `dd54a45`)

<details>
<summary>iOS 코드 조사 표 보기</summary>

| 항목 | 내용 | 근거 |
| --- | --- | --- |
| 상세 상태 | `detailState`(loading/loaded/notFound), `relatedPopupList`, `isDeactivating`, `errorMessage` | `PopupDetailFeature.swift:14-41` |
| 섹션 순서 | `ImageSliderView` → `TitleView` → `InfoView` → `BodyView`, 하단 `BottomTabBarView` | `PopupDetailFeatureView.swift:115-178` |
| 로딩 · 오류 | 스켈레톤, 서버 오류 · 네트워크 실패는 1 · 2 · 4 · 8초 무한 재시도, 404 4301은 notFound | `PopupDetailFeature.swift:163-187` |
| 요청 묶음 | `detailLoaded` 뒤 조회 기록과 비슷한 팝업을 함께 요청 | `PopupDetailFeature.swift:81-89` |
| API 경로 | `V2PopupAPI.apiVersion = .mobile`, 상세 `/user/popups/{uuid}`, 조회 기록 `/popup/{uuid}/view`, 비슷한 팝업 `/user/popups/{uuid}/related`, `.nearby` 없음 | `V2PopupAPI.swift:9-52` |
| 경로 테스트 | 정리본 AFTER 40건, `mobileRoutes.count == 40` | `MobileAPIRouteTests.swift:9-13, 62` |
| DTO | Swagger 필드와 같고 `recommendedAudience` · 홈페이지 · 장소명 없음. 날짜를 못 읽으면 `Date()` | `PopupDetailDTO.swift:9-56` |
| 대표 이미지 | 높이 450 `TabView(.page)`, 왼쪽 아래 조회수 배지, 오른쪽 아래 관리자 버튼, 사진 번호 없음 | `PopupDetailFeatureView.swift:215-268` |
| 뒤로가기 | 툴바 `topBarLeading`의 흰 아이콘(그림자) | `PopupDetailFeatureView.swift:702-726` |
| 주소 복사 | `roadAddress`를 복사하고 "복사되었습니다." 1.5초 | `PopupDetailFeatureView.swift:308-326` |
| SNS | `instaPostUrl`이 있으면 인스타 버튼 하나, X 판별 없음 | `PopupDetailFeatureView.swift:401-442` |
| 화면 전환 closure | `onSelectRelatedPopup`, `onDeactivateComplete`, `onShowReviews`(리뷰 섹션은 주석 처리) | `PopupDetailFeatureView.swift:20-58, 109-112, 392` |
| 상세를 여는 곳 | 탭 공통 `Path.popupDetail`, 검색 `SearchDestinationFeature.Path.popupDetail` | `MainTabFeature.swift:198-207, 611-646` |
| 검색 상태 비교 | `pathStatesEqual`이 popupDetail · reviewDetail만 비교하고 나머지는 false | `MainTabFeature.swift:557-569` |
| 앱 설치 확인 목록 | kakaokompassauth, kakaolink, kakaoplus | `Projects/App/Project.swift:49-53` |
| 지도 SDK | ThirdParty가 NMapsMap · PopPangListKit 링크, 상세 모듈은 ThirdParty에 의존 | `ThirdParty/Project.swift:26,28`, `PopupDetailFeature/Project.swift:15-19` |
| 지도 탭 지도 뷰 | internal `NaverMapView`, `NaverMapCoordinator.shared` 싱글턴 | `MapFeatureV2/.../NaverMapSupport.swift:8,28-29` |
| DSKit 아이콘 | `Button/homepage`는 집 모양, `Navigation/navigationButton`은 오른쪽 화살표, `Count/viewCount`는 눈 모양. 지구본 · 길찾기 · X 아이콘 없음 | `DSKit/Resources/Assets.xcassets` (이미지를 열어 확인) |
| 색 토큰 | `PPColor.success` = `mainGreen` #006813, `brand` = #FF7A00 | `PPColor.swift:8-36`, `UIConstants.swift:13-35` |
| 문구 | 한국어 원문 키, ko · en · ja 직접, `"%@ - %@"`, "운영 장소 · 날짜 · 시간" 키 | `Localizable.xcstrings:10, 244-316` |

</details>

## 근거 2. Android 코드 (main `7cef3a8`)

<details>
<summary>Android 코드 조사 표 보기</summary>

| 항목 | 내용 | 근거 |
| --- | --- | --- |
| 출처 판별 | `instaPostUrl` trim → `x_` 제거 → URL 파싱. 호스트 x.com · twitter.com이면 X, `x_`+숫자면 `https://x.com/i/web/status/{id}`, instagram.com이면 인스타그램, 그 밖의 http(s)는 홈페이지 | `model/PopupSourceLink.kt` |
| SNS 버튼 | 48dp 정사각형, 배경 #F2F2F2, X는 글자 "X", 라벨 "인스타그램" · "X에서 보기" · "홈페이지" | `PopupDetailLinks.kt:87-95` |
| 근처 팝업 | 화면 구성 때 비슷한 팝업과 따로 호출, 실패하면 빈 목록, 0개면 섹션 숨김 | `ContentDetail.kt:47-52`, `PopupRelatedViewModel.kt:26-32` |
| 카드 | 150×200dp 포스터, 칩(첫 값), 이름 1줄, "MM.dd ~ MM.dd" | `PopupDetailLayout.kt:214-228` |
| 더보기 | 같은 화면 안에서 2열 목록으로 바꿔 그림, 서버 순서 그대로 | `ContentDetail.kt:97-105`, `ContentScreen.kt:134-195` |
| 추천 대상 | `recommendedAudience: String? = null`, trim 결과가 비면 카드 숨김, 한 덩어리 글 | `PopupEvent.kt:28`, `PopupDetailLayout.kt:91-107` |
| 사진 번호 | 1장 이상이면 "현재 / 전체", 1장이어도 "1 / 1" | `PopupDetailLayout.kt:183-186` |
| 관리자 버튼 | 대표 이미지 오른쪽 위 | `PopupDetailLayout.kt:187-191` |
| 지도 미리보기 | 네이버 지도, 118dp, 모서리 12dp, 줌 15, 마커 1, 라이트 모드, 제스처 끔, 탭 동작 없음 | `PopupVisitInfo.kt:117-129` |
| 길찾기 | 좌표 유효면 `nmap://route/public?dlat&dlng&dname&appname`, 아니면 `nmap://search?query&appname`, 미설치면 스토어 | `PopupDetailLinks.kt:33-75` |
| 운영 중 | Asia/Seoul, 매 분, 날짜 포함, 시작 포함 · 종료 제외, 24:00 자정, 시작 = 종료면 아님, 자정 넘김, 파싱 실패 false. 배지 색 배경 #E3F4EA · 글자 #1E8A4C | `PopupVisitInfo.kt:72-114, 80-81` |
| 주소 줄 | 지번(없으면 도로명)이 주 줄, 도로명이 다르면 회색 보조 줄, 복사는 도로명 우선 | `PopupVisitInfo.kt:43-55` |
| 공유 | 공유 버튼 아래 여백 2dp | `PopupDetailLayout.kt:123-127` |
| 뒤로가기 | 대표 이미지 안 44dp 원형, 이미지와 함께 스크롤 | `PopupDetailLayout.kt:169-176`, `9046e26` |
| 더보기 전환 문제 | 상세 위에 목록을 겹쳐 열 때 뒤 화면이 비침 → 한 화면이 하나만 그리게 고침 | `ff99580` |

</details>

## 근거 3. 서버 API와 팀 대화 (2026-12-08)

<details>
<summary>Swagger와 팀 대화 표 보기</summary>

| 항목 | 내용 | 근거 |
| --- | --- | --- |
| 상세 응답 필드 | popupUuid, name, startDate(date), endDate(date), openTime(time, 예 10:30), closeTime(time, 예 22:00), address, roadAddress, region, latitude, longitude, instaPostId, instaPostUrl, captionSummary, imageUrlList, mediaType(IMAGE · CAROUSEL_ALBUM · VIDEO), recommendList, favoriteCount, viewCount, isFavorited | 팀 Swagger `V2UserPopupResponseDto` |
| 근처 팝업 | `GET /api/v2/mobile/user/popups/{popupUuid}/nearby`, 경로 값만 받음. "현재 팝업을 제외하고 오늘 진행 중인 활성 팝업을 반경 제한 없이 가까운 순으로 최대 10개 반환합니다. 기준 좌표가 없으면 빈 배열을 반환합니다." | 팀 Swagger |
| 비슷한 팝업 | `GET /api/v2/mobile/user/popups/{popupUuid}/related`, 경로 값만 받음 | 팀 Swagger |
| X 구분 | "DB 변경 없음. post_url 접두사('x_~~~')로 구분", 최근 3개월 X 비율 3.3% | 팀 대화(서버) |
| 근처 API 배포 | "운영 배포됨. 현재 팝업 제외, 진행 중 팝업을 가까운 순으로 반경 제한 없이 최대 10개" | 팀 대화(서버) |
| 추천 대상 | `recommend_audience`(nullable) 컬럼 추가, ETL이 `POST /api/v1/popup`에 `recommendedAudience` 문자열로 보냄. 상세 응답에는 실제 문구가 쌓이면 추가 | 팀 대화(서버) |
| 길찾기 | 클라이언트가 '지도 앱으로 길찾기'에 네이버지도를 넣음 | 팀 대화(iOS) |
| Android 반영 | 사진 번호 · 조회수, 지도 미리보기 · 네이버지도 길찾기, 더보기 전체 목록, 공유 버튼 아래 여백 2dp, 근처 10개와 네이버지도 목적지 실기기 확인 | 팀 대화(Android) |

</details>

## 근거 4. 웹 문서 (2026-12-08 확인)

<details>
<summary>웹 조사 표 보기</summary>

| 항목 | 내용 | 근거 |
| --- | --- | --- |
| URL Scheme 형식 | `nmap://{action}?{params}`, `appname` 필수(iOS는 번들 ID), 이름 · 검색어는 URL 인코딩 | https://guide.ncloud-docs.com/docs/application-maps-url-scheme-vpc.md (작성일 확인 못 함) |
| 길찾기 | `/route/public` · `car` · `walk` · `bicycle`, 목적지 `dlat` · `dlng` 필수, `dname` 선택, 출발지를 빼면 현재 위치 | 같은 문서 |
| 좌표 범위 | 위도 31.43~44.35, 경도 122.37~132.00 | 같은 문서 |
| 설치 확인 | `LSApplicationQueriesSchemes`에 `nmap`, 미설치면 App Store `id311867728` | 같은 문서 |
| 지도 뷰 제스처 | `NMFMapView`의 `scrollGestureEnabled` 등 제스처 속성(기본 YES), 탭은 `touchDelegate` | https://navermaps.github.io/ios-map-sdk/reference/Classes/NMFMapView.html |
| 라이트 모드 | iOS `liteModeEnabled`가 있지만 레퍼런스에 "더 이상 권장되지 않음" 표시 | 같은 레퍼런스 |
| Static Map | `GET .../map-static/v2/raster`, 헤더 키 두 개, 무료 한도와 과금 조건은 검색 요약으로만 확인 | https://api.ncloud-docs.com/docs/ai-naver-mapsstaticmap-raster |

</details>

## 진행과 이력

<details>
<summary>구현 기록과 버전 이력 보기</summary>

### 구현 기록 (`2f39606` · 기준 `21ebbd9`, 2026-12-08)

![팝업 상세 v2 개선 구현 아키텍처 변경(실제, 커밋 전)](images/popup-detail-v2-improvement-arch.svg)

```text
범례: + 추가   ~ 변경   - 삭제   (그대로) 바꾸지 않고 씀   지운 멤버는 [-…-]

App                      ~ Project.swift (App)  LSApplicationQueriesSchemes에 nmap (Q6)
Features MainTabFeature  ~ MainTabFeature · View  탭 공통 Path에 popupCollection · 목록 destination (탭바 유지)
                         ~ SearchDestinationFeature  검색 Path에 popupCollection · 목록 destination (탭바 숨김)
                         ~ PopupDetailDestinationFeature  + showPopupCollection delegate · [-relatedPopupSelected · deactivateCompleted-]
                         ~ Project.swift · Dependencies (MainTab)  의존성 · import를 PopupDetailFeatureV2로 (D-15)
Features DetailV2        + PopupDetailFeature · View  근처 목록 · 카드 · 더보기 delegate · 화면 전환 closure 없음
                         + 상세 섹션 뷰 · PopupPosterCard  대표 이미지 · 방문 정보 · 소개 · SNS · 카드 목록 · Figma 시안 모양 · 선 아이콘 (D-16) · 글자 역할 (D-21 · D-22)
                         + PopupLocationMapView · ContainerView  NMFMapView, 제스처 끔, 시안 마커(D-28) · pivot으로 마커 전체를 가운데에
                         + PopupOpenStatus · NaverMapLink  운영 중 판정 · nmap URL
                         + PopupDetailFormat  기간 · 카드 기간 · 운영 시간 표기
                         + PopupCollectionFeature · View  더보기 2열 목록, 중복 제거
                         + PopupCollectionKind  related · nearby
                         + PopupDetailClient  getNearbyPopupList 포함
                         + PopupDetailSkeletonView  새 배치
                         + Localizable.xcstrings  상세 문구 + 새 문구 14개
                         + PopupDetailFeatureV2DemoApp.swift  카드 5개씩, 지도 키 넣기, 카드 이동 없음
                         + Project.swift (PopupDetailFeatureV2)  타깃 3개 · 번들 ID .v2 (D-15) · Demo는 앱 번들 ID · 지도 키 · KakaoShareManager 복사
Domain                   ~ PopupUsecaseProtocol · Impl  + getNearbyPopupList
                         ~ PopupRepositoryProtocol  + getNearbyPopupList
                         ~ PopupDetail  + sourceLink · + recommendedAudience (Q2)
                         + PopupSourceLink  instagram · x · website
Data                     ~ PopupRepositoryImpl  + getNearbyPopupList
                         ~ V2PopupAPI  + nearby /user/popups/{uuid}/nearby
                         ~ PopupDetailDTO · PopupFieldMapping  출처 판별 매핑 · + recommendedAudience (Q2)
Shared                   + UIFont+NotoSansKR (DSKit)  Noto Sans KR 가변 글꼴 · OFL (D-20) · 일본 한자 대체 글꼴
                         ~ PPColor (DSKit)  + successSubtle (운영 중 배지 배경) · + brandStrong (시안 진한 주황, D-17)
                         (그대로) NMapsMap (ThirdParty)  Project.swift 그대로
                         (그대로) PopPangListKit (ThirdParty)  VerticalGridLayout 2열
Tuist                    ~ Package.swift (Tuist)  KakaoSDK 주석에 V2 모듈 이름
테스트                   ~ MobileAPIRouteTests · PopupRepositoryTests  nearby 경로(41건) · 응답 4개
                         + PopupDetailMappingTests  출처 판별 · 추천 대상
                         + PopupDetailFeatureTests (V2)  근처 · 카드 선택 · 더보기 · 비활성화
                         + PopupDetailTextTests  글꼴 · 굵기 · 줄 높이 · 일본 한자 대체
                         + PopupOpenStatusTests · NaverMapLinkTests  운영 중 · 길찾기 URL
                         + PopupCollectionFeatureTests  카드 선택 · 중복 제거
                         ~ MainTabFeatureTests  래퍼 delegate · 목록 push · 닫기 (탭 · 검색)
문서                     ~ Docs/architecture · Docs/development  api-v2-migration · architecture · design-system · localization · poppang-listkit · tca-navigation · testing

흐름: MainTabFeature · View → PopupDetailDestinationFeature(path delegate), MainTabFeature · View → PopupCollectionFeature · View(push), SearchDestinationFeature → PopupCollectionFeature · View(push), PopupDetailDestinationFeature → PopupDetailFeature · View(Scope), PopupDetailFeature · View → 상세 섹션 뷰 · PopupPosterCard(배치), 상세 섹션 뷰 · PopupPosterCard → PopupLocationMapView · ContainerView(지도 상자), 상세 섹션 뷰 · PopupPosterCard → PopupOpenStatus · NaverMapLink(판정 · URL), 상세 섹션 뷰 · PopupPosterCard → PopupDetailFormat(표기), PopupDetailFeature · View → PopupDetailClient(근처 · 연관), PopupDetailClient → PopupUsecaseProtocol · Impl(근처 조회), PopupUsecaseProtocol · Impl → PopupRepositoryProtocol(위임), PopupRepositoryImpl → PopupRepositoryProtocol(채택), PopupRepositoryImpl → V2PopupAPI(asyncRequest), PopupDetailDTO · PopupFieldMapping → PopupDetail(toEntity), PopupDetailDTO · PopupFieldMapping → PopupSourceLink(출처 판별), PopupLocationMapView · ContainerView → NMapsMap (ThirdParty), PopupCollectionFeature · View → PopPangListKit (ThirdParty)(격자), Project.swift · Dependencies (MainTab) → Project.swift (PopupDetailFeatureV2)(의존), 상세 섹션 뷰 · PopupPosterCard → UIFont+NotoSansKR (DSKit)(글꼴)
```

구현은 안 그림과 같은 레이어 · 타입을 건드렸어요. 상세 모듈의 타입은 D-15에 따라 모두 새 모듈 `PopupDetailFeatureV2`에 있어서 그림에서는 추가(+)예요. 기존 `PopupDetailFeature`는 develop과 같아서 그림과 파일 표에 없어요. 안에 없던 타입은 표기 도우미 `PopupDetailFormat`, 10단계의 글꼴 `UIFont+NotoSansKR`(DSKit)과 테스트 `PopupDetailTextTests`이고, 안에 없던 레이어는 주석 한 줄을 고친 `Tuist`예요. 문서 레이어는 안 그림에 없었지만 체크리스트 `대상:`에 있던 문서예요.

커밋: `a511cd2` (Data · Domain: 근처 팝업 API, 출처 링크 · 추천 대상), `2f39606` (상세 V2 모듈, MainTab · App · DSKit 연결, 문서). 테크 스펙과 `AGENTS.md`의 저장 경로는 그다음 커밋이에요.

**파일 표** (커밋 `a511cd2` · `2f39606`)

| 레이어 | 추가 | 변경 | 삭제 |
| --- | --- | --- | --- |
| App | | `Projects/App/Project.swift` | |
| Features · MainTabFeature | | `Projects/Features/MainTabFeature/Project.swift`, `Projects/Features/MainTabFeature/Sources/MainTabFeature.swift`, `Projects/Features/MainTabFeature/Sources/MainTabFeatureDependencies.swift`, `Projects/Features/MainTabFeature/Sources/MainTabFeatureView.swift` | |
| Features · PopupDetailFeatureV2 | `Projects/Features/PopupDetailFeatureV2/Demo/Sources/PopupDetailFeatureV2DemoApp.swift`, `Projects/Features/PopupDetailFeatureV2/Project.swift`, `Projects/Features/PopupDetailFeatureV2/Resources/Localizable.xcstrings`, `Projects/Features/PopupDetailFeatureV2/Sources/Dependency/PopupDetailClient.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Presentation/PopupCollection/PopupCollectionFeature.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Presentation/PopupCollection/PopupCollectionFeatureView.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Presentation/PopupCollection/PopupCollectionKind.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Presentation/PopupDetailFeature.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Presentation/PopupDetailFeatureView.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Presentation/PopupDetailSkeletonView.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Presentation/Sections/PopupCardListSection.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Presentation/Sections/PopupHeroImageSection.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Presentation/Sections/PopupIntroSection.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Presentation/Sections/PopupLocationMapView.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Presentation/Sections/PopupPosterCard.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Presentation/Sections/PopupSourceSection.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Presentation/Sections/PopupVisitInfoSection.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Support/KakaoShareManager.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Support/NaverMapLink.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Support/PopupDetailFormat.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Support/PopupOpenStatus.swift` | | |
| Domain | `Projects/Domain/Sources/Entities/PopupSourceLink.swift` | `Projects/Domain/Sources/Entities/PopupDetail.swift`, `Projects/Domain/Sources/RepositoryProtocol/PopupRepositoryProtocol.swift`, `Projects/Domain/Sources/Usecase/Implementations/PopupUsecaseImpl.swift`, `Projects/Domain/Sources/Usecase/Protocols/PopupUsecaseProtocol.swift` | |
| Data | | `Projects/Data/Sources/DTO/PopupDTO.swift`, `Projects/Data/Sources/DTO/PopupDetailDTO.swift`, `Projects/Data/Sources/Remote/V2PopupAPI.swift`, `Projects/Data/Sources/RepositoryImpl/PopupRepositoryImpl.swift` | |
| Shared | | `Projects/Shared/DSKit/Sources/Token/PPColor.swift` | |
| Tuist | | `Tuist/Package.swift` (KakaoSDK 주석) | |
| 테스트 | `Projects/Data/Tests/PopupDetailMappingTests.swift`, `Projects/Features/PopupDetailFeatureV2/Tests/NaverMapLinkTests.swift`, `Projects/Features/PopupDetailFeatureV2/Tests/PopupCollectionFeatureTests.swift`, `Projects/Features/PopupDetailFeatureV2/Tests/PopupDetailFeatureTests.swift`, `Projects/Features/PopupDetailFeatureV2/Tests/PopupOpenStatusTests.swift` | `Projects/Data/Tests/MobileAPIRouteTests.swift`, `Projects/Data/Tests/PopupRepositoryTests.swift`, `Projects/Features/MainTabFeature/Tests/MainTabFeatureTests.swift` | |
| 문서 | | `Docs/architecture/api-v2-migration.md`, `Docs/architecture/architecture.md`, `Docs/architecture/design-system.md`, `Docs/architecture/poppang-listkit.md`, `Docs/architecture/tca-navigation.md`, `Docs/development/testing.md` | |
| 기존 PopupDetailFeature · Core · ThirdParty · 다른 feature | 바뀌지 않음 | | |

**계획 밖 변경**

| 파일 | 이유 | 결정 번호 |
| --- | --- | --- |
| `Projects/Features/PopupDetailFeatureV2/Sources/Support/PopupDetailFormat.swift` | 기간 "yy.MM.dd ~ yy.MM.dd", 카드 기간 "MM.dd ~ MM.dd", 운영 시간 "HH:mm – HH:mm"을 방문 정보 섹션과 포스터 카드가 함께 써서 한 곳에 모았어요 | D-12 |
| `Projects/Features/PopupDetailFeatureV2/` 전체, `Projects/Features/MainTabFeature/Project.swift`, `MainTabFeatureDependencies.swift`, `Docs/architecture/architecture.md`, `Tuist/Package.swift` | 사용자가 기존 모듈을 두고 새 V2 모듈로 진행하라고 해서 8단계를 더했어요. MainTab 의존성 변경은 승인을 받았어요 | D-15 |
| `Projects/Features/PopupDetailFeatureV2/Project.swift`(Demo 번들 ID · `NMFClientID` · `Secrets.xcconfig`), `Demo/Sources/PopupDetailFeatureV2DemoApp.swift`(지도 키 넣기), `Sources/Presentation/Sections/PopupLocationMapView.swift`(마커 순서 · 가운데 맞춤) | 사용자가 데모에서 지도가 안 보인다고 해서 키를 넣었고, 키를 넣고 보니 마커가 안 보이거나 어긋나서 고쳤어요 | D-5 |
| `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets`(새 아이콘 9개), `Sources/Presentation/Sections/PopupDetailStyle.swift`(새 파일: 좌우 여백 · 아이콘), `PopupDetailFeatureView.swift`, `Sections/` 섹션 뷰 7개, `Demo/Sources/PopupDetailFeatureV2DemoApp.swift`(카드 5개씩), `Docs/architecture/design-system.md` | 사용자가 Figma 시안과 다른 부분(아이콘 · 더보기 · 크기)을 반영하고, 지도 마커를 가운데에 두고, 데모 카드를 5개씩 넣어 달라고 했어요. 9단계로 더했어요 | D-16 |
| `Projects/Shared/DSKit/Sources/Token/PPColor.swift`(`brandStrong`), `PopupDetailFeatureView.swift`(공유 버튼 색), `Sections/PopupVisitInfoSection.swift`(아이콘 색), `Docs/architecture/design-system.md`(색 표) | 사용자가 공유 버튼이 시안보다 밝다고 알려 시안 색으로 바꿨어요. DSKit 공개 토큰 추가는 승인을 받았어요 | D-17 |
| `Sections/PopupDetailStyle.swift`(`PopupDetailText`), `PopupDetailFeatureView.swift`, `Sections/` 섹션 뷰 6개(대표 이미지 · 방문 정보 · 소개 · SNS · 카드 목록 · 포스터 카드) | 사용자가 자간 · 행간이 시안과 같은지 물어, 비교해 보니 앱이 자간 +2% · 행간 약 1.59배로 시안보다 넓어서 맞췄어요 | D-18 |
| `Demo/Sources/PopupDetailFeatureV2DemoApp.swift`(데모 화면 스택) | 사용자가 데모에서 더보기를 눌러도 반응이 없다고 알려, 데모에도 delegate를 받는 스택을 넣었어요 | D-19 |
| `Projects/Shared/DSKit/Resources/Fonts/`(Noto Sans KR 글꼴 · 라이선스), `Projects/Shared/DSKit/Sources/Font/UIFont+NotoSansKR.swift`, `Sections/PopupDetailStyle.swift`(`PopupDetailColor` · `PopupDetailText` · 칩 값), `PopupDetailFeatureView.swift`, `Sections/` 섹션 뷰 6개, `Tests/PopupDetailTextTests.swift`, `Docs/architecture/design-system.md`, `Docs/development/localization.md` | 사용자가 상세 글자가 Figma와 전혀 맞지 않는다며 Noto Sans KR로 똑같이 맞추자고 했어요. DSKit에 공개 함수와 글꼴 파일을 더하는 계획을 승인받아 10단계로 더했어요 | D-20 · D-21 · D-22 |
| `Sections/PopupDetailStyle.swift`(`PopupDetailLayout` 배치 값 · `PopupDetailColor` 띠 · 테두리 색 · `PopupDetailLabel`), `PopupDetailFeatureView.swift`, 섹션 파일 6개, `Tests/PopupDetailTextTests.swift`, `Docs/architecture/design-system.md` | 사용자가 시안과 다른 여백 · 모서리를 모두 대조해 맞추라고 승인했어요. 두 줄 이름은 UIKit으로 감싸 그리자고 했어요. 11단계로 더했어요 | D-23 |
| `Sections/PopupVisitInfoSection.swift`(`showsOpenBadge`), `Sections/PopupDetailStyle.swift`(`glyphOffset`), `Tests/PopupDetailTextTests.swift`, `Demo/Sources/PopupDetailFeatureV2DemoApp.swift`(주석), `Docs/architecture/design-system.md` | 사용자가 "운영 중" 배지를 숨기라고 했고, 글자 크기 · 자간 · 행간까지 시안과 정확히 맞추라고 해서 auto 행간 글자 위치를 고쳤어요. 11단계에 넣었어요 | D-24 · D-25 |
| `PopupDetailFeatureView.swift`, `PopupDetailSkeletonView.swift`, `Sections/` 파일 5개(`PopupDetailStyle` · `PopupVisitInfoSection` · `PopupHeroImageSection` · `PopupSourceSection` · `PopupCardListSection`), `AGENTS.md`, `Docs/architecture/tca-feature.md`, `Docs/development/swiftstyle.md` | 사용자가 변수 · 함수로 만든 뷰를 금지하고 버튼 · 섹션을 구조체로 나누라고 했고, 그 기준을 하네스에 적으라고 했어요. 12단계로 더했어요 | D-26 |
| `Sources/Presentation/PopupPhotoViewer.swift`(새 파일), `Sources/Presentation/ZoomableRemoteImage.swift`(새 파일), `Sections/PopupHeroImageSection.swift`, `Resources/Localizable.xcstrings`(문구 2개) | 사용자가 사진 보기 브랜치를 없애고 그 기능을 이 브랜치로 가져오라고 했어요. 13단계로 더했어요 | D-27 |
| `PopupDetailFeatureView.swift`, `PopupDetailSkeletonView.swift`, `Sections/PopupDetailStyle.swift`, `Sections/PopupLocationMapView.swift`, `Sections/PopupVisitInfoSection.swift`, `Resources/Assets.xcassets/Icon`(`detail_heart` · `detail_store`), `Tests/PopupDetailTextTests.swift`, `Docs/architecture/design-system.md`, `Docs/development/testing.md` | 사용자가 시안과 다시 비교해 다른 곳을 시안대로 고치라고 했어요. 14단계로 더했어요 | D-28 |

**10단계에서 더한 파일** (`2e3b4aa`, D-20 · D-21 · D-22)

- 글꼴: `Projects/Shared/DSKit/Resources/Fonts/NotoSansKR-Variable.ttf`, `Projects/Shared/DSKit/Resources/Fonts/NotoSansKR-OFL.txt`
- 코드: `Projects/Shared/DSKit/Sources/Font/UIFont+NotoSansKR.swift`
- 테스트: `Projects/Features/PopupDetailFeatureV2/Tests/PopupDetailTextTests.swift`
- 고친 파일은 `PopupDetailStyle.swift`, `PopupDetailFeatureView.swift`, 섹션 뷰 6개(`PopupHeroImageSection` · `PopupVisitInfoSection` · `PopupIntroSection` · `PopupSourceSection` · `PopupCardListSection` · `PopupPosterCard`), `Docs/architecture/design-system.md`, `Docs/development/localization.md`예요.

**11단계에서 고친 파일** (D-23 · D-24 · D-25)

- 코드: `PopupDetailStyle.swift`, `PopupDetailFeatureView.swift`, `Demo/Sources/PopupDetailFeatureV2DemoApp.swift`(주석), 섹션 파일 6개(`PopupHeroImageSection` · `PopupVisitInfoSection`(이름 `PopupTitleSection` 포함) · `PopupIntroSection` · `PopupSourceSection` · `PopupCardListSection` · `PopupPosterCard`)
- 테스트: `Projects/Features/PopupDetailFeatureV2/Tests/PopupDetailTextTests.swift`
- 문서: `Docs/architecture/design-system.md`
- 새 파일은 없어요.

**14단계에서 더하고 고친 파일** (D-28)

- 새 파일: `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_heart.imageset/Contents.json`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_heart.imageset/detail_heart.svg`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_store.imageset/Contents.json`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_store.imageset/detail_store.svg`
- 고친 파일: `PopupDetailFeatureView.swift`, `PopupDetailSkeletonView.swift`, `Sections/PopupDetailStyle.swift`, `Sections/PopupLocationMapView.swift`, `Sections/PopupVisitInfoSection.swift`, `Projects/Features/PopupDetailFeatureV2/Resources/Localizable.xcstrings`(찜 버튼 라벨 2개), `Tests/PopupDetailTextTests.swift`
- 문서: `Docs/architecture/design-system.md`(아이콘 목록), `Docs/development/testing.md`(테스트 수)

**13단계에서 더하고 고친 파일** (D-27)

- 새 파일: `Projects/Features/PopupDetailFeatureV2/Sources/Presentation/PopupPhotoViewer.swift`, `Projects/Features/PopupDetailFeatureV2/Sources/Presentation/ZoomableRemoteImage.swift`
- 고친 파일: `Sections/PopupHeroImageSection.swift`, `Resources/Localizable.xcstrings`("닫기" · "사진 크게 보기", 기존 모듈의 en · ja 번역 그대로)

**12단계에서 고친 파일** (D-26)

- 코드: `PopupDetailFeatureView.swift`, `PopupDetailSkeletonView.swift`, `Sections/PopupDetailStyle.swift`(`PopupDetailIconImage`), `Sections/PopupVisitInfoSection.swift`, `Sections/PopupHeroImageSection.swift`, `Sections/PopupSourceSection.swift`, `Sections/PopupCardListSection.swift`
- 문서: `AGENTS.md`, `Docs/architecture/tca-feature.md`, `Docs/development/swiftstyle.md`
- 새 파일은 없어요.

**9단계에서 더한 파일** (`cee458c`, D-16)

- 코드: `Projects/Features/PopupDetailFeatureV2/Sources/Presentation/Sections/PopupDetailStyle.swift`
- 아이콘 에셋: `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Contents.json`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/Contents.json`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_back.imageset/Contents.json`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_back.imageset/detail_back.svg`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_calendar.imageset/Contents.json`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_calendar.imageset/detail_calendar.svg`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_chevron_right.imageset/Contents.json`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_chevron_right.imageset/detail_chevron_right.svg`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_clock.imageset/Contents.json`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_clock.imageset/detail_clock.svg`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_copy.imageset/Contents.json`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_copy.imageset/detail_copy.svg`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_eye.imageset/Contents.json`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_eye.imageset/detail_eye.svg`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_instagram.imageset/Contents.json`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_instagram.imageset/detail_instagram.svg`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_navigation.imageset/Contents.json`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_navigation.imageset/detail_navigation.svg`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_pin.imageset/Contents.json`, `Projects/Features/PopupDetailFeatureV2/Resources/Assets.xcassets/Icon/detail_pin.imageset/detail_pin.svg`
- 고친 파일은 위 파일 표의 V2 모듈 파일(`PopupDetailFeatureView.swift`, 섹션 뷰 7개, Demo 앱)과 `Docs/architecture/design-system.md`예요.

**바꾸지 않고 쓴 것**

- `NMapsMap`의 `NMFMapView` · `NMFMarker`, PopPangListKit의 `VerticalGridLayout`, DSKit의 `PopupCategoryTag` · `MainOrangeButton` · `PPSkeletonBlock` · `ppToolbar`예요. 공유의 `KakaoShareManager`는 기존 모듈 파일을 새 모듈에 그대로 복사했어요.

**연동한 것**

- 서버 `GET /api/v2/mobile/user/popups/{popupUuid}/nearby`를 V2 토큰으로 불러요. 응답은 기존 팝업 목록 DTO로 읽어요.
- 네이버지도 URL(`nmap://route/public`, `nmap://search`)과 App Store 네이버지도 페이지(`id311867728`)로 보내요.
- 서버가 상세 응답에 `recommendedAudience`를 넣으면 앱 업데이트 없이 추천 카드가 보여요. 아직 응답에는 없어요.

**검증 결과** (모두 이번 작업에서 직접 실행)

1~7단계(옮기기 전 모듈에서 실행):

- `mise exec -- tuist build PopPangApp` 종료 코드 0
- Data 테스트 명령(`-scheme Data`) 종료 코드 0, 135개 통과
- 상세 테스트 명령(`-scheme PopupDetailFeature -only-testing:PopupDetailFeatureTests`) 종료 코드 0, 29개 통과
- MainTab 테스트 명령(`-scheme MainTabFeature -only-testing:MainTabFeatureTests`) 종료 코드 0, 14개 통과. 구현 전에는 종료 코드 65(컴파일 실패)였어요
- Demo 빌드 명령(`-scheme PopupDetailFeatureDemo`) 종료 코드 0
- Release 기기용 빌드 `xcodebuild build -workspace PopPang.xcworkspace -scheme PopPangApp -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO` 종료 코드 0, `** BUILD SUCCEEDED **`. 툴바 규칙(`architecture.md`)대로 링크까지 성공했어요. 서명은 끄고 빌드했어요
- 시뮬레이터 눈 확인: 스크래치 UI 테스트로 데모를 넘기며 찍은 화면에서 섹션 순서, 구분 띠, 추천 카드, SNS 버튼, 두 카드 목록, 스켈레톤, 고정된 흰 원형 뒤로가기를 봤어요

8단계(새 모듈로 옮긴 뒤 실행):

- `mise exec -- tuist generate --no-open` 종료 코드 0
- V2 상세 테스트 명령(`-scheme PopupDetailFeatureV2 -only-testing:PopupDetailFeatureV2Tests`) 종료 코드 0, 29개 통과
- 기존 상세 테스트 명령(`-scheme PopupDetailFeature -only-testing:PopupDetailFeatureTests`) 종료 코드 0, 8개 통과
- MainTab 테스트 명령 종료 코드 0, 14개 통과
- V2 Demo 빌드 명령(`-scheme PopupDetailFeatureV2Demo`) 종료 코드 0, 기존 Demo 빌드 명령(`-scheme PopupDetailFeatureDemo`) 종료 코드 0
- `mise exec -- tuist build PopPangApp` 종료 코드 0
- `git diff --exit-code dd54a45 -- Projects/Features/PopupDetailFeature` 종료 코드 0
- 시뮬레이터에 V2 Demo를 설치해 띄우고(`simctl launch` 종료 코드 0) 첫 화면의 새 배치를 봤어요

기준을 옮긴 뒤(`origin/develop` `21ebbd9`, 커밋 전에 실행):

- `mise exec -- tuist generate --no-open` 종료 코드 0
- V2 상세 테스트 명령 종료 코드 0, 29개 통과
- 기존 상세 테스트 명령 종료 코드 0, 8개 통과(#166이 들어온 기존 모듈)
- MainTab 테스트 명령 종료 코드 0, 14개 통과
- Data 테스트 명령 종료 코드 0, 135개 통과
- `mise exec -- tuist build PopPangApp` 종료 코드 0
- `git diff --exit-code 21ebbd9 -- Projects/Features/PopupDetailFeature` 종료 코드 0(커밋 뒤 실행)
- Release 기기용 빌드는 기준을 옮긴 뒤 다시 돌리지 않았어요. 앱이 링크하는 코드는 `dd54a45` 기준에서 확인한 것과 같아요

9단계(Figma 시안 반영, 커밋 전에 실행):

- `mise exec -- tuist generate --no-open` 종료 코드 0
- V2 Demo 빌드 명령(`-scheme PopupDetailFeatureV2Demo`, iPhone 17 · iOS 27) `** BUILD SUCCEEDED **`
- V2 상세 테스트 명령(iPhone 16 Pro · iOS 18.3) `** TEST SUCCEEDED **`, 4개 묶음 29개 통과
- `PopPangApp` 빌드 명령(`xcodebuild -scheme PopPangApp`, iPhone 16 Pro) 종료 코드 0
- Orca 에뮬레이터(iPhone 17 · iOS 27)에 V2 Demo를 설치해 띄우고(`simctl launch` 종료 코드 0) 위에서 아래까지 넘기며 시안과 비교했어요. 지도 핀 위치는 스크린샷 픽셀로 쟀어요(9단계 셋째 항목)
- 진한 주황(D-17) 뒤: V2 Demo 빌드 `** BUILD SUCCEEDED **`, V2 상세 테스트 29개 통과(종료 코드 0), `PopPangApp` 빌드 종료 코드 0. 스크린샷 픽셀로 공유 버튼과 세 아이콘이 #E8590C인 것을 봤어요
- 행간 · 자간(D-18)과 데모 스택(D-19) 뒤: V2 Demo 빌드 종료 코드 0(경고는 TCA `@Reducer` 매크로 전개의 Sendable 경고뿐), V2 상세 테스트 종료 코드 0(xcresult: 29개 중 29개 통과), `PopPangApp` 빌드 `** BUILD SUCCEEDED **`. Orca 에뮬레이터에서 줄 간격 · 배지 높이를 스크린샷으로 재고, 더보기 → 목록 → 상세 → 뒤로를 눌러 봤어요

10단계(Noto Sans KR 글자, `2e3b4aa` 커밋 전에 실행):

- `mise exec -- tuist generate --no-open` 종료 코드 0
- V2 상세 테스트 명령(iPhone 16 Pro · iOS 18.3) `** TEST SUCCEEDED **`, 5개 묶음 34개 통과. 첫 실행은 두 줄 제목 높이 74pt(기대 72pt)로 1개 실패했고, D-21대로 기대값을 바꾼 뒤 통과했어요
- V2 Demo 빌드 명령(iPhone 17 · iOS 27) `** BUILD SUCCEEDED **`
- `PopPangApp` 빌드 명령(`xcodebuild -scheme PopPangApp`, iPhone 17) 종료 코드 0, `** BUILD SUCCEEDED **`
- 시뮬레이터 Debug 앱 147,256KB, 그 안의 글꼴 파일 10,414,588바이트 1개(zip 최고 압축 5,337,309바이트)
- Orca 에뮬레이터(iPhone 17 · iOS 27)에서 대표 이미지부터 하단 막대까지 찍어 시안 그림과 글자 위치를 픽셀로 쟀어요(10단계 다섯째 항목)

**범위에서 뺀 것**

- 전체 화면 사진 보기(Q5)예요. develop의 기존 모듈에 #166으로 들어온 뒤 13단계에서 V2로 옮겼어요(Q8 · D-27).
- 실기기 확인(네이버지도 길찾기 · App Store 이동, 스크롤 중 지도 성능, 근처 10개, ko · en · ja 문구)이에요. 이 환경에 기기가 없어서 7단계에 남겨요.

**안과 달라진 점**

- 새 파일을 넣을 때마다 `make regen` 대신 `mise exec -- tuist generate --no-open`으로 workspace를 다시 만들었어요. 워크트리에는 `Secrets.xcconfig` 같은 비밀 설정이 없어 생성 검사가 멈춰서, 원본 체크아웃 파일을 가리키는 심볼릭 링크를 두었어요. 링크는 git이 무시해서 diff에 없어요.
- 주석 처리돼 쓰이지 않던 리뷰 미리보기 뷰(`ReviewPreviewSection` · `ReviewCell`)를 옛 하위 뷰와 함께 지웠어요. 그래서 문구 키 "리뷰 %lld개" · "신고"도 지웠어요(D-14).
- 방문 정보 아이콘은 브랜드 색이에요. 아이콘은 처음에 시스템 아이콘으로 그렸다가(D-11), 9단계에서 Figma 시안의 선 아이콘으로 바꿨어요(D-16).
- 데모 앱은 6단계에서 상세를 쌓는 스택이 없어 카드 · 더보기를 눌러도 화면이 바뀌지 않았어요. 9단계에서 데모 전용 스택(D-19)을 넣어 지금은 더보기 목록과 카드 상세가 쌓여요.
- V2 Demo의 번들 ID는 8단계에서 `com.poppang.demo.popupdetail.v2`로 만들었다가, 지도 키를 쓰려고 앱과 같은 `kr.co.poppang.PopPang`으로 바꿨어요. 같은 시뮬레이터에 본 앱이 깔려 있으면 데모가 그 앱을 덮어써요.
- 1~7단계는 기존 모듈 `PopupDetailFeature`를 고쳤고, 사용자 요청(D-15)으로 8단계에서 그 결과를 새 모듈 `PopupDetailFeatureV2`로 옮겼어요. 기존 모듈은 develop 상태로 되돌렸어요. 기존 모듈의 `Interface/` 폴더(어느 타깃에도 속하지 않음, `modules.md`)는 새 모듈에 복사하지 않았어요.
- 커밋하기 전에 브랜치를 `feat/popup-detail-v2`로 옮기면서 기준을 최신 `origin/develop`(`21ebbd9`)으로 바꿨어요. 그 사이 develop에는 기존 상세 모듈의 전체 화면 사진 보기(#166)가 들어왔고, 이 브랜치는 기존 모듈을 건드리지 않아요. 바꾼 기준에서 빌드와 테스트를 다시 돌렸어요(검증 결과의 "기준을 옮긴 뒤").

### 진행 기록

- 2026-12-08: 조사했어요. 이 저장소(gp-research-code), Android 앱(gp-research-app), 웹(gp-research-web, 네이버 지도 URL Scheme과 지도 미리보기 방식)을 나눠 봤고, Swagger · 핵심 코드는 메인이 직접 확인했어요.
- 2026-12-08: gp-plan으로 계획을 세우고 gp-review로 검토했어요. 검토: 어긋남 13건 중 13건 반영, 애매 13건 중 9건 반영(뒤로가기 질문 Q7과 R18 추가, 근처 경로 41건, 검색 스택 비교 함수, 운영 중 시작 = 종료 규칙 포함).
- 2026-12-08: 저장 경로 `spec`을 `AGENTS.md`의 `## global-planning` 절에 적었어요.
- 2026-12-08: 흐름 보드 PNG를 headless Chrome으로 찍어 확인했어요. 디자인 캔버스는 만들지 않았어요.
- 2026-12-08: HTML 전체를 headless Chrome(폭 1400)으로 찍어 봤어요. 카드 2×2, 가로 그림 세 장, 아키텍처 그림, 접힌 표를 확인했어요. 길찾기 그림의 갈래 겹침, 아키텍처 그림의 왼쪽 라벨 잘림, 더보기 그림의 라벨 겹침을 고쳤어요.
- 2026-12-08: 사용자 요청으로 저장 경로를 `Docs/specs`로 바꾸고 이 폴더를 `spec/01_popup-detail-v2-improvement`에서 옮겼어요. 사용자가 체크리스트를 승인했고, Q1~Q7은 추천을 채택했어요.
- 2026-12-08: 1~5단계를 구현하고 단계마다 완료 조건 명령을 돌렸어요(Data 135개, 상세 29개, 모두 종료 코드 0).
- 2026-12-08: 6단계에서 상세 화면을 새 섹션으로 바꾸고 탭 · 검색 스택에 더보기 목록을 연결했어요. MainTab 테스트를 먼저 더해 종료 코드 65(컴파일 실패)를 본 뒤 구현해 종료 코드 0(14개)을 확인했어요. 시뮬레이터 데모 화면은 스크래치 UI 테스트로 찍어 봤어요.
- 2026-12-08: 7단계에서 `nmap`을 앱 설정에 더하고 `testing.md` 표를 고쳤어요. 앱 빌드와 테스트 세 묶음, Demo 빌드가 모두 종료 코드 0이에요. 실기기 확인은 기기가 없어 남았어요.
- 2026-12-08: 사용자 요청으로 8단계(D-15)를 더해 새 모듈 `PopupDetailFeatureV2`로 옮겼어요. 기존 모듈은 develop 상태로 되돌리고, MainTab 의존성 · import와 문서를 고쳤어요. V2 상세(29개) · 기존 상세(8개) · MainTab(14개) 테스트, 두 Demo 빌드, 앱 빌드가 모두 종료 코드 0이에요.
- 2026-12-08: 브랜치를 `feat/popup-detail-v2`로 옮기고 기준을 `origin/develop` `21ebbd9`로 바꿨어요. 그 사이 develop에 기존 상세 모듈의 전체 화면 사진 보기(#166)가 들어와 Q8을 더했어요. 바꾼 기준에서 빌드 · 테스트가 모두 종료 코드 0이고, 구현을 `a511cd2` · `2f39606` 두 커밋으로 나눠 커밋했어요.
- 2026-12-08: 사용자가 데모에서 네이버 지도가 안 보인다고 알려 V2 Demo에 앱과 같은 지도 키 · 번들 ID를 넣었어요. 지도가 그려지자 마커가 안 보이고 가운데가 어긋나는 문제가 드러나 `PopupLocationMapView`를 고쳤어요. V2 Demo 빌드, V2 상세 테스트(29개), 앱 빌드가 모두 종료 코드 0이고, Orca 에뮬레이터(iPhone 17 · iOS 27)에서 지도와 가운데 마커를 봤어요.
- 2026-12-09: 사용자 요청으로 9단계(D-16)를 더해 Figma 시안(2432:8829)을 반영했어요. 시안 아이콘 9개를 V2 모듈 에셋으로 넣고(지구본 제외), 크기 · 배지 · 더보기 · 카드 · 하단 막대를 맞췄어요. 지도는 임시 주황 핀을 넣고 pivot으로 가운데에 맞췄어요. 데모 카드는 섹션마다 5개예요. V2 Demo 빌드, V2 상세 테스트(29개), 앱 빌드가 모두 성공했고, Orca 에뮬레이터에서 시안과 나란히 비교했어요.
- 2026-12-09: 사용자가 공유 버튼이 시안보다 밝다고 알려, DSKit에 `PPColor.brandStrong`(#E8590C)을 더하고 공유 버튼과 방문 정보 아이콘을 그 색으로 칠했어요(D-17). 빌드 · 테스트가 모두 성공했고, 스크린샷 픽셀로 색을 확인했어요.
- 2026-12-09: 사용자가 자간 · 행간이 시안과 같은지 물어 비교했어요. 앱은 자간 +2% · 행간 약 1.59배, 시안은 자간 -1% · 행간 1.38~1.45배였어요. 승인을 받아 V2 안에 글자 역할 `PopupDetailText`를 두고 시안 값으로 맞췄어요(D-18). 글꼴은 S-Core Dream 그대로예요.
- 2026-12-09: 사용자가 데모에서 더보기가 반응이 없다고 알려, 데모 전용 스택(D-19)을 넣었어요. 빌드 · 테스트(29개)가 모두 성공했고, Orca 에뮬레이터에서 더보기 → 목록 → 카드 상세 → 뒤로를 눌러 봤어요.
- 2026-12-09: 사용자가 상세 글자가 Figma와 전혀 맞지 않는다고 알려 글자마다 시안 값과 앱 값을 나열했어요. 시안은 모두 Noto Sans KR이고 크기 · 색도 여러 곳이 달랐어요. 계획을 승인받아 10단계(D-20 · D-21 · D-22)를 더했어요. DSKit에 Noto Sans KR 가변 글꼴을 넣고, V2 글자 역할 18개를 시안 값으로 맞췄어요. 테스트 34개, Demo · 앱 빌드가 모두 종료 코드 0이에요. 스크린샷으로 잰 글자 위치는 소개 제목(섹션 위 여백 차이로 3pt 위) 밖은 시안과 0.5pt 안이에요. 계획의 Q5(Figma 행간 설정 확인)는 답이 없어 기준선 비교로 대신했어요.
- 2026-12-09: 사용자 승인으로 11단계(D-23)를 더해 여백 · 모서리 · 테두리 · 띠 색을 시안 값으로 맞추고, 두 줄 이름을 UILabel로 그렸어요. 사용자 요청으로 "운영 중" 배지를 숨겼어요(D-24). 스크린샷을 재 보니 auto 행간 글자만 시안보다 크기의 약 5.6% 아래에 있어서 글꼴 지표 차이를 보정했어요(D-25). 테스트 38개, Demo · 앱 빌드가 모두 종료 코드 0이에요. Figma MCP는 호출 한도에 걸려, 10 · 11단계에서 받아 둔 시안 그림과 디자인 값으로 비교했어요.
- 2026-12-09: 사용자 요청으로 글자 위치를 옮긴 뒤 나머지 버튼 · 칩 · 배지를 시뮬레이터 스크린샷으로 다시 쟀어요. 크기는 모두 시안과 같고 글자 위치 차이는 0.7pt 이하라 코드는 바꾸지 않았어요.
- 2026-12-09: 사용자 승인으로 12단계(D-26)를 더해 상세 화면의 변수 · 함수 뷰와 버튼을 모두 구조체로 나눴어요. 테스트 38개, Demo · 앱 빌드가 모두 종료 코드 0이고, 바꾸기 전 코드로 지은 Demo와 스크린샷을 픽셀로 비교해 화면이 같은 것을 확인했어요. 같은 기준을 `AGENTS.md` · `tca-feature.md` · `swiftstyle.md`에 적었어요.
- 2026-12-09: 사용자가 Q8을 옮기기로 정해 13단계(D-27)를 더했어요. 기존 모듈의 전체 화면 사진 보기를 V2로 옮기고, 사진 보기 브랜치와 hatchetfish 워크트리 · 원격 브랜치를 지웠어요. 테스트 38개, Demo · 앱 빌드가 모두 종료 코드 0이고, 시뮬레이터에서 열기 · 넘기기 · 확대 · 닫기를 눌러 봤어요.
- 2026-12-22: 사용자가 시안(2432:8829)과 다시 비교해 고치라고 해서 14단계(D-28)를 더했어요. 섹션 순서 · 띠 · 지도 마커 · 아이콘 색 · 빈 하트 · 로딩 자리 화면을 맞췄어요. push 전 리뷰 지적으로 마커를 화면 배율에 맞춰 다시 그리게 했어요. 테스트 42개, Demo · 앱 빌드가 모두 종료 코드 0이에요. 시안과 같은 내용을 넣고 폭 390으로 그려 상자와 글자 위치를 픽셀로 비교했어요. 비교용 코드는 지웠어요.
- 2026-12-23: 사용자 요청으로 찜 버튼의 VoiceOver 라벨을 14단계에 더했어요. en · ja 번역은 검토 전(`needs_review`)이에요.

### 버전 히스토리

| 날짜 | 내용 |
| --- | --- |
| 2026-12-08 | 처음 작성 (조사 3개, 계획, 검토 반영) |
| 2026-12-08 | 승인 뒤 1~7단계 구현 반영, 구현 기록 추가, 남은 결정 정리 (커밋 전) |
| 2026-12-08 | D-15 · 8단계 추가, 새 모듈 `PopupDetailFeatureV2`로 옮긴 결과로 구현 기록 다시 만듦 (커밋 전) |
| 2026-12-08 | `feat/popup-detail-v2`로 옮기고 기준 `21ebbd9`로 갱신, Q8 추가, 커밋 `a511cd2` · `2f39606` 반영 |
| 2026-12-08 | V2 Demo 지도 키, 지도 미리보기 마커 표시 · 가운데 맞춤 반영 (커밋 전) |
| 2026-12-09 | D-16 · 9단계(Figma 시안 반영, 임시 지도 핀, 데모 카드 5개) 추가 (커밋 전) |
| 2026-12-09 | D-17 진한 주황 토큰 `brandStrong` 추가, 공유 버튼 · 방문 정보 아이콘 색 반영 (커밋 전) |
| 2026-12-09 | D-18 글자 행간 · 자간 시안 값 반영, D-19 데모 화면 스택 추가 (커밋 전) |
| 2026-12-09 | 9단계까지의 구현을 `cee458c`로 커밋, 상태 줄 갱신 |
| 2026-12-09 | D-20 · D-21 · D-22 · 10단계(Noto Sans KR 글자, 시안 전용 색 · 칩) 추가, D-18 대체, 구현을 `2e3b4aa`로 커밋 |
| 2026-12-09 | D-23 · D-24 · D-25 · 11단계(Figma 배치 통일, 운영 중 배지 숨김, auto 행간 글자 위치) 추가 |
| 2026-12-09 | D-26 · 12단계(화면 코드 구조체 분리, 뷰 작성 기준 문서화) 추가 |
| 2026-12-09 | Q8 결정, D-27 · 13단계(전체 화면 사진 보기를 V2로 옮김) 추가 |
| 2026-12-22 | D-28 · 14단계(시안 순서 · 띠 · 지도 마커 · 아이콘 맞추기) 추가 |
| 2026-12-23 | 14단계에 찜 버튼 VoiceOver 라벨 추가 |

</details>
