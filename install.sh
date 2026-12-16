#!/bin/sh
# Install every Lim Stack module into this Hermes Agent installation.
#
# Requires: the `hermes` CLI on PATH.
# Plugins are installed disabled; enable the ones you need afterwards.
set -eu

OWNER="${LIM_STACK_OWNER:-0x0041}"
HERMES_HOME="${HERMES_HOME:-$HOME/.hermes}"
PLUGINS="lim-graph lim-guard lim-outbound lim-conveyor lim-journal"
HERE="$(cd "$(dirname "$0")" && pwd)"

command -v hermes >/dev/null 2>&1 || { echo "hermes CLI not found on PATH" >&2; exit 1; }
command -v git >/dev/null 2>&1 || { echo "git not found on PATH" >&2; exit 1; }

for repo in $PLUGINS; do
  echo "== plugin: $repo"
  hermes plugins install "$OWNER/$repo" --no-enable
done

echo "== skills: lim-skills"
WORK="$(mktemp -d)"
git clone --quiet "https://github.com/$OWNER/lim-skills.git" "$WORK/lim-skills"
mkdir -p "$HERMES_HOME/skills"
for dir in "$WORK"/lim-skills/skills/*/; do
  name="$(basename "$dir")"
  if [ -e "$HERMES_HOME/skills/$name" ]; then
    echo "   skill already exists, left untouched: $name"
  else
    cp -R "$dir" "$HERMES_HOME/skills/$name"
    echo "   installed: $name"
  fi
done

echo "== backup: lim-backup is a script, not a plugin"
echo "   git clone https://github.com/$OWNER/lim-backup.git and follow its README"
echo "   (configuration file, scheduler template, first dry run)."

echo "== verification"
hermes plugins doctor

echo "Done. Enable the plugins you need, for example:"
echo "   hermes plugins enable lim-guard"
