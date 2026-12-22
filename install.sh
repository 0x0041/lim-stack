#!/bin/sh
# Install the Lim Stack modules into this Hermes Agent installation.
#
#   sh install.sh [--accept-scan-findings]
#
# Plugins are installed disabled; enable the ones you need afterwards. The skills of every module are
# copied into the skills directory of the Hermes home, because Hermes does not pick up the skills/
# folder of an installed plugin. Whatever is already there is left untouched, so the script can be run
# again at any time. A module that fails does not stop the others, but it is named at the end and the
# exit code is 1.
#
# Options
#   --accept-scan-findings   install a plugin even when the Hermes security scan returns a "caution"
#                            verdict (hermes plugins install --force). Without it Hermes asks in a
#                            terminal and refuses elsewhere. A "dangerous" verdict blocks either way.
#
# Environment
#   LIM_STACK_SOURCE   a directory with local checkouts (lim-guard/, lim-skills/, ...) to install from
#                      instead of GitHub, for checking a tree before it is published
#   LIM_STACK_OWNER    the GitHub account to install from (default: 0x0041)
#   HERMES_HOME        the Hermes home, read by Hermes itself (default: ~/.hermes)
#
# Exit codes: 0 = every module installed or already present, 1 = at least one module failed,
# 2 = nothing was attempted (wrong usage or a missing requirement).
set -u

OWNER="${LIM_STACK_OWNER:-0x0041}"
SOURCE="${LIM_STACK_SOURCE:-}"
PLUGINS="lim-graph lim-guard lim-outbound lim-conveyor lim-journal"
SKILL_REPOS="lim-skills"
ACCEPT=""
FAILED=""
WORK=""

die() { echo "install.sh: $*" >&2; exit 2; }
fail() { echo "   FAILED: $1: $2" >&2; FAILED="$FAILED
   $1: $2"; }

for arg in "$@"; do
  case "$arg" in
    --accept-scan-findings) ACCEPT="--force" ;;
    -h|--help) sed -n '2,/^set -u/p' "$0" | sed -e '/^set -u/d' -e 's/^# \{0,1\}//'; exit 0 ;;
    *) die "unknown option: $arg (see --help)" ;;
  esac
done

command -v hermes >/dev/null 2>&1 || die "hermes CLI not found on PATH"
command -v git >/dev/null 2>&1 || die "git not found on PATH"
if [ -n "$SOURCE" ]; then
  SOURCE="$(cd "$SOURCE" 2>/dev/null && pwd)" || die "LIM_STACK_SOURCE is not a directory"
fi

# Ask Hermes where its home is: a selected profile has a home of its own.
HOME_DIR="$(hermes config path 2>/dev/null | tail -n 1)"
case "$HOME_DIR" in
  /*/config.yaml) HOME_DIR="${HOME_DIR%/config.yaml}" ;;
  *) HOME_DIR="${HERMES_HOME:-$HOME/.hermes}" ;;
esac
[ -d "$HOME_DIR" ] || die "the Hermes home does not exist: $HOME_DIR (start Hermes once first)"
[ -O "$HOME_DIR" ] || die "run this as the user who owns $HOME_DIR (in the official Docker image: docker exec -u hermes)"
SKILLS="$HOME_DIR/skills"
mkdir -p "$SKILLS" || die "cannot create $SKILLS"

WORK="$(mktemp -d)" || die "cannot create a temporary directory"
trap 'rm -rf "$WORK"' EXIT
trap 'exit 130' INT
trap 'exit 143' TERM

# fetch <repo>: put the repository into $WORK/<repo>.
fetch() {
  if [ -z "$SOURCE" ]; then
    GIT_TERMINAL_PROMPT=0 git clone --quiet --depth 1 "https://github.com/$OWNER/$1.git" "$WORK/$1"
    return
  fi
  [ -d "$SOURCE/$1" ] || { echo "   no such directory: $SOURCE/$1" >&2; return 1; }
  cp -R "$SOURCE/$1" "$WORK/$1" && rm -rf "$WORK/$1/.git"
}

# plugin_identifier <repo>: what to hand to "hermes plugins install". Hermes installs from Git only, so
# a local tree is committed to a temporary repository first.
plugin_identifier() {
  if [ -z "$SOURCE" ]; then
    echo "$OWNER/$1"
    return
  fi
  fetch "$1" || return 1
  (
    cd "$WORK/$1" || exit 1
    find . -type d -name __pycache__ -prune -exec rm -rf {} +
    git init --quiet . && git add --all --force . &&
      git -c user.name=lim-stack -c user.email=lim-stack@localhost -c commit.gpgsign=false \
        -c core.hooksPath=/dev/null commit --quiet --message "local tree"
  ) >&2 || return 1
  echo "file://$WORK/$1"
}

# find_skill <name>: the path of an installed skill of that name, in any category folder.
find_skill() {
  find -L "$SKILLS" -name '.*' -prune -o -type d -name "$1" -print 2>/dev/null | while IFS= read -r dir; do
    if [ -f "$dir/SKILL.md" ]; then echo "$dir"; break; fi
  done
}

# install_skills <module> <its skills directory>: copy every skill that is not there yet.
install_skills() {
  for dir in "$2"/*/; do
    dir="${dir%/}"
    [ -d "$dir" ] || continue
    name="$(basename "$dir")"
    if [ ! -f "$dir/SKILL.md" ]; then
      fail "$1" "skill $name has no SKILL.md"
      continue
    fi
    present="$(find_skill "$name")"
    if [ -n "$present" ]; then
      if diff -r "$dir" "$present" >/dev/null 2>&1; then
        echo "   skill already installed: $name"
      else
        echo "   skill already exists and differs, left untouched: $present"
      fi
    elif [ -e "$SKILLS/$name" ]; then
      fail "$1" "$SKILLS/$name exists but holds no SKILL.md; move it away and run this again"
    elif cp -R "$dir" "$SKILLS/.lim-stack-partial.$$" && mv "$SKILLS/.lim-stack-partial.$$" "$SKILLS/$name"; then
      echo "   skill installed: $name"
    else
      rm -rf "$SKILLS/.lim-stack-partial.$$"
      fail "$1" "skill $name could not be copied to $SKILLS"
    fi
  done
}

install_plugin() {
  target="$HOME_DIR/plugins/$1"
  if [ -e "$target" ]; then
    echo "   plugin already installed, left untouched (update it with: hermes plugins update $1)"
  else
    id="$(plugin_identifier "$1")" || { fail "$1" "the source could not be prepared"; return; }
    # ACCEPT is empty or one flag; the target does not exist, so --force replaces nothing here.
    if ! hermes plugins install "$id" --no-enable $ACCEPT; then
      fail "$1" "hermes plugins install refused it, see the output above"
      return
    fi
  fi
  if ! hermes plugins doctor "$target" --ci; then
    fail "$1" "hermes plugins doctor reported an error"
    return
  fi
  install_skills "$1" "$target/skills"
}

for repo in $PLUGINS; do
  echo "== $repo (plugin)"
  install_plugin "$repo"
done

for repo in $SKILL_REPOS; do
  echo "== $repo (skills)"
  if fetch "$repo" && [ -d "$WORK/$repo/skills" ]; then
    install_skills "$repo" "$WORK/$repo/skills"
  else
    fail "$repo" "the skills could not be fetched"
  fi
done

cat <<EOF
== lim-vault (by hand: it needs a folder of your choice)
   1. git clone https://github.com/$OWNER/lim-vault.git
   2. Copy the contents of lim-vault/vault/ into an empty folder, the assistant's working directory,
      and lim-vault/templates/ to where your note tool looks for templates.
   3. cp -R lim-vault/skills/personal-memory "$SKILLS/"
   4. Optional: lim-vault/skills/obsidian has the name of a skill that comes with Hermes. Keep one of the two;
      the README of lim-vault says how.
== lim-backup (by hand: it needs a disk and a schedule)
   1. git clone https://github.com/$OWNER/lim-backup.git
   2. Write a configuration file from lim-backup/examples/config.example.json.
   3. python3 lim-backup/lim_backup.py --config <file> --check-access, then the same with --dry-run.
   4. Run it once for real, then schedule it; the template in examples/ is for launchd (macOS).
EOF

if [ -n "$FAILED" ]; then
  echo "== NOT COMPLETE. Failed:$FAILED" >&2
  echo "   The other modules are in place. Fix the cause and run the script again." >&2
  if [ -z "$ACCEPT" ]; then
    echo "   If Hermes stopped a plugin over a \"caution\" scan verdict: read the findings, and if you accept" >&2
    echo "   them, run: sh install.sh --accept-scan-findings" >&2
  fi
  exit 1
fi

cat <<EOF
== Done. Plugins that were new are installed but disabled. Enable what you need, one at a time:
   hermes plugins enable lim-guard
   lim-journal writes nothing until its folder is set: hermes plugins config lim-journal
   Read the README of a module before enabling it. New skills are loaded in a new session.
EOF
