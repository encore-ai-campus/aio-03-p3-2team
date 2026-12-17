# 배포와 장애 대응 운영 가이드

## 운영 구성

서비스 주소는 [https://otaku-love.duckdns.org/](https://otaku-love.duckdns.org/)이다. EC2의 Docker Compose가 애플리케이션을 실행하며, Caddy가 HTTPS 입구를 맡는다.

```text
브라우저 ─HTTPS→ Caddy ─→ Nginx 프런트엔드 ─/api→ API 1 · API 2
                                               └────→ PostgreSQL
                           autoheal ← 컨테이너 healthcheck
```

| 구성 | 역할 | 확인 방법 |
| --- | --- | --- |
| Caddy | 도메인 HTTPS와 프런트엔드 전달 | Caddy 관리 엔드포인트 healthcheck |
| Nginx 프런트엔드 | 정적 게임 화면 제공과 API 요청 분산 | `/healthz` |
| API 1·2 | 게임 진행, 에이전트 실행, 운영 로그 | `/api/health` |
| PostgreSQL | 계정·게임 상태·복구 기록 저장 | `pg_isready` |
| autoheal | unhealthy 컨테이너 재시작 | 라벨과 Docker 소켓 기반 감시 |

실행 구성의 기준은 [compose.yaml](../compose.yaml), [compose.prod.yaml](../compose.prod.yaml), [Caddyfile](../deploy/caddy/Caddyfile), [Nginx 설정](../frontend/nginx/default.conf)이다. 컨테이너 간 통신은 Compose 서비스 이름을 사용한다. 외부에는 Caddy의 80·443 포트만 게시한다. 운영 비밀값은 GitHub Secrets에서 배포 시 EC2의 `.env`로 전달한다.

## 자동 배포 흐름

```text
main 갱신 → CI: 설치·make check·프런트엔드 빌드
          → CI 성공 시 Deploy: SSH 접속·릴리스 업로드
          → Compose 빌드/실행 → 호스트 내부 HTTPS 검사
          → 외부 HTTPS 검사 → 실패 시 SNS 알림 단계
```

[CI 워크플로](../.github/workflows/ci.yaml)는 pull request와 `main` 갱신에서 실행한다. [Deploy 워크플로](../.github/workflows/deploy.yaml)는 `main`의 CI가 성공했을 때 또는 수동 실행 시 시작한다. 배포 스크립트는 [deploy/ec2/deploy.sh](../deploy/ec2/deploy.sh)다.

**실행 상태 구분:** 워크플로가 구성되어 있다는 사실과 특정 커밋의 배포 성공은 다르다. 2026-12-17에 확인한 `8328d93` 커밋의 [CI 실행](https://github.com/encore-ai-campus/aio-03-p3-2team/actions/runs/49988656572)은 성공했고, [Deploy 실행](https://github.com/encore-ai-campus/aio-03-p3-2team/actions/runs/49988875403)은 SSH 설정 단계에서 실패하여 업로드·배포·상태 검사가 실행되지 않았다. 외부 `/api/health`는 별도로 정상 응답했다. 따라서 공개 서비스의 응답만으로 최신 커밋 배포를 증명하지 않는다. 이후 실행 상태는 GitHub Actions에서 다시 확인한다.

## 복구 범위와 재검증

| 장애 | 감지 | 자동 조치 | 확인 |
| --- | --- | --- | --- |
| 일시적 모델 호출 실패 | 시간 초과·응답 오류 | 제한된 재시도 | 제안 형식과 장면 조건 검사 |
| 생성 장면 진행 실패 | 재시도 후에도 생성 불가 | 설정된 대체 진행 또는 사람 이관 | 화면 진행과 복구 기록 확인 |
| 컨테이너 비정상 종료 | 프로세스 종료 | `restart: unless-stopped` | healthcheck |
| 실행 중 컨테이너 unhealthy | healthcheck 실패 | autoheal이 대상 컨테이너 재시작 | 다시 healthy인지 확인 |
| 새 릴리스 시작 실패 | Compose 실행 또는 호스트 내부 검사 실패 | 이전 릴리스의 애플리케이션 재실행 시도 | 호스트 내부 HTTPS 검사 |
| 외부 확인 실패 | Deploy 마지막 외부 HTTPS 검사 실패 | 워크플로 실패·알림 | 원인 확인 후 운영 조치 |

배포 스크립트의 자동 롤백은 **새 릴리스의 Compose 실행 또는 호스트 내부 검사 실패**에 적용된다. 마지막 외부 검사만 실패하면 현재 워크플로는 이전 릴리스로 되돌리지 않는다. DB 마이그레이션의 역방향 복원도 자동화하지 않는다. 따라서 릴리스 전 스키마 호환성을 확인하고, 장애 시 애플리케이션과 DB 상태를 함께 검토한다.

## 운영 확인

1. [서비스](https://otaku-love.duckdns.org/)에서 게임 시작과 진행을 확인한다.
2. [API 상태](https://otaku-love.duckdns.org/api/health)의 응답을 확인한다.
3. 시작 화면의 **운영 로그**에서 에이전트 호출, 복구, 가드레일 기록을 확인한다.
4. [GitHub Actions](https://github.com/encore-ai-campus/aio-03-p3-2team/actions)에서 같은 커밋의 CI·Deploy 결과와 실패 단계를 확인한다.

시험 사례와 정량 결과는 [배포 및 장애 복구 보고서](../docx/DEPLOYMENT_RECOVERY_REPORT.docx), 파이프라인 상세는 [파이프라인 구현 결과 보고서](../docx/PIPELINE_IMPLEMENTATION_REPORT.docx)에 기록한다.
