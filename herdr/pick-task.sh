#!/usr/bin/env bash
# herdr: fuzzy-pick recipes/tasks/targets from justfile, Taskfile or Makefile in
# $PWD (first found wins, in that order). Tab selects several. The first runs in
# the pane the popup was opened from, the rest in new splits that alternate
# right/down so four picks make a 2x2 grid.
# Bound to prefix+j.
export PATH="$HOME/.cargo/bin:$PATH"
fz() { fzf -m -1 --bind=j:down,k:up,q:abort,one:accept; }

if   [[ -f justfile || -f Justfile || -f .justfile ]]; then
  tool=just;  picks=$(just --summary | tr ' ' '\n' | fz)
elif [[ -f Taskfile.yml || -f Taskfile.yaml || -f taskfile.yml || -f taskfile.yaml ]]; then
  tool=task;  picks=$(task --list-all --json | jq -r '.tasks[].name' | fz)
elif [[ -f Makefile || -f makefile || -f GNUmakefile ]]; then
  # ponytail: greps literal targets only, skips dot-targets and pattern rules
  tool=make;  picks=$(make -pRrq : 2>/dev/null | awk -F: '/^[a-zA-Z0-9][^$#\/\t=%]*:([^=]|$)/{print $1}' | grep -vxE '[Mm]akefile|GNUmakefile' | sort -u | fz)
else
  echo "no justfile/Taskfile/Makefile in $PWD"; read -rp 'press enter to close' _; exit 1
fi

mapfile -t picks < <(grep . <<<"$picks")
panes=("$HERDR_ACTIVE_PANE_ID")
for ((k = 1; k < ${#picks[@]}; k++)); do
  lvl=0; while (( (2 << lvl) <= k )); do ((lvl++)); done
  (( lvl % 2 )) && dir=down || dir=right
  panes+=("$(herdr pane split "${panes[k - (1 << lvl)]}" --direction "$dir" --cwd "$PWD" --no-focus | jq -r .result.pane.pane_id)")
done
for k in "${!picks[@]}"; do
  herdr pane run "${panes[k]}" "$tool $(printf %q "${picks[k]}")"
done
