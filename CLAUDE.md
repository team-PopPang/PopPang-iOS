# PopPang Claude Code 작업 안내

@AGENTS.md

> Claude Code는 위 줄로 `AGENTS.md`를 프로젝트 공통 규칙으로 불러온다. 공통 규칙은 이 파일에 반복해서 적지 않는다.

## Claude Code에만 해당하는 내용

- 서버 API 명세(Swagger)는 항상 https://api.poppang.co.kr/team-docs/swagger-ui/index.html 를 참고한다. 로그인 아이디와 비밀번호는 로컬 `Projects/App/Secrets.xcconfig`의 `SWAGGER_ID`, `SWAGGER_PASSWORD`에 있고 `grep -E '^SWAGGER_' Projects/App/Secrets.xcconfig`로 읽는다. git worktree에는 이 파일이 없으므로 `git worktree list` 첫 줄(원본 체크아웃)의 같은 경로에서 읽는다.
- `!`로 실행하는 셸에는 `mise activate`가 적용되지 않을 수 있다. Tuist 명령은 `mise exec -- tuist <명령>`으로 실행한다.
- 출시 준비 스킬 `poppang-app-store-release`는 Claude Code 전용이다. `/poppang-app-store-release`나 "출시 준비해줘"로 실행한다.
- 서브에이전트는 `.claude/agents/`의 `poppang-researcher`(넓은 조사), `poppang-reviewer`(새 시야 검토)를 쓴다.
- `.claude/settings.json`의 권한·hook·attribution 설정이 비밀 파일 열람, Edit·Write 도구로 생성물·보관본 수정, `main`·`develop` force push, `git add -f`, `rm -rf`, 커밋·PR의 AI 표기를 막는다. 막히면 우회하지 말고 사용자에게 알린다. 막는 범위와 한계는 [AI 작업 흐름](Docs/development/ai-workflow.md#하네스-구성)에 있다.

## 이 파일을 고치는 기준

- 프로젝트 공통 규칙은 `AGENTS.md`나 `Docs/` 문서를 고친다. Claude Code에만 필요한 지침만 이 파일에 둔다.
- 나만 쓰는 지침은 `CLAUDE.local.md`, 나만 쓰는 설정은 `.claude/settings.local.json`에 둔다.
