<!-- Author: Rommel Porras -->

# Kiro CLI Installation Checklist

[Back to README](../../README.md) | Related: [IDE + WSL2 setup](kiro-ide-wsl-setup.md) | [Troubleshooting](troubleshooting.md)

Get Kiro CLI running with this global config in 4 steps.

## Prerequisites

- [Kiro CLI](https://kiro.dev/docs/cli/installation/) installed
- Node.js (for Context7 MCP via `npx`)
- Python 3 + [uv](https://docs.astral.sh/uv/) (for AWS MCP servers via `uvx`)

## 1. Install Kiro CLI

```bash
curl -fsSL https://cli.kiro.dev/install | bash
```

First run triggers browser authentication:

```bash
kiro-cli
```

Verify the install:

```bash
kiro-cli doctor
```

## 2. Clone and symlink

```bash
git clone <team-repo-url> ~/your/path/kiro-config
cd ~/your/path/kiro-config
./setup.sh
```

`setup.sh` symlinks `~/.kiro/{agents,skills,steering,hooks,docs}` into your clone, then
runs `scripts/sync-mcp.sh` to **merge** the team's MCP servers (Context7, AWS Docs) into
your existing `~/.kiro/settings/mcp.json` — your personal MCP config (e.g., Gitlab,
Atlassian) is preserved as-is.

> **Personalize paths:** run `./scripts/personalize.sh` to update agent allowedPaths to your project directories. See [GETTING-STARTED.md](../../GETTING-STARTED.md) for the full walkthrough.

## 3. Set AWS profile (if using AWS MCP servers)

MCP servers inherit `AWS_PROFILE` from the shell — no profile or region is hardcoded.

```bash
export AWS_PROFILE=<your-profile>
kiro-cli
```

If MCP servers fail to load, re-authenticate:

```bash
aws sso login --profile <your-profile>
```

> Skip this step if you don't use AWS. The Context7 MCP server works without any
> AWS configuration.

## 4. Verify

Inside a Kiro CLI session, run:

```
/context show
```

**Expected:**
- 10 global steering files (`engineering.md`, `tooling.md`, `universal-rules.md`, `python-boto3.md`, `security.md`, `aws-cli.md`, `shell-bash.md`, `web-development.md`, `frontend.md`, `design-principles.md`)
- 17 global skills
- 2 global MCP servers (Context7, AWS Docs)

Also check:

```
/mcp       # MCP servers loaded
/tools     # Tools available and auto-approved
```

### What's auto-approved

The base agent pre-approves read-only tools (`read`, `grep`, `glob`, `web_fetch`,
`web_search`, Context7, AWS docs) so they run without prompts. Write and shell operations
still require approval — press `t` to trust a tool for the session.

### Trusted paths

After running `personalize.sh`, your project paths are wired into every agent. To check the current state:

```bash
jq '.toolsSettings.fs_read.allowedPaths, .toolsSettings.fs_write.allowedPaths' agents/devops-orchestrator.json
```

> Customize paths by running `personalize.sh` (preferred) or editing the agent JSONs' `toolsSettings` directly.

## Updating

Pull the latest and re-personalize:

```bash
cd ~/your/path/kiro-config && git pull
./scripts/personalize.sh   # re-applies your paths from .local-paths
```

`.local-paths` is gitignored, so your paths survive pulls. Re-running `personalize.sh`
reads `.local-paths` silently and re-applies without prompting.

## Kiro IDE (optional)

If you use Kiro IDE (not just CLI) on WSL2, see [IDE + WSL2 setup](kiro-ide-wsl-setup.md)
for the required extension fix.

## Next steps

- [Skill catalog](../reference/skill-catalog.md) — understand the 17 available skills
- [Security model](../reference/security-model.md) — how the 3 defense layers work
- [Creating custom agents](../reference/creating-agents.md) — build project-specific agents
- [Audit playbook](../reference/audit-playbook.md) — invariants and health checks for ongoing maintenance
- [Troubleshooting](troubleshooting.md) — when things break
