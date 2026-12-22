# Lim Stack

A personal-assistant stack for [Hermes Agent](https://github.com/NousResearch/hermes-agent): a set of independent plugins and skills that together give one assistant a durable memory, a deterministic safety floor, outbound guardrails, delegation discipline, a session journal, a backup routine and a set of working skills.

> **Status: early public preview.** The modules are installable and improvements continue after publication. What has been checked about the installation, and what has not, is listed under [What was checked](#what-was-checked).

## Modules

| Repository | What it does | Installs as |
|---|---|---|
| [`lim-graph`](https://github.com/0x0041/lim-graph) | Associative memory graph over the assistant's fact, document and session stores: search by sections of the notes, documents cut into chunks where a thought ends, explicit links, a doctor command, an evaluation harness with a demo set. Cloud embeddings and a cloud reranker are optional | plugin |
| [`lim-guard`](https://github.com/0x0041/lim-guard) | Deterministic safety floor: refuses, before they run, writes to protected files and destructive commands; integrity manifest | plugin + 4 skills |
| [`lim-outbound`](https://github.com/0x0041/lim-outbound) | Outbound guardrails: blocks secrets and private data in tool arguments, masks secrets in replies, holds long answers for an independent cross-check | plugin + skill + script |
| [`lim-conveyor`](https://github.com/0x0041/lim-conveyor) | Delegation discipline: refuses to dispatch subagents without an active kanban card | plugin + skill |
| [`lim-journal`](https://github.com/0x0041/lim-journal) | Session journal: records every turn mechanically into a human-readable daily journal with secret masking; general session handoff rules | plugin + skill |
| [`lim-skills`](https://github.com/0x0041/lim-skills) | General skills: decision checklist, first-principles analysis, night mode, risk reporting protocol, research report, macOS storage management, local models in LM Studio, open-source release prep with its release tools (gates, hash manifest, check of a public repository) | skills |
| [`lim-vault`](https://github.com/0x0041/lim-vault) | Note-vault skeleton: folder layout, entry READMEs and note templates (day file, task file, research set), the skills `personal-memory` and `obsidian`, board and memory helper scripts — shipped without a single note | by hand: vault skeleton + 2 skills + scripts |
| [`lim-backup`](https://github.com/0x0041/lim-backup) | Multi-stage backup: integrity check, local snapshot, mirror to an external disk, git mirrors of notes and code with secret screening, graph copy, monthly archive | by hand: script + launchd template |

The repositories are public under the MIT license.

**The cloud in `lim-graph` is off by default.** The plugin reads no key and calls no cloud service until you set `cloud: true` in its settings, even when Hermes already holds `OPENROUTER_API_KEY`. After that your questions and pieces of your memory go to a third party; its README says what is sent.

## Install everything

You need a working Hermes Agent and `git`.

```sh
git clone https://github.com/0x0041/lim-stack.git
cd lim-stack
sh install.sh
```

The script

1. installs the five plugins with `hermes plugins install 0x0041/<repo> --no-enable`, so they are there but switched off, and checks each one with `hermes plugins doctor`;
2. copies the skills of these plugins and of `lim-skills` into the `skills/` folder of the Hermes home. This step is needed: Hermes does not pick up the `skills/` folder of an installed plugin, even when the plugin is enabled;
3. prints the steps for `lim-vault` and `lim-backup`, which need decisions of yours.

Nothing that is already there is overwritten, neither a plugin nor a skill, so you can run the script again at any time. If a module fails, the others are still installed, the failed one is named at the end, and the exit code is 1.

### The security scan will stop at lim-guard

Hermes scans every plugin before it installs it and returns a "caution" verdict for `lim-guard`. The guard names the commands and files it protects (`sudo`, `.env`, `rm -rf`), in its rules and still more in its tests, and the scanner reacts to these words. In a terminal Hermes shows the findings and asks whether to install anyway. Without a terminal it refuses, and the script reports `lim-guard` as failed. Read the findings; if you accept them:

```sh
sh install.sh --accept-scan-findings
```

This passes `--force` to `hermes plugins install` for every plugin that is not installed yet. A "dangerous" verdict blocks the installation either way.

In a terminal Hermes also offers to edit the settings of `lim-guard` and `lim-journal`. You can decline and return to them later with `hermes plugins config <name>`.

### Enable what you need

One plugin at a time, after reading its README:

```sh
hermes plugins enable lim-guard
```

`lim-journal` writes nothing until you give it a folder (`hermes plugins config lim-journal`). `lim-conveyor` refuses every delegation that names no active board card, and `lim-guard` refuses to let the assistant switch plugins, so enable these two when you are ready to work that way. New skills are loaded in a new session.

### In the official Docker image

Run the script as the user `hermes`, not as root: `docker exec -it -u hermes <container> sh`.

## Update

`hermes plugins update <name>` updates a plugin, but not the copies of its skills. The script tells you which installed skills differ from the shipped ones and leaves them alone. To take the new version, move the old folder out of `skills/` and run the script again.

## Install one module

```sh
hermes plugins install 0x0041/lim-guard
```

Then read that module's README for its parameters, and copy its skills from `plugins/<name>/skills/` to `skills/` in the Hermes home. Skills without a plugin are in `lim-skills/skills/<name>`. `lim-vault` and `lim-backup` are not plugins; their READMEs describe the setup.

## Check a tree before it is published

```sh
LIM_STACK_SOURCE=/path/to/checkouts sh install.sh
```

The script then takes the modules from local folders (`/path/to/checkouts/lim-guard` and so on) instead of GitHub. Use a throwaway Hermes home or a container for this: a plugin installed this way remembers a temporary source and cannot be updated.

## What was checked

Tested from scratch in the official Docker image of Hermes Agent v1.0.8 (Debian 13, arm64), without any keys and without a model, both from GitHub and from local folders:

- the five plugins and all the skills are installed, and Hermes lists the skills that are meant for Linux (`untrusted-code` and other macOS-only skills are copied, but Hermes hides them there);
- a second run changes no file and keeps an edited skill;
- a missing module and a stop by the security scan are reported and give exit code 1;
- every plugin was enabled alone and then all five together: `hermes plugins doctor` passes, the plugin registers its hooks or tools, and the Hermes gateway starts.

Not checked:

- an installation from scratch on macOS;
- a conversation with a live model on the freshly installed stack;
- `lim-graph` with its stores: a clean Hermes has no fact store and no document index, so only loading was checked;
- the steps for `lim-vault` and `lim-backup`;
- Windows and other Hermes versions.

Reports of what breaks are welcome.

## Principles

- **One repository per module; this repository is only the entry point.** Take everything or take the pieces.
- **Deterministic where it matters.** The safety floor and the outbound guardrails are code, not prompts.
- **Failure modes are stated.** Where a module lets a call through when its own check fails, its README says so.
- **One release gate for all.** Before any push, every repository passes the same checks: two secret scanners, a private-term list, a personal-reference check, a non-Latin letter check, a check for traces of a particular installation, and file hygiene.

## License

MIT. Every module carries the same license; third-party parts are named in the module that contains them.
