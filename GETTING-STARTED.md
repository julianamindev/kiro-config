# Getting Started

Team Kiro CLI configuration — a multi-agent AI assistant with engineering guardrails.
Talk to it like a senior engineer. It plans, delegates to specialists, reviews its own
work, and enforces safety rules (secret scanning, destructive-command blocking) automatically.

This guide assumes **Windows + WSL2** (the team's primary environment). Linux/macOS users:
skip the Windows-specific subsections; the rest applies directly.

---

## Table of contents

1. [What you get](#what-you-get)
2. [Prerequisites](#prerequisites)
3. [Setup steps](#setup-steps)
4. [Smoke test](#smoke-test)
5. [Day-to-day usage](#day-to-day-usage)
6. [Updating](#updating)
7. [Troubleshooting](#troubleshooting)

---

## What you get

- An **orchestrator agent** that handles conversation, planning, design, and git ops
- **6 specialist subagents** that the orchestrator delegates to: Python, shell, frontend, docs, refactor, reviewer
- **A project-local agent** (`devops-kiro-config`) for editing this kiro-config from inside its own repo
- **17 skills** that auto-activate on phrase matches (debugging, verification, code review, doc drift, etc.)
- **10 hooks** enforcing security and the self-learning pipeline:
  - Secret scanning blocks AWS keys, tokens before they hit disk
  - Destructive command blocking (no `rm -rf`, no infra mutations)
  - Self-learning: corrections you give get captured and re-injected into future sessions
- **10 steering docs** loaded into every agent's context (engineering, security, AWS CLI, Python/boto3, shell/bash, frontend, web, design principles, universal rules, tooling)

---

## Prerequisites

### 1. WSL2 with a Linux distribution

If you don't already have it:

```powershell
# In Windows PowerShell as Administrator
wsl --install
```

Reboot, then run any commands below inside your WSL terminal (Ubuntu is the default and what this guide assumes).

### 2. Kiro CLI installed in WSL

Install per <https://kiro.dev>. Verify with:

```bash
kiro-cli --version
```

If it's not found, install it before continuing. The IDE is optional — terminal `kiro-cli chat` is sufficient.

### 3. System packages

Install in WSL:

```bash
sudo apt update
sudo apt install -y nodejs npm jq
```

- **`nodejs` + `npm`** — required for MCP servers that use `npx` (Context7)
- **`jq`** — used by `personalize.sh` and for manual JSON edits

### 4. `uv` (Python tool runner)

Required for MCP servers that use `uvx` (AWS docs MCP):

```bash
curl -LsSf https://astral.sh/uv/install.sh | sh
source ~/.bashrc
```

Verify:

```bash
which uvx   # expect /home/<you>/.local/bin/uvx
```

---

## Setup steps

All commands run in your WSL terminal.

### Step 1 — Clone the team repo

```bash
git clone <team-repo-url> ~/your/path/kiro-config
cd ~/your/path/kiro-config
```

Pick a path that's stable. If you clone to a Windows-side path (under `/mnt/c/...`), keep
in mind that I/O is slower than WSL-native. For best performance, clone to `~/` (WSL home).

### Step 2 — Fix CRLF line endings (Windows-only, one-time)

If you cloned on Windows, every `.sh` file probably has CRLF line endings, which breaks
bash. Two fixes; do both:

**a) Tell git to expect CRLF when comparing files** (no file changes; just for git status):

```bash
git config core.autocrlf true
```

**b) Convert all repo `.sh` files to LF in-place** so bash can run them:

```bash
find . -name "*.sh" -type f -not -path './.git/*' -print0 | xargs -0 sed -i 's/\r$//'
```

Verify:

```bash
file setup.sh   # should print "Bourne-Again shell script, ASCII text executable" (NOT "CRLF")
```

> **Why we don't add a `.gitattributes` upstream:** it would force LF on commit for all
> users, which can break Windows-only contributors editing other files. The team's
> convention is: WSL users keep `autocrlf=true` for diff hygiene, strip CRLF from `.sh`
> after each clone or pull that touches them.

### Step 3 — Run `setup.sh`

This symlinks the repo into `~/.kiro/` so kiro-cli can find the config. Safe and reversible.

```bash
./setup.sh
```

Expected output: 5 symlink lines (`agents`, `skills`, `steering`, `hooks`, `docs`) plus a
short MCP sync block. If you already have those directories as real directories,
`setup.sh` renames them to `<dir>.bak` before symlinking.

**Your existing `~/.kiro/settings/mcp.json` is preserved.** `setup.sh` does NOT symlink
`settings/` — instead it runs `scripts/sync-mcp.sh` which **merges** the team's
`mcp.json` into your existing one:

- Servers the team ships (currently `context7` + `awslabs.aws-documentation-mcp-server`)
  are added if you don't have them
- Servers you already have (Gitlab, Atlassian, anything personal) are preserved as-is
- For same-named servers, **your version wins** — your customizations and tokens are never overwritten
- Idempotent: re-running is safe, does nothing if nothing's missing

So you can keep your private MCP config (with tokens) entirely local. Just **don't** commit
your version to the team repo — only edit the team's `settings/mcp.json` in the repo
when you're adding a new team-wide server.

### Step 4 — Run `personalize.sh`

This sets the project directories agents can read/write.

```bash
./scripts/personalize.sh
```

When prompted:

```
Enter project parent directories, one per line. Empty line to finish.
> /mnt/c/Users/<you>/path/to/your/projects-parent
>
Path to your kiro-config clone (Enter for: <auto-detected>):
>
```

- For Windows-side projects, use `/mnt/c/...` paths
- Paths with spaces (e.g., `/mnt/c/Users/you/OneDrive - Acme/...`) work fine — just type them naturally
- The parent directory matters more than the specific project. If your projects live under `OneDrive - Acme/Documents/gitlab/`, point at that — agents then have access to every subproject

Your answers save to `.local-paths` (gitignored). Future `./scripts/personalize.sh` re-runs
are silent — they re-read your saved paths and re-apply.

Verify the result:

```bash
jq '.toolsSettings.fs_read.allowedPaths' agents/devops-orchestrator.json
```

Should list `~/.kiro`, your project parent, and `./**`.

### Step 5 — MCP server check

Inside `kiro-cli chat`, type `/mcp`. Two servers should appear green:

- `context7` — library/framework documentation lookup (uses `npx`)
- `awslabs.aws-documentation-mcp-server` — AWS service docs (uses `uvx`)

If either fails, double-check `which uvx` and `which npx` both point to `/home/...` or `/usr/bin/...` (NOT `/mnt/c/...` — Windows interop binaries don't work reliably for MCP).

MCP servers are nice-to-have lookups. The orchestrator + specialists work without them.

---

## Smoke test

In your WSL terminal:

```bash
cd ~/path/to/one/of/your/projects
kiro-cli chat
```

You should see:

> *Orchestrator active — I handle planning and conversation directly, and delegate coding to specialist subagents. What are we working on?*

Try a read-only prompt:

> *Walk me through how this project is organized.*

The orchestrator should read several files from your project and produce a structured summary. If you see this work, setup is verified.

---

## Day-to-day usage

You always talk to the orchestrator. It figures out which specialist to call.

| What to say | What happens |
|---|---|
| *"Explain how this module works."* | Orchestrator handles directly (no delegation) |
| *"Add a function that does X."* | Delegated to `devops-python` (or `devops-shell` / `devops-frontend` depending on file types) |
| *"Review this directory for issues."* | Delegated to `devops-reviewer` (read-only) |
| *"Refactor — too much duplication."* | Delegated to `devops-refactor`, with auto-review afterwards |
| *"Update the README to mention X."* | Delegated to `devops-docs` |
| *"Commit and push these changes."* | Orchestrator handles directly via the `commit` and `push` skills |
| *"Health check this codebase."* | Orchestrator runs the `codebase-audit` skill |
| *"Check my docs for drift."* | Orchestrator runs `doc-drift` (parallel auditors across structural, prose, metadata) |

After any specialist returns, the orchestrator automatically runs the `post-implementation`
pipeline: quality gate, doc-staleness check, auto-review by `devops-reviewer`, friction
captured to `docs/improvements/pending.md`.

For deeper usage patterns, see:

- [USAGE-GUIDE.md](USAGE-GUIDE.md) — usage cookbook
- [docs/usage/how-it-works.md](docs/usage/how-it-works.md) — mental model, agent roster
- [docs/usage/workflows.md](docs/usage/workflows.md) — common prompts and patterns
- [docs/usage/tips.md](docs/usage/tips.md) — getting better results
- [docs/usage/commands.md](docs/usage/commands.md) — CLI commands and skill triggers

---

## Updating

When the team repo gets new commits:

```bash
cd ~/your/path/kiro-config
git pull
./scripts/personalize.sh   # re-applies your saved paths silently
```

If the pull touches any `.sh` files, you'll need to re-strip CRLF (Step 2b above) before
they'll run again. Quick recheck:

```bash
file setup.sh hooks/*.sh | grep CRLF   # should output nothing
```

If you see CRLF in any output, re-run:

```bash
find . -name "*.sh" -type f -not -path './.git/*' -print0 | xargs -0 sed -i 's/\r$//'
```

---

## Troubleshooting

### `kiro-cli` welcome message doesn't match this repo's orchestrator

Check the symlinks are intact:

```bash
ls -la ~/.kiro/agents/   # should show JSON files via symlink
readlink ~/.kiro/agents  # should point to your kiro-config clone
```

If broken, re-run `./setup.sh`.

### `Permission denied` reading files in my project

`fs_read.allowedPaths` doesn't include your project's parent directory. Re-check:

```bash
jq '.toolsSettings.fs_read.allowedPaths' agents/devops-orchestrator.json
```

If your project isn't covered, edit `.local-paths` to add the right parent and re-run
`./scripts/personalize.sh`.

### `/usr/bin/env: 'bash\r': No such file or directory`

You hit the CRLF issue. Run Step 2b again.

### MCP server stays "loading" forever

`npx` or `uvx` likely points at the Windows binary (via WSL interop) instead of the
WSL-native one. Run:

```bash
which npx   # must NOT contain /mnt/c/
which uvx
```

If either points to `/mnt/c/...`, your PATH is wrong. Open a fresh WSL shell or
re-install Node natively in WSL:

```bash
sudo apt install -y nodejs npm
```

### MCP server fails with `connection closed: initialize response`

Server crashed during init. Check the actual error:

```bash
uvx <server-name> 2>&1 | head -20     # for uvx-based servers
npx <package-name> 2>&1 | head -20    # for npx-based servers
```

Most often: Python/Node version mismatch, or the upstream package was deprecated. If the server is non-essential for your work, disable it:

```bash
tmp=$(mktemp)
jq '.mcpServers["<server-name>"].disabled = true' settings/mcp.json > "$tmp" \
  && mv "$tmp" settings/mcp.json
```

### Hook scripts blocking something I want to do

The hooks are safety gates (secret scanning, destructive command blocking). They print
which hook fired and why. If a block is incorrect, file an issue. Don't disable hooks —
they protect against real failure modes (committed AWS keys, accidental `rm -rf`).

### Conflict between Windows git and WSL git on this repo

If `git status` shows every file as "modified" in WSL but clean in PowerShell (or vice versa), you have a line-ending mismatch:

```bash
git config core.autocrlf true   # in WSL, in this repo
git status                       # should now match PowerShell
```

This is Step 2a above. Re-run if it ever drifts (e.g., after cloning fresh on a new machine).

### I want to undo `setup.sh`

```bash
# Remove the 5 symlinks (settings/ is not symlinked — leave it alone)
rm ~/.kiro/agents ~/.kiro/skills ~/.kiro/steering ~/.kiro/hooks ~/.kiro/docs

# Restore your pre-setup directories from .bak (if you had real dirs before)
mv ~/.kiro/skills.bak ~/.kiro/skills 2>/dev/null
mv ~/.kiro/agents.bak ~/.kiro/agents 2>/dev/null
mv ~/.kiro/steering.bak ~/.kiro/steering 2>/dev/null
mv ~/.kiro/hooks.bak ~/.kiro/hooks 2>/dev/null
mv ~/.kiro/docs.bak ~/.kiro/docs 2>/dev/null
```

To undo just the MCP merge, edit `~/.kiro/settings/mcp.json` directly and remove the
team's servers. They were merged in by `scripts/sync-mcp.sh`; you can re-run that
script anytime to re-add them.

This removes the symlinks and restores your pre-setup state. The kiro-config repo on disk is untouched — re-run `./setup.sh` anytime.

---

## Further reading

| Doc | What it covers |
|-----|---------------|
| [README.md](README.md) | Architecture overview, agent counts, skill matrix |
| [USAGE-GUIDE.md](USAGE-GUIDE.md) | Cookbook of real prompts |
| [docs/usage/how-it-works.md](docs/usage/how-it-works.md) | Mental model, delegation flow |
| [docs/usage/workflows.md](docs/usage/workflows.md) | Common patterns |
| [docs/usage/tips.md](docs/usage/tips.md) | Getting better results |
| [docs/usage/commands.md](docs/usage/commands.md) | CLI commands, keyboard shortcuts, skill triggers |
| [docs/reference/security-model.md](docs/reference/security-model.md) | 3-layer defense — hooks, denied paths, denied commands |
| [docs/reference/skill-catalog.md](docs/reference/skill-catalog.md) | All skills with triggers |
| [docs/reference/creating-agents.md](docs/reference/creating-agents.md) | How to add a new specialist |
| [docs/reference/customizing.md](docs/reference/customizing.md) | How to extend and adapt |
| [docs/reference/audit-playbook.md](docs/reference/audit-playbook.md) | Invariants, health checks, deep audit protocol |
| [docs/setup/kiro-ide-wsl-setup.md](docs/setup/kiro-ide-wsl-setup.md) | If you want Kiro IDE in addition to terminal |
| [docs/setup/troubleshooting.md](docs/setup/troubleshooting.md) | More troubleshooting |
