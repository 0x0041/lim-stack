# Lim Stack

A personal-assistant stack for [Hermes Agent](https://github.com/NousResearch/hermes-agent): a set of independent plugins and skills that together give one assistant a durable memory, a deterministic safety floor, outbound guardrails, delegation discipline, a session journal, a backup routine and a set of working skills.

> **Status: early public preview.** Every module is published as a distilled edition of a running installation: the behaviour is the same, the personal parts are removed, and improvements continue after publication. The install path below has not yet been exercised on a clean profile — the first run is yours, and reports of what breaks are welcome.

## Modules

| Repository | What it does | Installs as |
|---|---|---|
| [`lim-graph`](https://github.com/0x0041/lim-graph) | Associative memory graph over the assistant's fact, document and session stores: recall, explicit links, a doctor command, an evaluation harness | plugin |
| [`lim-guard`](https://github.com/0x0041/lim-guard) | Deterministic safety floor: refuses, before they run, writes to protected files and destructive commands; integrity manifest | plugin + 3 skills |
| [`lim-outbound`](https://github.com/0x0041/lim-outbound) | Outbound guardrails: blocks secrets and private data in tool arguments, masks secrets in replies, holds long answers for an independent cross-check | plugin + skill + script |
| [`lim-conveyor`](https://github.com/0x0041/lim-conveyor) | Delegation discipline: refuses to dispatch subagents without an active kanban card | plugin + skill |
| [`lim-journal`](https://github.com/0x0041/lim-journal) | Session journal: records every turn mechanically into a human-readable daily journal with secret masking; general session handoff rules | plugin + skill |
| [`lim-backup`](https://github.com/0x0041/lim-backup) | Multi-stage backup: integrity check, local snapshot, mirror to an external disk, git mirrors of notes and code with secret screening, graph copy, monthly archive | script + launchd template |
| [`lim-skills`](https://github.com/0x0041/lim-skills) | General skills: decision checklist, first-principles analysis, night mode, risk reporting protocol, research report, open-source release prep | skills |
| [`lim-vault`](https://github.com/0x0041/lim-vault) | Note-vault skeleton: folder layout, entry READMEs and note templates (day file, task file, research set), the keeping skills, board and memory helper scripts — shipped without a single note | vault skeleton + skills + scripts |

The repositories are public under the MIT license.

## Install everything

```sh
git clone https://github.com/0x0041/lim-stack.git
cd lim-stack
sh install.sh
```

The script installs each plugin with `hermes plugins install 0x0041/<repo> --no-enable`, copies the skills into `$HERMES_HOME/skills/`, prints the backup setup steps, and finishes with `hermes plugins doctor`. Enable what you need afterwards:

```sh
hermes plugins enable lim-guard
```

## Install one module

```sh
hermes plugins install 0x0041/lim-guard
```

Then read that module's README for its parameters. Skills without a plugin are copied or linked from `lim-skills/skills/<name>` into `$HERMES_HOME/skills/`. `lim-vault` is not a plugin: copy its `vault/` into the folder the assistant uses as its working directory and its `skills/` next to the others (see its README). The backup module is a script, not a plugin: see its README for the configuration file and the scheduler template.

## Principles

- **One repository per module; this repository is only the entry point.** Take everything or take the pieces.
- **Deterministic where it matters.** The safety floor and the outbound guardrails are code, not prompts.
- **Failure modes are stated.** Where a module lets a call through when its own check fails, its README says so.
- **One release gate for all.** Before any push, every repository passes the same checks: two secret scanners, the owner's private-term list, a personal-reference check, a Cyrillic check and file hygiene.

## License

MIT. Every module carries the same license.
