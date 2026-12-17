# 에셋 관리 가이드

## 현재 등록 현황

게임 에셋은 [catalog.json](../frontend/public/assets/catalog.json)에 등록한다. 브라우저가 읽는 파일은 `frontend/public/assets/`에, 시작 화면에서 번들로 불러오는 배경·로고는 `frontend/src/assets/`에 둔다.

| 카탈로그 항목 | 등록 수 | 용도 |
| --- | ---: | --- |
| `background` | 28 | 장소·시간·날씨에 맞는 장면 배경 |
| `character` | 5 | 인물별 의상과 표정 이미지 묶음 |
| `event_cg` | 3 | 운동 장면의 한 장짜리 이벤트 CG |
| `music` | 0 | 카탈로그 구조만 마련됨 |

위 수치는 현재 카탈로그 항목 수다. 캐릭터 이미지 개별 파일 수와는 다르다. 등록되지 않은 음악 재생을 현재 기능으로 설명하지 않는다.

## 경로와 식별자

| 종류 | 카탈로그 정보 | 예시 경로 |
| --- | --- | --- |
| 배경 | `background_id`, 장소, 시간, 날씨, 설명, 파일 경로 | `backgrounds/cafe/evening/snow/cafe_023.webp` |
| 인물 | `character_id`, 의상별 `expression`과 파일 경로 | `characters/heroine_a/default/neutral.png` |
| 이벤트 CG | `cg_id`, 인물·의상, 파일 경로 | `cg/gym_training/bench_press.png` |
| 음악 | `bgm_id`, 곡 정보와 파일 경로 | 현재 등록 없음 |

카탈로그의 `path`는 `frontend/public/assets/`를 기준으로 한 상대 경로다. 브라우저 요청에는 앞에 `/assets/`를 붙인다. 시나리오는 카탈로그 ID를 참조하고, 게시 전에 참조가 유효한지 검사한다. 기존 ID를 다른 이미지로 바꾸면 이미 게시된 장면의 재현성에 영향을 줄 수 있으므로 새 에셋은 새 ID로 등록한다.

## 추가 절차

1. 파일을 종류별 폴더에 넣고 브라우저에서 사용할 크기와 투명도를 확인한다.
2. `catalog.json`의 해당 배열에 고유 ID와 실제 상대 경로를 등록한다.
3. 이미지 경로가 열리는지, 캐릭터의 의상·표정 대체가 자연스러운지 게임 화면에서 확인한다.
4. 출처와 이용 조건을 [에셋 라이선스](ASSET_LICENSES.md)에 기록한다.
5. 시나리오에서 새 에셋을 참조하면 게시 검증과 해당 장면을 함께 확인한다.

시각 규칙은 [화면 디자인](../DESIGN.md), 장면 사용 흐름은 [게임 시스템](game_system.md)을 따른다.
