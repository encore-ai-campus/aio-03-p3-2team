#!/usr/bin/env bash
set -euo pipefail

cd "$(dirname "$0")"

if [[ -x backend/.venv/bin/python ]]; then
  runner=(backend/.venv/bin/python -m pytest)
elif command -v uv >/dev/null 2>&1; then
  runner=(uv run --project backend pytest)
else
  printf 'Python 가상환경이 없습니다. uv sync --project backend 실행 후 다시 시도하세요.\n' >&2
  exit 1
fi

"${runner[@]}" \
  backend/tests/test_agent_model.py \
  backend/tests/test_generated_game_api.py \
  -k 'test_a_timed_out_call_heals_by_a_retry or test_a_line_the_ai_cannot_write_turns_into_the_urgent_call_interlude or test_a_scene_that_fails_again_after_the_interlude_asks_for_a_person' \
  -v -s --log-cli-level=WARNING
