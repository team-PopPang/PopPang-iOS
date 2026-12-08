#!/usr/bin/env python3
"""Claude Code PreToolUse hook (Bash, Read, Grep).

되돌릴 수 없거나 비밀이 새는 일만 막는다. 막으면 종료 코드 2와 이유를 stderr로 돌려준다.
판단이 필요한 규칙은 AGENTS.md에 두고 여기에 넣지 않는다.
테스트: Docs/development/ai-workflow.md의 "하네스 구성"을 본다.
"""
import json
import os
import re
import shlex
import subprocess
import sys

PROTECTED_BRANCHES = {"main", "develop"}
SECRET_FILE = re.compile(
    r"(^|/)("
    r"\.env(\.(?!example$|sample$|template$)[\w.-]+)?"
    r"|GoogleService-Info\.plist|demo_user\.txt|demo_password\.txt"
    r"|[^/]*\.xcconfig|[^/]*\.p8|[^/]*\.p12"
    r")$"
)
SWAGGER_FILE = re.compile(r"(^|/)Secrets\.xcconfig$")
SWAGGER_PATTERN = re.compile(r"^\^?SWAGGER_[A-Z_]*(\([A-Z_|]+\))?$")
SWAGGER_OPTIONS = {"-E", "-h", "-s", "--no-filename"}

READERS = {
    "cat", "less", "more", "head", "tail", "bat", "nl", "od", "xxd", "hexdump", "strings", "dd",
    "grep", "egrep", "fgrep", "rg", "ag", "sed", "awk", "cut", "sort", "uniq", "tr", "tee",
    "base64", "openssl", "plutil", "defaults", "source", ".", "scp", "rsync", "open", "pbcopy",
    "python", "python3", "ruby", "perl", "node", "jq", "diff", "cmp", "cp", "mv",
}
SCRIPT_FIRST = {"grep", "egrep", "fgrep", "rg", "ag", "sed", "awk", "jq"}
VALUE_OPTIONS = {
    "-e", "--regexp", "-A", "-B", "-C", "-m", "--max-count", "-t", "--type", "-T", "--type-not",
    "-g", "--glob", "-d", "-D", "--context", "--after-context", "--before-context",
}
PATTERN_OPTIONS = {"-e", "--regexp", "--expression"}
SHELLS = {"bash", "sh", "zsh"}
GIT_VALUE_OPTIONS = {"-C", "-c", "--git-dir", "--work-tree", "--namespace", "--config-env"}
OPERATORS = {";", "|", "||", "&", "&&", "|&", ";;"}


def block(reason):
    sys.stderr.write(f"[guard] 실행을 막았습니다: {reason}\n")
    sys.exit(2)


# ---------- 명령 문자열 해석 ----------

def strip_heredocs(command):
    # heredoc 본문은 명령이 아니라 데이터라서 검사에서 뺀다.
    lines, out, end = command.split("\n"), [], None
    for line in lines:
        if end is not None:
            if line.strip() == end:
                end = None
            continue
        out.append(line)
        match = re.search(r"<<-?\s*(['\"]?)([A-Za-z_][\w-]*)\1", line)
        if match:
            end = match.group(2)
    return "\n".join(out)


def scan(command):
    """따옴표 밖 줄바꿈을 ;로 바꾸고, 작은따옴표 밖의 $(...)·`...`를 따로 꺼낸다."""
    main, subs, i, quote = [], [], 0, None
    while i < len(command):
        ch = command[i]
        if quote == "'":
            main.append(ch)
            if ch == "'":
                quote = None
        elif ch == "\\" and i + 1 < len(command):
            main.append(command[i : i + 2])
            i += 1
        elif ch == "'" and quote is None:
            quote = "'"
            main.append(ch)
        elif ch == '"':
            quote = None if quote == '"' else '"'
            main.append(ch)
        elif command.startswith("$(", i):
            depth, j = 1, i + 2
            while j < len(command) and depth:
                depth += {"(": 1, ")": -1}.get(command[j], 0)
                j += 1
            subs.append(command[i + 2 : j - 1])
            main.append("__SUBST__")
            i = j - 1
        elif ch == "`":
            j = command.find("`", i + 1)
            j = len(command) if j == -1 else j
            subs.append(command[i + 1 : j])
            main.append("__SUBST__")
            i = j
        elif ch == "\n" and quote is None:
            main.append(";")
        else:
            main.append(ch)
        i += 1
    return "".join(main), subs


def segments(command):
    lexer = shlex.shlex(command, posix=True, punctuation_chars=True)
    lexer.whitespace_split = True
    try:
        tokens = list(lexer)
    except ValueError:
        tokens = command.split()
    current = []
    for token in tokens:
        if token in OPERATORS:
            if current:
                yield current
            current = []
        else:
            current.append(token)
    if current:
        yield current


def strip_prefix(tokens):
    while tokens and (
        re.match(r"^[A-Za-z_][A-Za-z0-9_]*=", tokens[0])
        or tokens[0] in {"sudo", "env", "command", "exec", "time", "nohup", "nice", "then", "do", "else", "!", "{", "("}
    ):
        tokens = tokens[1:]
    if tokens:
        tokens = [tokens[0].rsplit("/", 1)[-1]] + tokens[1:]
    return tokens


def short_flags(args):
    return "".join(a[1:] for a in args if re.match(r"^-[A-Za-z]+$", a))


def current_branch():
    try:
        return subprocess.run(
            ["git", "branch", "--show-current"], capture_output=True, text=True, timeout=5
        ).stdout.strip()
    except Exception:
        return ""


# ---------- 규칙 ----------

def check_git(tokens):
    args = tokens[1:]
    while args and args[0].startswith("-"):
        if args[0] in GIT_VALUE_OPTIONS:
            args = args[2:]
        else:
            args = args[1:]
    if not args:
        return
    sub, rest = args[0], args[1:]
    if sub == "push":
        if "--mirror" in rest:
            block("git push --mirror는 원격의 모든 브랜치를 덮어씁니다. 필요하면 사용자가 직접 실행합니다.")
        force = (
            "f" in short_flags(rest)
            or any(a in {"--force", "--force-if-includes"} or a.startswith("--force-with-lease") for a in rest)
        )
        delete = "d" in short_flags(rest) or "--delete" in rest
        positional = [a for a in rest if not a.startswith("-")]
        refspecs = positional[1:]
        branch = current_branch()
        targets = set()
        for spec in refspecs or ["HEAD"]:
            if spec.startswith("+"):
                force, spec = True, spec[1:]
            if spec.startswith(":"):
                delete = True
            dest = spec.split(":")[-1].removeprefix("refs/heads/")
            targets.add(branch if dest in {"HEAD", ""} else dest)
        if (force or delete) and targets & PROTECTED_BRANCHES:
            block("main·develop에 force push하거나 원격 브랜치를 지우지 않습니다. 필요하면 사용자가 직접 실행합니다.")
    if sub == "add" and ("f" in short_flags(rest) or "--force" in rest):
        block("git add -f는 .gitignore로 제외한 비밀 파일·생성물을 올릴 수 있습니다. 대상 파일을 사용자에게 확인받고 사용자가 직접 실행합니다.")


def check_rm(tokens):
    # find -exec rm, xargs rm, timeout 5 rm처럼 중간에 나오는 rm도 본다.
    for index, token in enumerate(tokens):
        if token.rsplit("/", 1)[-1] != "rm":
            continue
        args = []
        for arg in tokens[index + 1 :]:
            if arg in {";", "+", "\\;"}:
                break
            args.append(arg)
        flags = short_flags(args)
        recursive = "r" in flags or "R" in flags or "--recursive" in args
        force = "f" in flags or "--force" in args
        if recursive and force:
            block("rm -rf는 되돌릴 수 없습니다. 지울 경로를 사용자에게 보여 주고 사용자가 직접 실행합니다.")


def file_args(tokens):
    args, out, skip = tokens[1:], [], False
    has_pattern_option = any(a in PATTERN_OPTIONS or re.match(r"^-[A-Za-z]*e.+", a) for a in args)
    pattern_dropped = tokens[0] not in SCRIPT_FIRST or has_pattern_option
    for arg in args:
        if skip:
            skip = False
            continue
        if arg in VALUE_OPTIONS and tokens[0] in SCRIPT_FIRST:
            skip = True
            continue
        if arg.startswith("-"):
            continue
        if not pattern_dropped:
            pattern_dropped = True
            continue
        out.append(arg.split("=", 1)[-1] if arg.startswith("if=") else arg)
    return out


def is_swagger_lookup(tokens, secret_args):
    # Secrets.xcconfig에서 SWAGGER_ 키만 읽는 정확한 형태만 허용한다.
    if tokens[0] not in {"grep", "egrep"}:
        return False
    options = [a for a in tokens[1:] if a.startswith("-")]
    positional = [a for a in tokens[1:] if not a.startswith("-")]
    if any(o not in SWAGGER_OPTIONS for o in options):
        return False
    if len(positional) < 2 or not SWAGGER_PATTERN.match(positional[0]):
        return False
    return all(SWAGGER_FILE.search(a) for a in positional[1:]) and secret_args == positional[1:]


def copy_keeps_secret(tokens, secret_args):
    # 비밀 파일을 다른 worktree의 같은 자리로 복사하는 일은 허용한다. 내용이 대화에 나오지 않는다.
    if tokens[0] not in {"cp", "ln"}:
        return False
    positional = [a for a in tokens[1:] if not a.startswith("-")]
    if len(positional) < 2:
        return False
    dest = positional[-1]
    keeps_name = SECRET_FILE.search(dest) or os.path.isdir(dest) or dest.endswith("/")
    return bool(keeps_name) and all(SECRET_FILE.search(a) for a in positional[:-1])


def check_secret_read(tokens):
    for index, token in enumerate(tokens[:-1]):
        if token in {"<", "<<<", "0<"} and SECRET_FILE.search(tokens[index + 1]):
            block(f"비밀 파일({tokens[index + 1]})을 입력으로 읽지 않습니다.")
    if tokens[0] not in READERS:
        return
    secret_args = [a for a in file_args(tokens) if SECRET_FILE.search(a)]
    if not secret_args:
        return
    if is_swagger_lookup(tokens, secret_args) or copy_keeps_secret(tokens, secret_args):
        return
    block(
        f"비밀 파일({', '.join(secret_args)})의 내용을 읽거나 옮기지 않습니다. "
        "Swagger 계정은 grep -E '^SWAGGER_' Projects/App/Secrets.xcconfig 형태로만 읽습니다."
    )


def check_command(command, depth=0):
    if depth > 3:
        return
    main, subs = scan(strip_heredocs(command))
    for sub in subs:
        check_command(sub, depth + 1)
    for raw in segments(main):
        tokens = strip_prefix(raw)
        if not tokens:
            continue
        name = tokens[0]
        if name in SHELLS and "-c" in tokens:
            index = tokens.index("-c")
            if index + 1 < len(tokens):
                check_command(tokens[index + 1], depth + 1)
            continue
        if name == "git":
            check_git(tokens)
        check_rm(tokens)
        check_secret_read(tokens)


def check_path(path):
    if path and SECRET_FILE.search(path.rstrip("/")):
        block(
            f"비밀 파일({path})은 열지 않습니다. "
            "Swagger 계정은 Bash에서 grep -E '^SWAGGER_' Projects/App/Secrets.xcconfig 형태로만 읽습니다."
        )


def main():
    try:
        payload = json.load(sys.stdin)
    except Exception:
        return
    tool = payload.get("tool_name") or "Bash"
    tool_input = payload.get("tool_input") or {}
    if tool == "Bash":
        check_command(tool_input.get("command") or "")
    elif tool == "Read":
        check_path(tool_input.get("file_path") or "")
    elif tool == "Grep":
        check_path(tool_input.get("path") or "")


if __name__ == "__main__":
    main()
