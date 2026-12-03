#!/bin/bash
# Feeds PreToolUse JSON to guard.sh and checks whether it blocks (exit 2) or allows (exit 0).
GUARD="$(cd "$(dirname "$0")" && pwd)/guard.sh"
WORK=$(mktemp -d)
trap 'rm -r "$WORK"' EXIT
git init -q -b main "$WORK/onmain"
git init -q -b feature/x "$WORK/onfeature"
git init -q -b master "$WORK/onmaster"
git init -q -b main "$WORK/newrepo"
for r in onmain onfeature onmaster; do git -C "$WORK/$r" commit -q --allow-empty -m init; done
mkdir "$WORK/norepo"

fails=0
check() {
  local want=$1 name=$2 json=$3 got
  echo "$json" | "$GUARD" 2>/dev/null
  got=$?
  if [ "$got" = "$want" ]; then echo "ok   $name"; else echo "FAIL $name: got $got, want $want"; fails=$((fails + 1)); fi
}
bash_cmd() { bash_in "$WORK/norepo" "$1"; }
bash_in() { jq -nc --arg d "$1" --arg c "$2" '{tool_name:"Bash",cwd:$d,tool_input:{command:$c}}'; }
edit() { jq -nc --arg f "$1" '{tool_name:"Edit",tool_input:{file_path:$f}}'; }

check 2 "rm -rf"                 "$(bash_cmd 'rm -rf build')"
check 2 "rm -fr after &&"        "$(bash_cmd 'cd x && rm -fr build')"
check 2 "rm -r -f split flags"   "$(bash_cmd 'rm -r -f build')"
check 0 "quoted text is ignored" "$(bash_cmd 'bash -c "rm -Rf /"')"
check 0 "find -prune then rm -f" "$(bash_cmd 'find . -prune -o -exec rm -f {} +')"
check 0 "branch named cleanup"   "$(bash_cmd 'git checkout -b feature/cleanup')"
check 0 "sudo in commit message" "$(bash_cmd 'git commit -m "remove sudo from script"')"
check 0 "heredoc body ignored"   "$(bash_cmd "$(printf 'git commit -F - <<EOF\nrm -rf old\nsudo x\nEOF')")"
check 0 "heredoc in \$(cat)"     "$(bash_cmd "$(printf 'git commit -m "$(cat <<'"'"'EOF'"'"'\ngit clean it\nEOF\n)"')")"
check 2 "rm after heredoc"       "$(bash_cmd "$(printf 'cat <<EOF\nx\nEOF\nrm -rf build')")"
check 0 "plain rm"               "$(bash_cmd 'rm foo.txt')"
check 0 "rm -r without force"    "$(bash_cmd 'rm -r build')"
check 0 "word containing rm"     "$(bash_cmd 'git commit -m "perform -rf"')"
check 2 "git push --force"       "$(bash_cmd 'git push --force origin x')"
check 2 "git push -f"            "$(bash_cmd 'git -C repo push -f')"
check 2 "git push +refspec"      "$(bash_cmd 'git push origin +x')"
check 2 "git push '+refspec'"    "$(bash_cmd "git push origin '+x'")"
check 2 "git push \"+refspec\""  "$(bash_cmd 'git push origin "+x"')"
check 2 "git push --mirror"      "$(bash_cmd 'git push --mirror')"
check 0 "git push"               "$(bash_cmd 'git push -u origin feature/x')"
check 2 "git reset --hard"       "$(bash_cmd 'git reset --hard HEAD~1')"
check 2 "git clean"              "$(bash_cmd 'git clean -fd')"
check 2 "sudo"                   "$(bash_cmd 'echo; sudo nixos-rebuild')"
check 2 "git commit on main"     "$(bash_in "$WORK/onmain" 'git commit -m x')"
check 2 "git commit on master"   "$(bash_in "$WORK/onmaster" 'git add . && git commit -m x')"
check 0 "git commit on feature"  "$(bash_in "$WORK/onfeature" 'git commit -m x')"
check 0 "git commit outside git" "$(bash_in "$WORK/norepo" 'git commit -m x')"
check 2 "git -C main commit"     "$(bash_in "$WORK/onfeature" "git -C $WORK/onmain commit -m x")"
check 0 "git -C feature commit"  "$(bash_in "$WORK/onmain" "git -C $WORK/onfeature commit -m x")"
check 2 "cd main && git commit"  "$(bash_in "$WORK/onfeature" "cd $WORK/onmain && git commit -m x")"
check 0 "cd feature && commit"   "$(bash_in "$WORK/onmain" "cd $WORK/onfeature && git commit -m x")"
check 2 "cd relative to cwd"     "$(bash_in "$WORK" 'cd onmain; git commit -m x')"
check 0 "commit in message only" "$(bash_in "$WORK/onmain" 'git log --grep "git commit"')"
check 0 "first commit in new repo" "$(bash_in "$WORK/newrepo" 'git commit -m init')"
check 0 "edit in new repo"       "$(edit "$WORK/newrepo/a.nix")"
check 0 "git commit-tree"        "$(bash_in "$WORK/onmain" 'git commit-tree HEAD^{tree}')"
check 2 "edit on main"           "$(edit "$WORK/onmain/a.nix")"
check 2 "write new dir on main"  "$(edit "$WORK/onmain/new/dir/a.nix")"
touch "$WORK/onmain/a.json"
ln -s "$WORK/onmain/a.json" "$WORK/norepo/link.json"
check 2 "edit via symlink to main" "$(edit "$WORK/norepo/link.json")"
check 0 "edit on feature branch" "$(edit "$WORK/onfeature/a.nix")"
check 0 "edit outside git"       "$(edit "$WORK/norepo/a.txt")"

json=$(bash_cmd 'ls')
echo "$json" | PATH=/nonexistent /bin/bash "$GUARD" 2>/dev/null
if [ $? = 2 ]; then echo "ok   no jq fails closed"; else echo "FAIL no jq fails closed"; fails=$((fails + 1)); fi

[ "$fails" = 0 ]
