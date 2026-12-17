# 개발 가이드

## 빠른 실행

Node.js 24, Python 3.12 이상, uv, Docker Compose를 사용한다. 저장소 루트의 `.env.example`을 `.env`로 복사하고 32바이트 이상의 `JWT_SECRET_KEY`를 설정한다. 생성 장면까지 실행하려면 `OPENAI_API_KEY`와 모델 설정을 추가한다.

| 작업 | 명령 | 결과 |
| --- | --- | --- |
| 전체 개발 스택 | `make dev-up` | DB 마이그레이션, API, 웹, Storybook 시작 |
| 서비스 상태 | `make dev-ps` | 컨테이너 상태 확인 |
| 로그 확인 | `make dev-logs` | 실행 로그 추적 |
| 종료 | `make dev-down` | 개발 스택 종료 |
| 통합 검사 | `make check` | 린트·포맷·타입·테스트 |
| 프런트엔드 빌드 | `npm run build --prefix frontend` | 배포용 정적 파일 생성 |

개발 웹은 [localhost:5173](http://127.0.0.1:5173), API 문서는 [localhost:8000/docs](http://127.0.0.1:8000/docs), Storybook은 [localhost:6006](http://127.0.0.1:6006)에서 확인한다. `make dev-up`은 API 포트도 로컬에 연결한다. 단독 `docker compose up`과 접속 포트가 다를 수 있으므로 [Makefile](../Makefile)을 기준으로 실행한다.

## 구성과 코드 위치

| 영역 | 구현 기술 | 대표 위치 |
| --- | --- | --- |
| 웹 화면 | React 19, TypeScript, Vite, Tailwind CSS, Lucide | [frontend/src/App.tsx](../frontend/src/App.tsx), `frontend/src/features/` |
| API·인증 | FastAPI, Pydantic, JWT, Argon2id | [backend/app/main.py](../backend/app/main.py), `backend/app/api/` |
| 시나리오와 에이전트 | LangGraph, 구조화된 모델 응답, 서버 검증 | `backend/app/scenarios.py`, `backend/app/agents/` |
| 상태 저장 | PostgreSQL, SQLAlchemy, Alembic; 단독 개발 시 SQLite | `backend/app/sessions.py`, `backend/migrations/` |
| 복구와 가드레일 | 재시도·복구 기록, 입력·출력 검사 | `backend/app/recovery.py`, `backend/app/guard.py` |
| 운영 화면 | 호출·복구·가드레일·호감도 조회 | `frontend/src/features/ops/`, `backend/app/api/ops.py` |
| 배포 | Docker Compose, Caddy, Nginx, GitHub Actions | `compose.prod.yaml`, `deploy/ec2/`, `.github/workflows/` |

## 게임 API

브라우저는 게임용 계정을 자동 생성·인증한다. API를 직접 호출할 때는 가입 또는 로그인으로 받은 `Authorization: Bearer <token>`을 사용한다.

| 경로 | 용도 |
| --- | --- |
| `GET /api/health` | API 상태 확인 |
| `POST /api/auth/register`, `POST /api/auth/login` | 계정 생성과 로그인 |
| `POST /api/game/sessions` | 새 세션 생성 |
| `GET /api/game/sessions/latest` | 최근 세션 이어하기 |
| `GET /api/game/sessions/{session_id}` | 현재 장면·선택 대기 상태 조회 |
| `POST /api/game/sessions/{session_id}/advance` | 다음 대사로 진행 |
| `POST /api/game/sessions/{session_id}/choices` | 선택 확정 |
| `POST /api/game/sessions/{session_id}/chat` | 허용된 자유 입력 전달 |
| `PUT /api/game/sessions/{session_id}/player-name` | 플레이어 표시 이름 저장 |
| `POST /api/game/sessions/{session_id}/snapshots` | 현재 진행 수동 저장 |
| `GET /api/game/snapshots` | 저장 목록 조회 |
| `POST /api/game/snapshots/{snapshot_id}/restore` | 저장 상태를 새 세션으로 복원 |
| `DELETE /api/game/snapshots/{snapshot_id}` | 저장 기록 삭제 |
| `GET /api/ops/summary` | 운영 로그 집계 |

진행·선택·저장은 현재 `revision`을 사용한다. 오래된 리비전의 요청이 거부되면 세션을 다시 조회한다. 세션 생성과 복원 재시도에는 같은 `client_request_id`를 사용해 중복 적용을 피한다. 정확한 요청·응답 형식은 실행 중인 Swagger UI와 [API 코드](../backend/app/main.py)를 기준으로 확인한다.

## 시나리오와 생성 장면

게시된 시나리오 버전은 세션 시작 때 고정된다. 새 버전은 참조·분기 검증을 거쳐 게시하고 기존 버전은 그대로 보존한다. 현재 시나리오 정의는 [scenarios.py](../backend/app/scenarios.py)에 있다.

생성 장면에서는 감독의 장면 계획, 대본, 캐릭터 발화, 선택 결과 분석을 이어 실행한다. 서버는 형식·참여자·선택 가능 여부·장면 제약을 검사한 뒤 결과를 확정한다. 입력 가드레일은 자유 입력을 검사하고 출력 가드레일은 생성 발화를 검사한다. 일시적 모델 오류는 정해진 한도에서 재시도하며 결과를 [운영 화면](../frontend/src/features/ops/OpsScreen.tsx)과 복구 기록에서 확인할 수 있다.

## 검증과 배포

`make check`는 프런트엔드·백엔드 린트, 포맷, TypeScript 검사, Vitest, pytest를 실행한다. CI는 같은 검사와 프런트엔드 빌드를 수행한다. 검사 범위는 [CI 워크플로](../.github/workflows/ci.yaml)를 기준으로 하고, 배포 절차와 최신 실행 상태는 [배포 운영 가이드](deploy.md)를 참고한다.

화면 구현 기준은 [디자인 시스템](DESIGN_SYSTEM.md), 게임 규칙은 [게임 시스템](game_system.md), 데이터 흐름은 [아키텍처](ARCHITECTURE.md)에 정리했다.
