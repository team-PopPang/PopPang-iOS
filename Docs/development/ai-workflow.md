# PopPang AI 작업 흐름

이 문서는 Codex, Claude Code 같은 AI 에이전트가 PopPang에서 일하는 절차와 그 배경을 설명한다. 반드시 지킬 규칙은 루트 [`AGENTS.md`](../../AGENTS.md)에 있고, 여기에는 규칙을 다시 적지 않는다.

## 목차

- [지침과 하네스의 역할](#지침과-하네스의-역할)
- [요청과 계획](#요청과-계획)
- [Role Prompt Workflow](#role-prompt-workflow)
- [서브에이전트](#서브에이전트)
- [하네스 구성](#하네스-구성)
- [프로젝트 스킬](#프로젝트-스킬)
- [컨텍스트와 토큰](#컨텍스트와-토큰)
- [지침 관리](#지침-관리)
- [에이전트별 차이](#에이전트별-차이)
- [AI 작업 로그](#ai-작업-로그)
- [공식 문서](#공식-문서)

## 지침과 하네스의 역할

에이전트는 같은 요청에도 매번 조금씩 다르게 움직인다. 그래서 규칙을 두 층으로 나눈다.

| 층 | 위치 | 성격 | 담는 것 |
| --- | --- | --- | --- |
| 지침 | `AGENTS.md`, `CLAUDE.md`, `Docs/` | 모델이 읽고 판단한다. 지키지 않을 수 있다. | 판단이 필요한 규칙: 계획·승인 절차, 아키텍처 규칙, 문서 동기화 |
| 하네스 | `.claude/settings.json`, `.claude/hooks/`, `.githooks/` | 모델 밖에서 강제한다. | 되돌릴 수 없거나 비밀이 새는 일: 금지 파일 열람, force push, `rm -rf`, AI 표기 |

새 규칙을 넣을 때 기준:

- 어기면 되돌릴 수 없거나 비밀이 새는 일이면 하네스로 막는다.
- 상황에 따라 판단이 필요한 일이면 지침에 한 줄로 적는다.
- 어겨도 문제가 생기지 않는 문장, 누가 봐도 당연한 문장, 예시 코드는 지침에 넣지 않는다.

## 요청과 계획

### 요청을 쓰는 법

요청이 넓으면 에이전트가 범위를 스스로 정한다. 범위를 좁히고 싶으면 아래 네 항목을 채워 요청한다.

```text
대상: 어느 파일이나 화면을 건드리는지
내용: 무엇을 하는지
하지 않을 것: 건드리면 안 되는 부분
애매한 경우: 판단이 안 서면 진행할지, 먼저 물을지
```

한 번에 여러 일을 시키면 실패했을 때 어디서 틀렸는지 찾기 어렵다. 큰 작업은 단위로 나눠 하나씩 승인하고, 남은 일은 체크리스트로 관리한다. 기능 단위 체크리스트는 `Docs/specs/<번호>-<이름>/tasks.md`에 둔다.

### 계획과 승인

계획서 형식과 승인 규칙은 [`AGENTS.md` 1장](../../AGENTS.md#1-계획-먼저-승인-뒤-수정)에 있다. 계획을 한 번에 너무 많이 담으면 승인한 뒤에 무엇이 들어 있었는지 기억하기 어렵다. 변경 예정 파일이 많으면 계획을 나눠 승인받는다.

Claude Code에서 plan mode를 쓰면 계획 단계에서 파일 수정 도구가 잠긴다. plan mode를 쓰지 않아도 `AGENTS.md`의 승인 규칙은 그대로 적용한다.

## Role Prompt Workflow

기능·구현·리팩터링·버그 수정의 방향을 묻는 요청에는 구현하지 않고 세 관점으로 검토한다. `planning-pipeline` 스킬이 이 순서를 실행한다.

| 순서 | 프롬프트 | 역할 | Claude Code에서 맡길 곳 |
| --- | --- | --- | --- |
| 1 | `.codex/prompts/researcher.md` | 기존 구조, 관련 파일, 제약을 조사한다. 계획을 확정하지 않는다. | 조사 범위가 넓으면 `poppang-researcher` |
| 2 | `.codex/prompts/planner.md` | 접근 방법을 비교하고 추천 방향, 변경 범위, 테스트 계획을 세운다. | 메인 세션 (대화 맥락이 필요하다) |
| 3 | `.codex/prompts/reviewer.md` | 리스크, 테스트 누락, 하지 말아야 할 변경을 검토한다. | `poppang-reviewer` |

세 프롬프트는 [아키텍처](../architecture/architecture.md)를 기준 맥락으로 읽는다. 프롬프트를 고쳐도 이미 실행 중인 세션에는 반영되지 않을 수 있으므로 새 세션에서 확인한다.

## 서브에이전트

### 왜 쓰는가

모델은 자기가 만든 결과를 더 좋게 평가하는 경향이 있다. 계획이나 코드를 만든 세션이 같은 컨텍스트에서 검토하면 문제를 놓치기 쉽다. 서브에이전트는 자기 컨텍스트에서 일하고 결과만 돌려주므로, 만든 과정을 모르는 시야로 검토할 수 있다. 큰 조사의 세부 내용이 메인 세션에 쌓이지 않는 효과도 있다.

### 언제 쓰는가

서브에이전트를 부르면 할 일을 설명하고, 서브에이전트가 지침과 프로젝트를 다시 읽고, 결과를 요약해 돌려받는 비용이 든다. 아래 순서로 판단한다.

| 질문 | 예 | 판단 |
| --- | --- | --- |
| 한두 줄로 답이 나오는가 | 파일 위치, 함수 하나의 동작 | 직접 한다. |
| 지금 대화 맥락이 있어야 판단할 수 있는가 | 방금 정한 설계의 일부 수정 | 직접 한다. 맥락을 설명하는 비용이 더 크다. |
| 크고 독립적인가 | 여러 모듈에 걸친 원인 조사, 구현을 마친 뒤 검토 | 서브에이전트에 맡긴다. |

여러 서브에이전트를 동시에 띄우는 것은 일이 실제로 갈라지고, 각자 보는 관점이 다르고, 결과를 쉽게 합칠 수 있을 때만 한다. 같은 일을 여럿에게 시키면 비용만 늘어난다. 처음에는 적게 쓰고, 부족한 역할만 더한다.

중요한 판단을 검증할 때는 관점을 나눈 reviewer를 2~3개 띄우고, 둘 이상이 같은 문제를 지적한 항목을 먼저 본다. 한 곳에서만 나온 지적은 근거를 다시 확인한다.

### 정의

Claude Code 서브에이전트는 `.claude/agents/`에 있다. 본문은 `.codex/prompts/`의 프롬프트를 참조해 원본을 하나로 유지한다.

| 이름 | 역할 | 도구 | 모델 |
| --- | --- | --- | --- |
| `poppang-researcher` | 넓은 코드·문서 조사, 원인·영향 범위 찾기 | `Read`, `Grep`, `Glob`, `Bash`(읽기 전용) | `sonnet` |
| `poppang-reviewer` | 만든 과정과 분리된 시야로 diff·계획 검토 | `Read`, `Grep`, `Glob`, `Bash`(읽기 전용) | `opus` |

조사는 양이 많고 판단이 가벼워 중간 등급 모델을, 검토는 놓치면 비용이 큰 판단이라 가장 무거운 모델을 쓴다. 구현은 대화 맥락이 필요하므로 메인 세션이 한다.

## 하네스 구성

`.claude/settings.json`은 커밋되는 팀 공통 설정이다. 바꾸면 이 저장소에서 Claude Code를 쓰는 모든 사람에게 적용된다. 설정을 바꾼 뒤에는 새 세션에서 `/permissions`, `/hooks`로 확인한다.

| 항목 | 설정 | 막는 것 |
| --- | --- | --- |
| `permissions.deny` (Read) | `.env`, `GoogleService-Info.plist`, `demo_user.txt`, `demo_password.txt`, `*.p8`, `*.p12` | Read 도구와, 이 파일을 인자로 받는 Bash 명령 |
| `permissions.deny` (Edit) | `Legacy/`, `Docs/etc/`, `*.xcodeproj/`, `*.xcworkspace/`, `Derived/` | Edit·Write 도구로 보관본과 Tuist 생성물 수정 |
| `permissions.ask` | `git reset --hard`, `git clean`, `git checkout -- <파일>`, `git restore <파일>` | 커밋하지 않은 변경을 지우기 전에 사람 확인을 요청한다. `bypassPermissions` 모드에서도 확인 창이 뜨는지는 확인 필요 |
| `hooks.PreToolUse` (Bash, Read, Grep) | `.claude/hooks/guard.py` | 아래 표 |
| `attribution` | `commit: ""`, `pr: ""`, `sessionUrl: false` | 커밋·PR의 자동 AI 표기 |

`*.xcconfig`는 permission deny에 넣지 않는다. Read deny는 Bash 명령의 파일 인자에도 적용되어 Swagger 계정 조회까지 막기 때문이다. 대신 hook이 xcconfig를 포함한 비밀 파일을 경로와 상관없이 막고, Swagger 조회 한 가지만 통과시킨다. permission 경로 규칙(`**/`)은 현재 디렉터리 기준이라 원본 체크아웃 같은 저장소 밖 경로에는 닿지 않는데, hook은 이 경로도 검사한다.

`guard.py`가 막는 것:

| 대상 | 막는 경우 | 통과하는 경우 |
| --- | --- | --- |
| force push·원격 브랜치 삭제 | `main`·`develop`을 향한 `--force`, `-f`(`-uf` 포함), `--force-with-lease`, `+branch`, `--delete`, `:branch`, 그리고 `--mirror` | 작업 브랜치의 force push와 삭제 |
| `git add -f` | `-f`, `--force`, `-Af` | 일반 `git add` |
| `rm -rf` | `-r`과 `-f`를 함께 쓴 `rm`. `find -exec`, `xargs`, `timeout`, `bash -c` 안의 `rm`도 본다 | `-r`과 `-f`를 함께 쓰지 않은 `rm` |
| 비밀 파일 읽기 | Read·Grep 도구로 여는 것. Bash에서 `cat`, `grep`, `python3 <`, `dd if=`, `$(...)` 같은 명령으로 읽거나 다른 이름으로 복사하는 것 | `grep -E '^SWAGGER_' Projects/App/Secrets.xcconfig`, 비밀 파일을 같은 이름으로 다른 worktree에 복사하는 `cp` |

비밀 파일은 `.env`(`.env.example`, `.env.sample`, `.env.template` 제외), `*.xcconfig`, `GoogleService-Info.plist`, `demo_user.txt`, `demo_password.txt`, `*.p8`, `*.p12`이다. 작은따옴표 안의 글자와 heredoc 본문은 데이터로 보고 검사하지 않으므로, 커밋 메시지나 PR 본문에 위 명령을 적어도 막히지 않는다.

막히면 hook이 이유를 에이전트에게 돌려준다. 에이전트는 우회하지 않고 사용자에게 알린다. 꼭 필요한 명령이면 사용자가 터미널에서 직접 실행한다.

알려진 한계:

- 변수나 스크립트 파일 안에 숨긴 명령은 잡지 못한다.
- `grep -r`처럼 디렉터리를 통째로 검색하면 그 안의 비밀 파일도 읽힌다. 디렉터리 검색은 `.gitignore`에 든 파일을 건너뛰는 `rg`를 쓴다.
- Bash로 `Legacy/`·`Docs/etc/`·생성물을 고치는 것(`sed -i` 등)은 막지 않는다. 이 부분은 `AGENTS.md` 규칙에 맡긴다.
- `guard.py`를 옮기거나 지우면 python이 종료 코드 2로 끝나 모든 Bash 명령이 막힌다. 파일 이름을 바꾸면 `.claude/settings.json`도 같이 고친다.
- permission과 hook은 Claude Code에만 적용된다. Codex는 `AGENTS.md` 규칙과 Codex 자체 sandbox·approval 설정을 따른다.
- 나만 쓰는 설정은 `.claude/settings.local.json`, 나만 쓰는 지침은 `CLAUDE.local.md`에 둔다. 두 파일은 저장소 `.gitignore`에 없으므로, 만들기 전에 `git check-ignore -v <파일>`로 개인 제외 목록에 들어 있는지 확인한다.

hook을 고치면 막아야 할 입력과 통과해야 할 입력을 JSON으로 넣어 종료 코드를 확인한다. macOS 기본 `/usr/bin/python3`(3.9)에서도 돌아야 한다.

```bash
echo '{"tool_name":"Bash","tool_input":{"command":"git push --force origin develop"}}' | /usr/bin/python3 .claude/hooks/guard.py; echo $?   # 2
echo '{"tool_name":"Bash","tool_input":{"command":"git push -u origin HEAD"}}' | /usr/bin/python3 .claude/hooks/guard.py; echo $?          # 0
echo '{"tool_name":"Read","tool_input":{"file_path":"/x/Projects/App/Secrets.xcconfig"}}' | /usr/bin/python3 .claude/hooks/guard.py; echo $?  # 2
```

## 프로젝트 스킬

스킬 원본은 `.agents/skills/<name>/SKILL.md`에 있다. Codex는 이 경로를 자동으로 읽고, Claude Code는 `.claude/skills/<name>` 심볼릭 링크로 같은 파일을 읽는다. 스킬을 고칠 때는 원본만 고친다.

| 스킬 | 사용하는 요청 | 핵심 규칙 |
| --- | --- | --- |
| `planning-pipeline` | "계획세워줘", "방향성 잡아줘", "구현 전에 검토해줘" | Role Prompt Workflow를 순서대로 적용하고 파일을 고치지 않는다. |
| `auto-commit-push` | "커밋해", "커밋하고 푸시해", "push까지 해줘" | `type: 한글 설명` 형식으로 커밋한다. push는 명시적으로 요청할 때만 한다. |
| `auto-pr` | "PR 올려줘", "pr 생성해", "풀리퀘 만들어줘" | `.github/PULL_REQUEST_TEMPLATE.md`와 git log·diff로 본문을 쓰고 `gh pr create`로 게시한다. PR 생성 요청에는 현재 브랜치 push가 포함된다. |
| `tca-refactor` | 기존 feature를 TCA로 옮기는 작업 | [TCA Navigation](../architecture/tca-navigation.md) 기준을 따른다. |
| `global-planning2` | "테크 스펙 써줘", "이 스펙대로 개발해", "최신화해", `/global-planning2` | 조사(`gp-research-*`)·계획(`gp-plan`)·검토(`gp-review`) 서브에이전트로 `tech-spec.md`·`tech-spec.html`을 만들고, 승인된 단계를 구현하며 최신화한다. 역할 파일은 스킬의 `subagents/`에 있다. 스크립트는 `node`로 실행한다. 원본은 `indextrown/agent-skillbook`의 `skills/global-planning2`(`dc2cb09`)이고, 갱신할 때는 폴더째 바꾼다. |

Claude Code 전용 스킬은 `.claude/skills/<name>/`에 실제 폴더로 둔다.

| 스킬 | 사용하는 요청 | 핵심 규칙 |
| --- | --- | --- |
| `poppang-app-store-release` | "출시 준비해줘", "TestFlight 올려줘", "릴리즈 노트 써줘" | 버전 확인부터 출시 문구·심사 노트 작성, 스토어 문구 반영, `fastlane beta` 업로드까지 한다. 버전 번호, 출시 범위, 최종 문구는 사용자 확인을 받는다. 심사 제출은 하지 않는다. [앱스토어 출시](app-store-release.md)를 따른다. |

스킬과 지침은 역할이 다르다. 매번 지켜야 하는 규칙은 지침에, 특정 요청에서만 쓰는 절차는 스킬에 둔다. 스킬에는 지침에 이미 있는 규칙을 다시 적지 않고 문서 링크로 참조한다.

커밋·PR 세부 규칙은 [Git 작업 흐름](gitflow.md)을 따른다.

## 컨텍스트와 토큰

요청마다 시스템 프롬프트, 도구 정의, `CLAUDE.md`·`AGENTS.md`, 지금까지의 대화가 함께 실린다. 대화가 길어질수록 매 요청이 무거워진다.

| 상황 | 할 일 |
| --- | --- |
| 큰 작업을 시키기 전 | `/usage`로 남은 한도를, `/context`로 무엇이 얼마나 실렸는지 확인한다. |
| 같은 작업을 이어 가는데 대화가 길어졌다 | `/compact`로 이력을 요약한다. |
| 전혀 다른 작업으로 넘어간다 | `/clear`로 새로 시작한다. |
| 큰 파일을 확인한다 | 필요한 부분만 읽게 요청하고, 결과는 원문 대신 요약으로 받는다. |
| 넓은 조사가 필요하다 | `poppang-researcher`에 맡겨 세부 내용이 메인 세션에 쌓이지 않게 한다. |

`@` 불러오기는 지침을 정리하기 쉽게 할 뿐 실리는 양을 줄이지 않는다. 세부 기준은 `Docs/`에 두고 필요할 때만 읽게 한다.

## 지침 관리

| 지침 | 위치 | 공유 |
| --- | --- | --- |
| 이 컴퓨터의 모든 프로젝트에 적용할 개인 취향 | `~/.claude/CLAUDE.md` | 나만 |
| 이 저장소의 공통 규칙 | `AGENTS.md` (Claude Code는 `CLAUDE.md`가 불러온다) | 팀 |
| 이 저장소에서 Claude Code에만 필요한 규칙 | `CLAUDE.md` | 팀 |
| 이 저장소에서 나만 쓰는 규칙 | `CLAUDE.local.md` | 나만 |

헷갈리면 프로젝트 지침에 둔다. "기억해 둬"로 쌓이는 메모리는 사실을 기억하는 곳이고, 규칙을 두는 곳이 아니다.

지침은 요청마다 실리므로 길어질수록 비용이 들고 잘 지켜지지 않는다. 규칙끼리 부딪힐 가능성도 커진다. 이렇게 관리한다.

- 지침을 열었을 때 왜 넣었는지 바로 떠오르지 않는 줄은 지운다.
- 같은 내용을 `AGENTS.md`와 `Docs/`에 두 번 적지 않는다. 지침에는 규칙과 링크만 두고, 설명은 `Docs/`에 둔다.
- 지침은 작업 중에 한 줄씩 자주 고치지 말고 모아서 고친다. 앞부분이 바뀌면 프롬프트 캐시가 깨진다.
- 바꾼 뒤에는 새 세션의 `/memory`에서 지침이 읽히는지, `/context`에서 크기가 얼마인지 확인한다.

## 에이전트별 차이

| 항목 | Codex | Claude Code |
| --- | --- | --- |
| 작업 지침 | 루트 `AGENTS.md`를 자동으로 읽는다. | 루트 `CLAUDE.md`가 `@AGENTS.md`로 같은 지침을 불러온다. |
| 프로젝트 스킬 | `.agents/skills/`를 자동으로 감지한다. | `.claude/skills/`의 링크와 전용 스킬을 자동으로 불러온다. |
| 서브에이전트 | 이 저장소에는 정의가 없다. Role Prompt를 한 세션에서 순서대로 적용한다. | `.claude/agents/` |
| 권한·hook | `.codex/config.toml`, 실행 옵션의 sandbox·approval | `.claude/settings.json` |
| 작업 로그 hook | `.codex/hooks.json` | 없음 |

Codex를 쓸 때:

- 저장소 루트에서 시작해야 `AGENTS.md`와 `.codex/` 설정을 읽는다. 프로젝트가 trusted 상태여야 `.codex/hooks.json`이 로드된다.
- 시작한 뒤 `/hooks`에서 hook이 로드됐는지 확인하고 trust한다. hook을 고치면 새 세션을 연다.
- 계획·분석 단계는 `--sandbox read-only`, 승인 후 구현은 `--sandbox workspace-write`로 시작한다. 두 경우 모두 `--ask-for-approval on-request`를 쓴다.

## AI 작업 로그

Codex 작업은 재현과 오류 추적을 위해 hook으로 최소 로그를 남긴다.

| 파일 | 이벤트 | 기록 대상 |
| --- | --- | --- |
| `.codex/hooks/log_user_prompt.py` | `UserPromptSubmit` | 사용자 프롬프트 → `.codex/logs/prompts.jsonl` |
| `.codex/hooks/log_pre_tool_use.py` | `PreToolUse` | 실행하려는 도구 이름과 명령 메타데이터 → `.codex/logs/tools.jsonl` |
| `.codex/hooks/log_post_tool_use.py` | `PostToolUse` | 도구 실행 결과 메타데이터 → `.codex/logs/tools.jsonl` |
| `.codex/hooks/log_stop.py` | `Stop` | 턴 종료 메타데이터 → `.codex/logs/turns.jsonl` |

운영 규칙:

- `.codex/logs/`는 `.gitignore`에 들어 있고 커밋하지 않는다.
- hook은 기록만 하고 작업을 막지 않는다. 도구 출력 전체는 저장하지 않는다.
- 로그에는 비밀키, 토큰, 개인정보가 들어갈 수 있으므로 공유하기 전에 확인한다. PR 본문에 로그 원문을 붙이지 않는다.

## 공식 문서

- [OpenAI Codex AGENTS.md](https://developers.openai.com/codex/guides/agents-md)
- [OpenAI Codex approvals & security](https://developers.openai.com/codex/agent-approvals-security)
- [OpenAI Codex hooks](https://developers.openai.com/codex/hooks)
- [OpenAI Codex config reference](https://developers.openai.com/codex/config-reference#configtoml)
- [Claude Code memory (CLAUDE.md)](https://code.claude.com/docs/en/memory)
- [Claude Code settings](https://code.claude.com/docs/en/settings)
- [Claude Code permissions](https://code.claude.com/docs/en/permissions)
- [Claude Code hooks](https://code.claude.com/docs/en/hooks)
- [Claude Code subagents](https://code.claude.com/docs/en/sub-agents)
- [Claude Code skills](https://code.claude.com/docs/en/skills)
