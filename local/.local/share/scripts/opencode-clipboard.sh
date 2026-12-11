#!/bin/bash
# Clipboard -> OpenCode. Invisible mode: no window, no notification, no focus.
# Shortcut: SUPER+O (Hyprland). The answer goes to the clipboard and to ~/Documents/<slug>.txt
# Debug: OPENCODE_CLIPBOARD_DEBUG=1 -> log at /tmp/opencode-clipboard.log

set -u

export PATH="/usr/local/bin:/usr/bin:/bin:$HOME/.local/bin"

LOCK="/tmp/opencode-clipboard.lock"
LOG="/tmp/opencode-clipboard.log"
export TIMEOUT=600 # max seconds per run

# Model: empty = OpenCode default. E.g.: "opencode/mimo-v2.6-flash-free"
MODEL=""

# Output directory (pt_BR vs en_US)
if [ -d "$HOME/Documentos" ]; then
    OUT_DIR="$HOME/Documentos"
elif [ -d "$HOME/Documents" ]; then
    OUT_DIR="$HOME/Documents"
else
    OUT_DIR="$HOME/Documentos"
    mkdir -p "$OUT_DIR" 2>/dev/null || OUT_DIR="$HOME"
fi

log() {
    [ "${OPENCODE_CLIPBOARD_DEBUG:-0}" = "1" ] &&
        printf '%s %s\n' "$(date '+%H:%M:%S')" "$*" >>"$LOG"
}

# --- read the clipboard synchronously (before someone copies something else) ---
CONTENT="$(wl-paste --type text --no-newline 2>/dev/null)" || true
# empty or whitespace only -> exit silently
[ -z "${CONTENT//[[:space:]]/}" ] && exit 0

# --- file slug: first line, ascii, lowercase, hyphens ---
slug="$(printf '%s' "$CONTENT" | head -n1 | head -c 80 |
    iconv -f utf-8 -t ascii//TRANSLIT 2>/dev/null |
    tr '[:upper:]' '[:lower:]' |
    sed -E 's/[^a-z0-9]+/-/g; s/^-+//; s/-+$//; s/-{2,}/-/g' |
    cut -c1-50)"
[ -z "$slug" ] && slug="questao-$(date +%s)"

# --- offload the heavy work to the background and exit right away ---
nohup bash -s -- "$CONTENT" "$slug" "$OUT_DIR" "$MODEL" "$LOCK" "$LOG" >/dev/null 2>&1 <<'WORKER' &
content="$1"
slug="$2"
out_dir="$3"
model="$4"
lock="$5"
logf="$6"

wlog() { [ "${OPENCODE_CLIPBOARD_DEBUG:-0}" = "1" ] && printf '%s %s\n' "$(date '+%H:%M:%S')" "$*" >>"$logf"; }

wlog "worker started (pid $$)"

# serialize: pressing twice quickly does not scramble
exec 9>"$lock" || exit 1
flock 9 || exit 1

tmp="$(mktemp -d /tmp/opencode-clipboard.XXXXXX)" || exit 1
trap 'rm -rf "$tmp"' EXIT

printf '%s' "$content" >"$tmp/input.txt"

read -r -d '' prompt <<'PROMPT' || true
You are an automatic assistant triggered by a keyboard shortcut. Read the attached file and answer its content directly.

The answer will be saved to a text file and copied to the clipboard. Return only the final answer.

Rules:
- Use the `caveman` skill if it is available, to keep the answer short and free of filler.
- The input can be anything: a question, a programming problem, code, a text, or another kind of request. Handle it in the most direct and useful way.
- Do not include greetings, preamble, restating the input, explanations about what you are doing, or closing remarks.
- Do not use tools other than the `caveman` skill. Do not read or write files and do not execute commands. Respond with text only.
- Use Markdown. Match the language of the input unless the input asks for another language.
- For programming problems, provide the solution and only the explanation that is needed. Prefer simple, readable, and idiomatic code.
PROMPT

args=(run --auto --title "clipboard: $slug" --file "$tmp/input.txt")
[ -n "$model" ] && args+=(-m "$model")
args+=("$prompt")

timeout "$TIMEOUT" opencode "${args[@]}" >"$tmp/out.md" 2>"$tmp/err.log" </dev/null
status=$?

if [ "$status" -ne 0 ] || [ ! -s "$tmp/out.md" ]; then
    wlog "opencode failed (status $status): $(tail -c 300 "$tmp/err.log" 2>/dev/null)"
    exit 1
fi

# unique name: slug.txt, slug-2.txt, ...
file="$out_dir/$slug.txt"
n=2
while [ -e "$file" ]; do
    file="$out_dir/$slug-$n.txt"
    n=$((n + 1))
done

cat "$tmp/out.md" >"$file" || exit 1

wl-copy --type text/plain <"$tmp/out.md"
wlog "ok: $file ($(wc -c <"$tmp/out.md") bytes)"
exit 0
WORKER
disown 2>/dev/null

exit 0
