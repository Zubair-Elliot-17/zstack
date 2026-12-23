#!/usr/bin/env python3
"""PreToolUse backstop: ask before a merge, a push to main or a skipped commit hook. Not a security boundary."""
import json, os, re, shlex, subprocess, sys

MAIN = ("main", "master")
SEP = set(";&|()\n")


def strip_comments(cmd):
    out, quote, i = [], "", 0
    while i < len(cmd):
        c = cmd[i]
        if c == "\\" and quote != "'":
            out.append(cmd[i:i + 2]); i += 2; continue
        if quote:
            quote = "" if c == quote else quote
        elif c in "\"'":
            quote = c
        elif c == "#" and (i == 0 or cmd[i - 1] in " \t\n;&|("):
            while i < len(cmd) and cmd[i] != "\n":
                i += 1
            continue
        out.append(c); i += 1
    return "".join(out)


def segments(cmd):
    """Simple commands, as word lists, without heredoc bodies, comments or redirects."""
    cmd = cmd.replace("\\\n", " ")
    cmd = re.sub(r"<<-?[ \t]*[\"']?([A-Za-z_]\w*)[\"']?([^\n]*)\n(?:[^\n]*\n)*?[ \t]*\1(?!\w)", r"\2", cmd)
    lex = shlex.shlex(strip_comments(cmd), posix=True, punctuation_chars="();<>|&\n")
    lex.whitespace, lex.whitespace_split, lex.commenters = " \t\r", True, ""
    seg, redirect = [], False
    for tok in lex:
        if set(tok) <= SEP | set("<>") and set(tok) & set("<>"):
            redirect = True
            if seg and seg[-1].isdigit():
                seg.pop()
        elif set(tok) <= SEP:
            if seg:
                yield seg
            seg, redirect = [], False
        elif redirect:
            redirect = False
        else:
            seg.append(tok)
    if seg:
        yield seg


def current_branch(where):
    try:
        return subprocess.run(["git", "-C", where, "branch", "--show-current"],
                              capture_output=True, text=True, timeout=3).stdout.strip()
    except (OSError, subprocess.TimeoutExpired):
        return ""


def repo(where):
    """The repo root, so that "cd web" keeps the branch switched to before it."""
    try:
        return subprocess.run(["git", "-C", where, "rev-parse", "--show-toplevel"],
                              capture_output=True, text=True, timeout=3).stdout.strip() or where
    except (OSError, subprocess.TimeoutExpired):
        return where


def is_branch(where, name):
    for ref in ("refs/heads/", "refs/remotes/origin/"):
        try:
            if not subprocess.run(["git", "-C", where, "rev-parse", "--verify", "-q", ref + name],
                                  capture_output=True, timeout=3).returncode:
                return True
        except (OSError, subprocess.TimeoutExpired):
            pass
    return False


def join(base, path):
    # "$REPO" or "$(...)" can't be resolved here; stay where we are
    path = os.path.expandvars(os.path.expanduser(path))
    return base if "$" in path else os.path.join(base, path)


def risky(cmd, cwd):
    switched = {}  # repo dir -> branch this command switched to
    for words in segments(cmd):
        for w in words:  # "$(gh pr merge 4)" inside quotes
            if "$(" in w and w != cmd and risky(w[w.index("$(") + 2:].rstrip(")"), cwd):
                return True
        while words and (re.match(r"^\w+=", words[0]) or words[0] in ("if", "then", "do", "else", "while", "elif", "{", "!", "time", "env", "timeout")):
            words = words[2:] if words[0] == "timeout" else words[1:]
        if not words:
            continue
        head, args = os.path.basename(words[0]), words[1:]
        if head == "cd" and args:
            cwd = join(cwd, args[0])
        elif head in ("bash", "sh", "zsh"):
            for i, a in enumerate(args[:-1]):
                if re.match(r"^-[a-z]*c$", a) and risky(args[i + 1], cwd):
                    return True
        elif head == "gh":
            while "-R" in args or "--repo" in args:
                i = args.index("-R" if "-R" in args else "--repo")
                args = args[:i] + args[i + 2:]
            if args[:2] == ["pr", "merge"] or (args[:1] == ["api"] and any(re.search(r"/pulls/\d+/merge", a) for a in args)):
                return True
        elif head == "git":
            where, unknown = cwd, False
            while args and args[0].startswith("-"):
                if args[0] in ("-C", "-c") and len(args) > 1:
                    if args[0] == "-C":
                        where = join(where, args[1])
                        unknown = "$" in os.path.expandvars(args[1])
                    args = args[2:]
                else:
                    args = args[1:]
            if not args:
                continue
            sub, args = args[0], args[1:]
            plain = [a for a in args if not a.startswith("-")]
            if sub in ("switch", "checkout") and not unknown and "--" not in args and plain and plain[0] != ".":
                # "checkout <file>" looks like a switch; only believe it for a branch that exists or is being made
                if sub == "switch" or set(args) & {"-b", "-B"} or plain[0] in MAIN or is_branch(where, plain[0]):
                    switched[repo(where)] = plain[0]
            elif sub == "commit":
                skip = False
                for a in args:
                    if skip:
                        skip = False
                        continue
                    if a == "--":
                        break
                    if a == "--no-verify":
                        return True
                    if re.match(r"^-[a-zA-Z]", a):
                        for i, ch in enumerate(a[1:], 1):
                            if ch == "n":
                                return True
                            if ch in "mFCctuS":  # the rest of the word is this option's value
                                skip = ch in "mFCct" and i == len(a) - 1
                                break
                    elif a in ("--message", "--file"):
                        skip = True
            elif sub == "push":
                if set(args) & {"--all", "--mirror", "--no-verify"}:
                    return True
                refs = plain[1:]
                targets = [r.lstrip("+").split(":")[-1].replace("refs/heads/", "") for r in refs]
                # --tags alone pushes no branch; "$(git branch --show-current)" means the current one
                if (not refs and "--tags" not in args) or any(t == "HEAD" or "$" in t for t in targets):
                    targets.append(switched.get(repo(where)) or current_branch(where))
                if set(targets) & set(MAIN):
                    return True
    return False


def main():
    data = json.load(sys.stdin)
    cmd = data.get("tool_input", {}).get("command", "")
    try:
        hit = risky(cmd, data.get("cwd") or ".")
    except ValueError:  # unbalanced quotes: fall back to looking at the text
        hit = bool(re.search(r"\bgh\s+pr\s+merge\b|\bgit\b.*\bpush\b|--no-verify", cmd))
    if hit:
        print(json.dumps({"hookSpecificOutput": {"hookEventName": "PreToolUse", "permissionDecision": "ask",
                          "permissionDecisionReason": "zstack: merging, pushing to main and skipping hooks need your OK"}}))


if __name__ == "__main__":
    main()
