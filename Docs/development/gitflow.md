# PopPang Git 작업 흐름

PopPang은 Git Flow로 개발과 배포 이력을 나눠 관리해요. 일반 작업은 `develop`에 모으고, 배포할 버전은 `release/*`를 거쳐 `main`으로 합쳐요. 릴리스나 긴급 수정을 마치면 `main`을 `develop`에 다시 반영해요.

브랜치 모델과 안내 구성은 [mapbox-extension의 Git Flow 문서](https://github.com/indextrown/mapbox-extension/blob/develop/docs/gitflow.md)를 참고했어요. PopPang의 이슈 번호 브랜치, 커밋·PR 형식과 CI는 유지해요. Git Flow는 브랜치 운영 규칙이며, 별도 `git-flow` 도구 설치 없이 아래 Git·GitHub CLI 명령으로 진행해요.

에이전트는 커밋·PR 요청에 해당하는 `.agents/skills/auto-commit-push`, `.agents/skills/auto-pr` 스킬과 이 문서를 함께 따라요.

## 저장소 기본값

| 항목 | 값 | 근거 |
| --- | --- | --- |
| 기본 브랜치 | `develop` | GitHub 저장소 설정 (`gh repo view --json defaultBranchRef`) |
| 배포 기준 브랜치 | `main` | 릴리스·긴급 수정 PR의 병합 대상 |
| 원격 | `origin` (GitHub) | `git remote -v` |
| 이슈 템플릿 | `.github/ISSUE_TEMPLATE/issue.md` | |
| PR 템플릿 | `.github/PULL_REQUEST_TEMPLATE.md` | |
| 이슈 브랜치 자동 생성 | `.github/issue-branch.yml`, `.github/workflows/4. issue-auto-branch.yml` | |
| 라벨 | `.github/labels.json` | |
| 병합 방식 | 일반 작업 → `develop`: squash. 릴리스·긴급 수정 → `main`, `main` → `develop`: merge commit | 아래 Git Flow 정책 |

## 전체 흐름

```text
이슈 생성(라벨 지정) → 이슈 assign → 이슈 브랜치 자동 생성 → fetch·checkout
→ 작업·검증 → 커밋(type: 한글 설명) → push → PR(develop) → 리뷰 → squash merge
develop → release/<버전> → 검증 → PR(main, merge commit) → 태그·배포
main → PR(develop, merge commit) → 동기화
```

## 브랜치 역할과 병합 방향

| 브랜치 | 분기 기준 | PR 대상 | 역할 |
| --- | --- | --- | --- |
| `main` | — | `develop` (배포 변경 동기화) | 배포 기준 이력. 버전 태그는 검증한 main 커밋에 붙여요. |
| `develop` | 최초 `main` | — | 다음 버전에 들어갈 작업을 모으는 기본 브랜치예요. |
| `feature/*`, `fix/*`, `chore/*`, `refactor/*`, `test/*`, `docs/*` | `develop` | `develop` | 기능·일반 수정·문서 등 한 가지 작업을 담아요. |
| `release/<버전>` | `develop` | `main` | 배포 범위를 고정하고 버전·최종 검증을 준비해요. |
| `hotfix/*` | `main` | `main` | 이미 배포한 코드의 긴급 문제를 고쳐요. |

일반 수정은 `fix/*`, 배포된 버전의 긴급 수정은 `hotfix/*`를 써요. `main`과 `develop`에는 직접 커밋하지 않아요. 릴리스·긴급 수정·동기화 PR은 merge commit으로 합쳐 공통 조상과 병합 이력을 유지해요. 일반 작업 PR은 squash로 합쳐요.

## 1. 이슈

- 제목은 `[type] 한글 설명`으로 쓰고 `-다`로 끝내요. 예: `[feat] 네이버 지도 연구용 MapFeatureDemo를 구성한다`, `[fix] 프로필 닉네임 변경 후 홈 헤더가 갱신되지 않는 문제를 해결한다`
- 본문은 템플릿의 `💡 Issue`, `📁 작업할 파일`, `🔥 Tasks`, `🎨 스크린샷(선택)`을 채워요.
- 라벨은 아래 중 하나를 붙여요. 라벨이 브랜치 접두사를 정해요.
- 에이전트는 사용자가 요청할 때만 이슈를 만들어요.

## 2. 브랜치

이슈 브랜치는 `.github/workflows/4. issue-auto-branch.yml`이 `.github/issue-branch.yml` 규칙으로 만들어요. 기존처럼 라벨을 지정하고 이슈를 assign하면 브랜치가 생겨요. 이슈 생성만으로 바로 만드는 방식은 아니며, 이슈 댓글 명령도 지원해요. 브랜치 이름은 `<접두사>/#<이슈번호>`예요.

일반 작업의 분기 기준은 `develop`이에요. `🔥 hotfix` 라벨은 `main`에서 분기하고 `main`으로 PR을 보내요. 여러 라벨이 있으면 설정에서 먼저 일치한 항목을 쓰므로 hotfix를 맨 앞에 둬요. 작업 종류 라벨은 하나만 지정해요.

| 이슈 라벨 | 브랜치 접두사 | 예 |
| --- | --- | --- |
| `✨ feature` | `feature/` | `feature/#93` |
| `🔧 fix` | `fix/` | `fix/#91` |
| `🔥 hotfix` | `hotfix/` | `hotfix/#<이슈번호>` |
| `⚙️ chore` | `chore/` | `chore/#<이슈번호>` |
| `🔨 refactor` | `refactor/` | `refactor/#65` |
| `✅ test` | `test/` | `test/#89` |
| `📃 docs` | `docs/` | `docs/#81` |

자동 생성된 브랜치를 받아서 작업해요.

```bash
git fetch origin
git switch feature/#93
```

이슈 없이 작업을 시작해야 하면 최신 `origin/develop`에서 `<접두사>/<짧은-설명>`으로 만들어요. 이슈가 생기면 PR 전에 브랜치 이름을 맞춰요. 한 브랜치에는 한 가지 목적만 담아요.

```bash
git fetch origin
git switch -c docs/git-flow origin/develop
```

작업 중 최신 변경이 필요하면 `git fetch origin` 후 작업 브랜치에서 `git merge origin/develop`으로 받아요. 이미 push한 커밋을 rebase해서 이력을 바꾸는 작업은 사용자 확인을 먼저 받아요. `main`과 `develop`에는 force push하지 않아요.

## 3. 커밋

일반 작업 커밋 메시지는 소문자 타입의 `type: 한글 설명` 형식이에요. 타입은 아래 6개만 써요. `Refactor:`, `[refactor]`, 오타인 `fefactor:`를 일반 작업 커밋에 쓰지 않아요. 소문자 규칙은 타입에만 적용하고, 설명 속 `SwiftUI`, `TCA`, `Modular Architecture` 같은 이름의 표기는 유지해요.

| type | 사용 시점 | 예 |
| --- | --- | --- |
| `feat` | 새 기능, 새 화면, 사용자에게 보이는 기능 | `feat: 지도 데모 내 위치 이동 추가` |
| `fix` | 버그 수정, 깨진 동작 복구 | `fix: 지도 이동 시 가까운순 목록 갱신` |
| `refactor` | 동작을 유지한 구조 개선 | `refactor: 데모 이미지 프리패칭을 URLSession으로 전환한다` |
| `docs` | 문서, `AGENTS.md`, README만 바뀐 경우 | `docs: 지도 데모 카메라 흐름 문서화` |
| `chore` | 설정, 정리, 버전 변경 같은 운영 작업 | `chore: 1.1.4 -> 1.1.5 버전 변경` |
| `ci` | 배포·자동화·파이프라인 변경이 핵심인 경우 | `ci: makefile 수정` |

- 한 커밋에는 하나의 논리적 변경만 담아요. 서로 관계없는 변경이 섞였으면 나눠요.
- 커밋할 파일만 경로를 지정해 stage해요. `git add .`과 `git commit -a`를 쓰지 않아요.
- stage한 내용을 `git diff --cached --stat`과 `git diff --cached`로 확인한 뒤 커밋해요.
- AI 공동 작성자 트레일러와 생성 문구를 넣지 않아요. ([AI 작성 표기 규칙](ai-attribution.md))
- 커밋은 사용자가 요청할 때만 해요.

### squash 커밋 제목

squash merge로 생기는 커밋은 확정한 PR 제목을 그대로 써요. PR 제목의 대문자·소문자와 대괄호 접두사를 보존하고 끝에 `(#PR번호)`를 붙여요. 일반 작업 커밋의 소문자 `type:` 규칙으로 다시 쓰지 않아요.

| 대상 | 예 |
| --- | --- |
| 일반 작업 커밋 | `refactor: 모듈 구조를 정리한다` |
| 확정한 PR 제목 | `[REFACTOR] Modular Architecture로 재구성한다` |
| squash 커밋 | `[REFACTOR] Modular Architecture로 재구성한다 (#123)` |

표의 PR 제목은 대소문자 보존을 설명하는 예예요. PR 제목을 모두 대문자나 소문자로 바꾸라는 뜻은 아니에요. 연결된 이슈나 사용자가 확정한 제목을 그대로 유지해요.

GitHub의 `squash_merge_commit_title`은 `PR_TITLE`로 설정해요. PR에 커밋이 하나만 있어도 PR 제목을 기본값으로 쓰기 위해서예요. CLI로 squash merge할 때도 `--subject "<확정한 PR 제목> (#PR번호)"`로 제목을 명시하고, 병합 후 커밋 제목이 일치하는지 확인해요. 기존 커밋 이력은 다시 쓰지 않아요.

## 4. push

- 사용자가 push를 명시적으로 요청할 때만 해요. 단, PR 생성 요청에는 현재 브랜치 push가 포함돼요.
- push 전에 `git branch --show-current`로 브랜치를 확인해요.
- 원격 브랜치가 없으면 `git push -u origin <branch>`를 써요.
- `main`, `develop`이나 공유 브랜치에 `--force` 또는 `--force-with-lease` push를 하지 않아요.

### push 전 Claude 코드 리뷰 hook

브랜치를 push하기 직전에 Claude Code의 `code-review` 스킬로 변경을 리뷰하는 `pre-push` hook을 쓸 수 있어요. 개인 설정이라 `.githooks/`는 `.gitignore`에 들어 있고 커밋하지 않아요.

설정 방법:

```bash
npx --yes --package=github:indextrown/codex-skillbook -- project-docs hooks ios-uikit
```

이 명령은 설정할지 물은 뒤 `.githooks/pre-push`를 만들고 `git config core.hooksPath .githooks`를 설정해요. 확인 질문 없이 바로 적용하려면 `--apply`를 붙이고(에이전트가 실행할 때), 바뀔 내용만 보려면 `--dry-run`을 붙여요. 설정 여부는 아래로 확인해요.

```bash
git config core.hooksPath    # .githooks 이면 설정됨
```

| 항목 | 동작 |
| --- | --- |
| 리뷰 범위 | 이 작업 환경에서 확인한 hook은 첫 push와 강제 push에 `origin/HEAD`의 기본 브랜치를 기준으로 전체 변경을 리뷰하고, 이후 push에는 새 커밋만 리뷰해요. 현재 기준은 develop이에요. 다른 환경도 `.githooks/pre-push`에서 확인해요. hotfix/release의 PR base와 리뷰 기준이 다를 수 있어요. |
| 판정 | 정확성 버그·크래시·데이터 손실·보안 문제가 있으면 `FAIL`이고 push를 막아요. 정리·스타일 제안은 막지 않아요. |
| 건너뛰는 경우 | 브랜치 삭제, 태그 push, 기본 브랜치(develop) 직접 push, 변경이 없는 push |
| 설정값 | `CLAUDE_REVIEW_LEVEL`(기본 `medium`), `CLAUDE_REVIEW_TIMEOUT`(기본 900초) |
| 필요한 도구 | 로그인한 `claude` CLI, `jq`, `perl`. 없으면 리뷰가 필요한 push를 막아요. |
| 결과 원본 | 리뷰 `.git/claude-review-last.json`, 판정 `.git/claude-review-verdict.json` |
| 우회 | `git push --no-verify`. 사용자가 요청할 때만 써요. |

- push 한 번에 수십 초에서 몇 분이 걸리고 API 비용이 들어요.
- `core.hooksPath`를 바꾸면 `.git/hooks`의 hook은 더 이상 실행되지 않아요. 다른 hook(Git LFS 등)을 쓰고 있다면 설정하지 않아요.
- 설정을 원하지 않으면 `git config project-docs.gitHooks declined`로 기록해요.
- `FAIL`이 나면 지적된 문제를 고치고 다시 push해요.

## 5. PR

- 본문은 `.github/PULL_REQUEST_TEMPLATE.md`의 섹션 순서를 유지해요: `💡 PR 유형`, `✏️ 변경 사항`, `🚨 관련 이슈`(`- close #이슈번호`), `🎨 스크린샷`, `✅ 체크리스트`, `🔥 추가 설명`.
- 본문은 해요체로 쓰고, 변경 사항은 `- ...했어요.` 형식의 bullet로 써요. 문체와 예시는 [한국어 윤문 원칙](korean-editing.md)과 `.agents/skills/auto-pr/references/pr-writing-style.md`를 따라요.
- 체크리스트는 실제로 확인한 항목만 체크해요. 검증하지 못했으면 추가 설명에 이유를 적어요.
- 게시는 `gh pr create --base <base> --head <branch> --title "<제목>" --body-file <파일> --assignee @me --label "<라벨>"`로 해요.
- 같은 브랜치의 열린 PR이 있으면 새로 만들지 않아요.

`<base>`는 일반 작업이면 `develop`, `release/*`·`hotfix/*`면 `main`이에요. 배포 변경을 되돌려 받는 PR은 `--base develop --head main`으로 만들어요. 기본 브랜치에 의존하지 않고 명령에 대상을 명시해요.

### PR 제목

PR 제목은 연결된 이슈 제목과 똑같이 써요. 형식은 `[type] 한글 설명`이고 `-다`로 끝내요.

| 이슈 제목 | PR 제목 |
| --- | --- |
| `[feat] 네이버 지도 연구용 MapFeatureDemo를 구성한다` | `[feat] 네이버 지도 연구용 MapFeatureDemo를 구성한다` |
| `[fix] 프로필 닉네임 변경 후 홈 헤더가 갱신되지 않는 문제를 해결한다` | `[fix] 프로필 닉네임 변경 후 홈 헤더가 갱신되지 않는 문제를 해결한다` |

- 이슈 제목을 요약하거나 문체를 바꾸지 않아요.
- `[#이슈번호] 설명` 형식(예: `[#93] ...`)은 쓰지 않아요. 이슈 번호는 본문의 `- close #93`과 브랜치 이름으로 연결해요.
- 사용자가 제목을 지정하면 그 제목을 써요. 연결할 이슈가 없다고 사용자가 말한 경우에는 변경 내용으로 `[type] 한글 설명`을 직접 써요.
- 일반 작업을 squash merge하면 확정한 PR 제목의 대소문자를 유지하고 `develop` 커밋 제목 끝에 `(#PR번호)`가 붙어요. 일반 작업 커밋의 `type:` 형식으로 바꾸지 않아요.
- 릴리스·동기화 PR에 연결된 이슈가 없으면 버전과 목적을 제목에 써요. 여러 작업 중 하나의 이슈 제목을 임의로 고르지 않아요.
- PR 제목을 자동으로 바꾸는 workflow는 없어요. `auto-pr` 스킬이 이슈 제목을 그대로 가져와 제목을 만들어요.

### PR 댓글 명령

PR에 아래 댓글을 달면 `6. pr-command.yml`이 해당 workflow를 실행해요.

| 댓글 | 실행하는 workflow |
| --- | --- |
| `/팝팡 빌드` | `1. poppang-build.yml` |
| `/팝팡 테스트` | `2. poppang-test.yml` |
| `/팝팡 빌드하고테스트` | `3. poppang-build-and-test.yml` |
| `/팝팡 버전점검`, `/팝팡 의존성점검` | `0. poppang-dependency-canary.yml` |

### 병합 후

- 같은 저장소의 일반 작업 브랜치가 `develop`으로 병합되면 workflow가 head 브랜치를 지워요. 대상 접두사는 `feature/`, `feat/`, `fix/`, `chore/`, `refactor/`, `test/`, `docs/`예요.
- `main`, `develop`, `release/*`, `hotfix/*`는 자동 삭제하지 않아요. GitHub의 일괄 head 브랜치 자동 삭제 설정도 끈 상태로 유지해요.
- `develop`이 기본 브랜치이므로 일반 PR의 `close #번호`로 이슈를 닫아요. `autoCloseIssue: true`는 유지하지만 `hotfix/#번호` 같은 이름을 action이 인식해 닫는지는 확인이 필요해요. `main` 대상 hotfix PR을 병합한 뒤에는 이슈 상태도 확인해요.
- 로컬에서는 `git switch develop` 후 `git pull --ff-only origin develop`으로 최신화해요. `git fetch --prune origin`으로 원격 추적 정보를 정리해요.
- squash merge한 로컬 작업 브랜치는 `git branch -d`가 거부할 수 있어요. PR의 merged 상태와 남은 변경을 확인한 뒤에만 해당 브랜치를 삭제해요.

## 6. 릴리스와 긴급 수정

### 릴리스 준비

작업 트리가 깨끗한 상태에서 최신 개발 이력으로 배포 준비 브랜치를 만들어요. `<버전>`에는 `v`를 빼고 앱 버전을 넣어요.

```bash
git fetch origin
git switch -c release/<버전> origin/develop
```

버전, 빌드, 테스트와 출시 문구를 점검해요. 새 기능은 다음 버전의 `develop`에서 계속하고, 배포 점검 중 발견한 수정은 release에 넣어요. [테스트](testing.md)와 [앱스토어 출시](app-store-release.md)의 절차를 따라요. Git 태그나 GitHub Release만 생성해도 앱이 TestFlight·App Store에 배포되는 것은 아니에요.

검증한 release를 push하고 `release/<버전> → main` PR을 만들어요. 리뷰와 CI 확인 후 **Create a merge commit**으로 병합해요. GitHub CLI에서는 `gh pr merge <PR번호> --merge`를 써요. `--delete-branch`는 붙이지 않아요.

배포 태그는 검증한 main 병합 커밋에 `v<버전>`으로 붙여요. `.github/workflows/5. release.yml`을 사용할 때도 `target_branch`가 `main`인지 확인해요. 태그 생성·배포는 각각 사용자가 요청한 범위에서 진행해요.

### main을 develop에 반영

릴리스나 hotfix를 main에 합친 뒤에는 다음 동기화 PR을 만들어요.

```bash
gh pr create --base develop --head main --title "[chore] 배포 변경을 develop에 반영한다" --body-file <본문파일>
gh pr merge <PR번호> --merge
```

동기화 PR은 squash하지 않고 `main`을 삭제하지 않아요. 충돌이 나면 `develop`에서 별도 해결 브랜치를 만들고 `main`을 merge해 해결한 뒤, 그 브랜치를 `develop`에 merge commit으로 병합해요. 마지막으로 `git fetch origin`과 `git merge-base --is-ancestor origin/main origin/develop`으로 main 이력이 포함됐는지 확인해요. 종료 코드 0이면 포함된 상태예요. release/hotfix 브랜치는 동기화와 배포 확인을 마친 뒤 명시적으로 삭제해요.

### 릴리스 준비 중 수정이 다음 기능에도 필요할 때

`release/* → develop` PR을 merge commit으로 먼저 합칠 수 있어요. 이때 release 브랜치는 유지하고 배포 준비를 계속해요. 기능 브랜치는 develop에서 그 수정을 받아요. release를 기능 브랜치에 바로 합치지 않아요. 최종 배포 후에는 여전히 `main → develop` 동기화를 확인해요.

### 긴급 수정

`🔥 hotfix` 이슈를 assign해 `main`에서 `hotfix/#번호`를 만들어요. 이슈 없이 시작한다면 `git fetch origin` 후 `git switch -c hotfix/<짧은-설명> origin/main`을 써요. 수정·검증 후 `main` 대상 PR을 merge commit으로 병합하고, 태그·배포와 `main → develop` 동기화를 진행해요. 진행 중인 release가 있으면 검증한 hotfix를 해당 release에도 merge commit PR로 반영해요. 다음 배포에서 긴급 수정이 빠지지 않는지 확인해요.

## CI와 전환 확인

- `3. poppang-build-and-test.yml`은 `develop`과 `main` 대상 PR을 검사해요. 기존처럼 PR 생성·커밋 갱신·재오픈·리뷰 준비 완료 때 실행해요. 매일 실행하는 CI는 GitHub 기본 브랜치인 develop을 검사해요.
- 후속 작업: `Docs/development/testing.md`의 CI 표도 develop 대상 PR을 포함하도록 갱신이 필요해요. 현재 CI 대상은 이 절과 workflow 설정을 기준으로 확인해요.
- 기존 검증 범위는 유지해요: PopPangApp·DSKit 빌드와 Core·Data·SheetKit 테스트. feature 테스트는 [테스트](testing.md)에 따라 로컬에서 따로 실행해요.
- 기존 열린 PR의 base는 자동 전환을 가정하지 말고 확인해요. 일반 작업은 develop, release/hotfix는 main인지 확인해요. base만 바꿨다면 `/팝팡 빌드하고테스트` 명령으로 CI를 다시 실행해 결과를 확인해요.
- 전환 설정 파일은 develop에 병합돼야 이슈 이벤트와 기본 브랜치 workflow에 적용돼요. 첫 릴리스 PR에는 새 브랜치 삭제 보호 설정도 포함하고, main에 병합한 뒤 해당 설정이 반영됐는지 확인해요. main과 develop에 남아 있는 이전 workflow는 PR head를 무조건 삭제하므로 전환 설정이 병합되기 전에는 main/develop을 head로 하는 PR을 병합하지 않아요.
- GitHub 기본 브랜치 변경과 별개로 각 개발 환경에서 `git fetch origin` 후 `git remote set-head origin -a`로 원격 HEAD를 갱신해요.
- GitHub ruleset은 전환 시점에 확인한 두 항목 모두 비활성 상태예요. 이번 변경으로 보호 정책은 바꾸지 않아요. 별도 branch protection과 필수 CI 체크는 GitHub Settings에서 확인이 필요해요. 기본 브랜치 변경만으로 기존 main 보호 규칙이 develop으로 복제되지는 않아요.

## 커밋·PR 전 체크리스트

- [ ] 현재 브랜치가 작업 이슈와 맞고 PR base가 Git Flow 방향과 일치해요. `main`·`develop`에서 직접 작업하지 않아요.
- [ ] stage한 파일이 모두 이번 작업과 관련 있어요.
- [ ] `.env`, `*.xcconfig`, `GoogleService-Info.plist`, `.codex/logs/*.jsonl`, Tuist·Xcode 생성물, 빌드 산출물이 없어요.
- [ ] 커밋 메시지와 PR 제목이 위 형식을 따라요.
- [ ] AI 공동 작성자 트레일러, 생성 문구, 세션 링크가 없어요.
- [ ] 빌드·테스트를 실행했거나 실행하지 못한 이유를 남겼어요.

## 안전 규칙

- `git reset --hard`, `git checkout -- <파일>`, `git restore <파일>`은 커밋하지 않은 변경을 지울 수 있어요. 대상을 확인하지 않고 실행하지 않아요.
- 이미 push한 커밋의 이력을 다시 쓰지 않아요. 필요하면 사용자에게 먼저 확인해요.
- 비밀키, 토큰, 개인 `xcconfig`를 커밋하지 않아요.

## 관련 문서

- [AI 작성 표기 규칙](ai-attribution.md)
- [AI 작업 흐름](ai-workflow.md)
- [테스트](testing.md)
