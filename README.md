# 간호 암기 (Nursing Recall) — 프로젝트 폴더 이름은 BoneChain

SwiftUI app for iPhone and iPad. iOS 17+, Xcode 16 or later, no dependencies.

## First run

1. Open `BoneChain.xcodeproj`.
2. Target **BoneChain** → Signing & Capabilities: pick your team and change the bundle identifier (`com.leeo.BoneChain`).
3. Run on an iPhone or iPad simulator.

## Layout

- `BoneChain/Model` — content types, review schedule (`Store`), session flow (`StudySession`)
- `BoneChain/Views` — one home screen (`HomeView`: skeleton map, chains of the selected region, card decks, today's review), search (`LibraryView`), the session, the chain editor
- `BoneChain/Resources/content.json` — 33 chains and 44 cards. `titleEn` and `slotsEn` hold the original (English) medical terms, shown first unless the learner puts Korean first (`TermOrder`). A `titleEn` must not give the answer away. Edit this file to change the content.
- `BoneChain/Resources/roots.json` — word roots and named signs. Each is matched to items by the `match` fragments found in their English terms, and shown as "어원으로 묶어 외우기" with the other items that share it.
- `BoneChain/Localizable.xcstrings` — interface text, Korean (source) and English
- `BoneChain/Assets.xcassets` — one template image per body region, app icon, accent color

With a hardware keyboard in a session: space uncovers the next slot, 1 and 2 grade it, return moves on.

Each started item has an estimated retention that follows the forgetting curve: retention = 0.8 ^ (days since the last review / the item's review interval), so an item is due when it reaches about 80% (`Store.recalls`).

Progress and the learner's own chains are saved to `Application Support/progress.json` on the device, and pictures attached to items to `Application Support/pictures/`.

The medical content, including the English terms, is an unreviewed draft. Have it checked against a textbook before giving it to students.

## 화면 구성 (스크롤 없음)

- 스크롤 뷰를 쓰지 않는다. 긴 목록은 `PagedRows` · `PageBar` 로 쪽을 넘기고, 사슬은 `ChainRows` 가 한 칸만 펼친다.
- 홈은 `몸으로 외우기`(뼈대 → 부위 확대 → 사슬을 고르면 그 뼈에 핀과 이름) 와 `과목으로 외우기`(과목 12칸) 둘이다. 의학용어 칸은 해부학 · 생리학 · 병리학 · 어근·약어 네 묶음이다.
- `공부할 과목`(`SubjectPicker`)에서 끈 묶음은 목록 · 관계 · 찾아보기 · 복습에서 빠지고 기록은 남는다. 사슬은 질환이라 병리학을 따르고, 몸 지도는 해부학이나 병리학이 켜져 있으면 보인다(`Store.activeItems`, `showsBody`).
- 핀 위치는 `content.json` 의 `pin`(뼈대 그림 좌표)이고, 그리는 것은 `SkeletonView` 하나다.

## 내장 그림

- `Resources/pic_<항목 id>.jpg` 와 `Resources/pictures.json`(출처 한 줄). 사용자가 붙인 그림이 있으면 그것이 먼저다.
- 퍼블릭 도메인 · CC0 · CC BY 만 쓴다(CC BY-SA 는 넣지 않았다). 전체 출처는 `docs/PICTURE_CREDITS.md`.

## 외우는 순서

새 항목은 상황 → 뜻 → 그림 → 관계 → 퀴즈 순서로 나온다(`StudyStage`). 퀴즈는 다른 항목을 두 개까지 본 뒤에 묻는다.
복습은 퀴즈부터 하고, 틀린 것만 뜻·그림·관계를 다시 본 뒤 한 번 더 묻는다.

관계 지도의 원본은 `Resources/relations.json` 이다. 묶음마다 공통 이유(`why`)와 항목별 차이(`note`)를 적고, 항목은 2~4개로 한다.

## 크게 보기의 세 층

카드의 `places`(지도의 장소 id)가 그 카드를 장소에 잇는다. 카드가 이어진 장소는 크게 보기에 해부학 · 생리학 · 병리학 탭이 나온다(`Store.layers(of:)`).
병리학에는 그 장소의 사슬이 먼저, 카드가 다음에 나온다. 지금은 흉부만 이어 두었다. 다른 부위는 카드를 쓰고 `places` 만 적으면 된다.
