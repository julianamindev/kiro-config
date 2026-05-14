# Changelog

Team Kiro CLI configuration — changes since fork from upstream `rommelporras/kiro-config`.

Format based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/).

## [Unreleased]

### Added
- Fresh team-config fork from upstream
- `personalize.sh` now supports paths containing spaces (e.g., OneDrive paths on Windows)
- `.local-paths` uses bash array format with automatic migration from legacy string format

### Removed
- TDD enforcement skill and all related references
- `devops-typescript` and `devops-terraform` agents (not in scope for this team)
- `typescript-audit` and `terraform-audit` skills
- `steering/typescript.md` and `steering/terraform.md`
- `hooks/terraform-preflight.sh` and `scripts/mark-preflight.sh` (terraform-specific)
- Upstream project history (`docs/specs/`, `docs/audit/`, `docs/improvements/`)

### Changed
- Agent count: 9 (was 11 upstream)
- Skill count: 17 (was 20 upstream)
- Steering doc count: 10 (was 12 upstream)
- Hook count: 10 (was 11 upstream)
- `GETTING-STARTED.md` rewritten as team setup guide with WSL/CRLF/MCP guidance

---

Earlier entries from upstream are preserved in that repository's git history.
This changelog tracks only changes made after the team fork.
