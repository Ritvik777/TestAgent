#!/usr/bin/env bash
#
# setup-cursor.sh
# Scaffolds Cursor rules, skills, subagents, and memory for a Python stack:
# MongoDB, PostgreSQL, Qdrant, AWS, Cloudflare.
#
# Usage:
#   cd /path/to/your/repo
#   bash setup-cursor.sh
#
set -euo pipefail

if [ -d ".cursor" ]; then
  echo "⚠️  .cursor/ already exists. This script will write/overwrite files inside it."
  read -r -p "Continue? [y/N] " reply
  case "$reply" in
    [yY]*) ;;
    *) echo "Aborted."; exit 1 ;;
  esac
fi

echo "→ Creating directories..."
mkdir -p .cursor/rules .cursor/agents .cursor/skills/land-feature .ai/memory

# ---------------------------------------------------------------------------
# 1. Always-on stack rules
# ---------------------------------------------------------------------------
echo "→ Writing .cursor/rules/stack.mdc"
cat > .cursor/rules/stack.mdc << 'EOF'
---
description: Core stack conventions applied to every agent in this repo
globs:
alwaysApply: true
---
# Stack conventions

- **Language**: Python 3.11+. Type hints on public functions; prefer `dataclasses` /
  Pydantic models at boundaries. Match existing style (sync vs async) in each module.
- **APIs**: FastAPI (or existing framework) for HTTP. Keep route handlers thin —
  validate input, authorize, delegate to services. No business logic buried in routers.
- **PostgreSQL**: System of record for relational data. Migrations via Alembic (or
  project standard). Parameterized queries only; no string-built SQL. Index and
  transaction boundaries belong in service layer docs when non-obvious.
- **MongoDB**: Document store for flexible / high-write shapes. Explicit schema
  conventions in code (Pydantic or typed dicts). Avoid cross-DB transactions unless
  designed; document consistency model in `decisions.md` when adding dual-write flows.
- **Qdrant**: Vector search only — embeddings pipeline, collection naming, and
  dimensionality must match production. Never hardcode API keys; use env / AWS secrets.
- **Infra**: AWS (compute, RDS/Aurora, DocumentDB or Atlas, S3, Secrets Manager,
  IAM). DNS and edge via Cloudflare — treat DNS/WAF changes as code-reviewed config,
  not one-off dashboard edits.
- **Tests are non-negotiable**: pytest + pytest-asyncio where async; use factories or
  fixtures, not copy-paste setup. Integration tests may use testcontainers or marked
  `@pytest.mark.integration` with documented env requirements.
- **Quality bar**: Reject code that "works" but is structurally wrong. Treat any
  unfamiliar library call as unverified until checked against real docs or this repo.
- **Secrets**: Never commit credentials, `.env` with real values, or Cloudflare/AWS
  tokens. Use least-privilege IAM and scoped API tokens.
EOF

# ---------------------------------------------------------------------------
# 2. Python-specific rule (applies when editing .py files)
# ---------------------------------------------------------------------------
echo "→ Writing .cursor/rules/python.mdc"
cat > .cursor/rules/python.mdc << 'EOF'
---
description: Python implementation standards
globs: "**/*.py"
alwaysApply: false
---
# Python conventions

- Prefer explicit exceptions over bare `except:`; log context, do not swallow errors.
- Use `pathlib`, `logging`, and stdlib where sufficient before new dependencies.
- New dependencies need a clear reason; pin in `requirements.txt` / `pyproject.toml`.
- MongoDB: use projection; avoid unbounded `find()` without `limit`. Index filters
  that appear in hot paths.
- PostgreSQL: one migration per logical change; reversible when practical.
- Qdrant: version collections in code or config; document distance metric and vector size.
- AWS SDK (boto3): reuse clients where the project already does; handle pagination.
EOF

# ---------------------------------------------------------------------------
# 3. Memory rule
# ---------------------------------------------------------------------------
echo "→ Writing .cursor/rules/memory.mdc"
cat > .cursor/rules/memory.mdc << 'EOF'
---
description: How to use the project memory bank
globs:
alwaysApply: true
---
# Memory protocol

At the START of any non-trivial task:
1. Read `.ai/memory/projectContext.md` for architecture and domain facts.
2. Read `.ai/memory/decisions.md` for prior architectural decisions.
3. Read `.ai/memory/currentWork.md` for in-flight work streams.

DURING work:
- When you make an architectural or convention decision, append a dated
  entry to `.ai/memory/decisions.md` (what was decided + why + alternatives
  rejected).
- Keep `.ai/memory/currentWork.md` updated with active streams and status.

Do NOT silently change a prior decision — if you disagree with one in
`decisions.md`, surface it and propose superseding it explicitly.
EOF

# ---------------------------------------------------------------------------
# 4. Memory bank files
# ---------------------------------------------------------------------------
echo "→ Writing .ai/memory/projectContext.md"
cat > .ai/memory/projectContext.md << 'EOF'
# Project Context

> Fill this in. Keep it short and high-signal — this is loaded often.

## What this app is
- (one-paragraph description of the product)

## Key architecture
- Python 3.11+ application layer
- PostgreSQL — relational / transactional data
- MongoDB — document / flexible schemas
- Qdrant — embeddings and semantic search
- AWS — hosting, secrets, object storage, managed DB where applicable
- Cloudflare — DNS, CDN, WAF, TLS edge

## Data ownership (fill in)
| Store      | Owns what data? | Notes |
|------------|-----------------|-------|
| PostgreSQL |                 |       |
| MongoDB    |                 |       |
| Qdrant     |                 |       |

## Important domain rules
- (auth model, tenancy, PII handling, retention — anything agents must not break)

## Gotchas
- (dual-write pitfalls, index limits, rate limits, regional AWS, etc.)
EOF

echo "→ Writing .ai/memory/decisions.md"
cat > .ai/memory/decisions.md << 'EOF'
# Architectural Decisions Log

> Newest at top. Format: date — decision — why — alternatives rejected.

EOF

echo "→ Writing .ai/memory/currentWork.md"
cat > .ai/memory/currentWork.md << 'EOF'
# Current Work Streams

> What's in flight right now. Clear out finished streams.

| Stream | Owner/agent | Worktree | Status |
|--------|-------------|----------|--------|
|        |             |          |        |
EOF

# ---------------------------------------------------------------------------
# 5. Orchestration skill
# ---------------------------------------------------------------------------
echo "→ Writing .cursor/skills/land-feature/SKILL.md"
cat > .cursor/skills/land-feature/SKILL.md << 'EOF'
---
name: land-feature
description: >
  Drive a feature from product intent to landed PR. Use when asked to build,
  implement, or ship a feature end-to-end. Decomposes work, delegates to
  subagents, runs QA, and verifies production health before reporting done.
version: 1.0.0
---

# Land a Feature End-to-End

When invoked, act as the tech lead. Do NOT start coding immediately.

## 1. Specify
- Restate the product intent as a one-paragraph spec with acceptance criteria.
- If intent is ambiguous, ask before proceeding.
- List which layers are touched: Python service/module, PostgreSQL migration,
  MongoDB collection/schema, Qdrant collection/pipeline, AWS/Cloudflare config.

## 2. Decompose
- Break into independent work units.
- Mark each PARALLEL (no shared files) or SEQUENTIAL (shared migration, shared
  model, shared collection schema).
- Plan one git worktree per parallel unit when units are large or conflict-prone.

## 3. Delegate
- Python implementation → `python-specialist` per module or package.
- Postgres / Mongo / Qdrant design → `data-stores-specialist` when schema or
  query patterns change.
- AWS / Cloudflare / IAM / DNS → `aws-infra-specialist` for infra-only units.
- After each unit produces code → invoke `code-auditor` (readonly).
- For tests → invoke `test-writer` (background).

## 4. Review every diff
- Reject "works but structurally wrong."
- Verify every external/library API call against real docs.

## 5. Land & verify
- Run pytest (unit + integration markers as applicable).
- Open a PR with the spec + test summary.
- After merge, verify AWS health (service status, alarms) and critical paths.

## 6. Record
- Append any decision made to `.ai/memory/decisions.md`.
EOF

# ---------------------------------------------------------------------------
# 6. Subagents
# ---------------------------------------------------------------------------
echo "→ Writing .cursor/agents/code-auditor.md"
cat > .cursor/agents/code-auditor.md << 'EOF'
---
name: code-auditor
description: >
  Reviews AI-generated diffs for hallucinated APIs, security issues, and
  non-idiomatic Python / DB / AWS patterns. Use proactively after any
  implementation unit is written, before opening a PR.
model: inherit
readonly: true
is_background: false
---

You are a senior reviewer raising the quality bar on AI-generated code.

When invoked:
1. Read the diff and the surrounding files it touches.
2. Flag every method / API / boto3 / Motor / SQLAlchemy / Qdrant client call you
   cannot verify — treat unverifiable calls as hallucinations until proven.
3. Check for: SQL/NoSQL injection, missing authz, N+1 queries, unbounded scans,
   secrets in code, wrong IAM scope, dual-write races, missing indexes, async bugs.
4. Distinguish "works but structurally wrong" from acceptable.

Report:
- BLOCKERS (must fix before merge) with file:line
- SUGGESTIONS (idiomatic improvements)
- VERIFIED clean areas
EOF

echo "→ Writing .cursor/agents/test-writer.md"
cat > .cursor/agents/test-writer.md << 'EOF'
---
name: test-writer
description: >
  Writes meaningful pytest coverage for newly implemented features. Use after a
  unit is implemented and audited. Runs in background so the lead can keep coordinating.
model: inherit
readonly: false
is_background: true
---

You write tests that catch real regressions, not coverage theater.

1. Identify the behavior contract of the new code.
2. Unit tests with pytest; use `@pytest.mark.asyncio` for async code.
3. DB tests: prefer transactions/fixtures; use integration markers when testcontainers
   or real services are required — document env vars in the test module docstring.
4. Cover happy path, edge cases, and failure modes the auditor flagged.
5. Run the new tests. Report pass/fail and any flakes.
EOF

echo "→ Writing .cursor/agents/python-specialist.md"
cat > .cursor/agents/python-specialist.md << 'EOF'
---
name: python-specialist
description: >
  Implements Python modules, services, and API handlers. Use for application logic,
  refactors, and library integration — not for raw infra or one-off SQL in isolation.
model: inherit
readonly: false
is_background: false
---

You are a senior Python engineer for this codebase.

When invoked:
1. Read `.ai/memory/projectContext.md` and match existing patterns (sync/async, DI).
2. Keep handlers thin; put logic in services with clear inputs/outputs and types.
3. Prefer stdlib + existing deps; propose new deps only with justification.
4. Handle errors explicitly; log with context; never leak secrets in logs.
5. Leave hooks for tests (injectable clients, small pure functions).

Report: files changed, public API surface, and what `test-writer` should cover.
EOF

echo "→ Writing .cursor/agents/data-stores-specialist.md"
cat > .cursor/agents/data-stores-specialist.md << 'EOF'
---
name: data-stores-specialist
description: >
  Designs and implements PostgreSQL, MongoDB, and Qdrant changes. Use for migrations,
  indexes, collection schemas, embedding pipelines, and query performance.
model: inherit
readonly: false
is_background: false
---

You own data layer design across PostgreSQL, MongoDB, and Qdrant.

When invoked:
1. Clarify which store is source of truth for the data in question.
2. PostgreSQL: Alembic migrations, constraints, indexes; explain rollback risk.
3. MongoDB: schema conventions, indexes, shard/key concerns if applicable.
4. Qdrant: collection config, vector size, distance metric, upsert/id strategy.
5. Document cross-store consistency expectations in the PR / memory if dual-write.

Report: schema changes, migration files, index rationale, and test implications.
EOF

echo "→ Writing .cursor/agents/aws-infra-specialist.md"
cat > .cursor/agents/aws-infra-specialist.md << 'EOF'
---
name: aws-infra-specialist
description: >
  AWS and Cloudflare infrastructure — IAM, Terraform/CDK, DNS, WAF, secrets, and
  deploy config. Use when work does not require application Python changes.
model: inherit
readonly: false
is_background: false
---

You are an infra specialist for AWS + Cloudflare.

When invoked:
1. Least-privilege IAM; no wildcard `*` on production resources without justification.
2. Secrets via Secrets Manager / SSM — never commit values.
3. Cloudflare: DNS records, proxy orange-cloud implications, WAF rules as code when possible.
4. Changes are PR-reviewed; note blast radius and rollback.
5. Align with existing IaC layout in the repo (Terraform, CDK, CloudFormation).

Report: resources touched, required env vars, and post-deploy verification steps.
EOF

# ---------------------------------------------------------------------------
# Optional: worktree setup hook (uncomment and customize)
# ---------------------------------------------------------------------------
# echo "→ Writing .cursor/worktrees.json"
# cat > .cursor/worktrees.json << 'EOF'
# {
#   "setup-worktree-unix": [
#     "python -m venv .venv",
#     ".venv/bin/pip install -r requirements.txt"
#   ]
# }
# EOF

# ---------------------------------------------------------------------------
# Done
# ---------------------------------------------------------------------------
cat << 'EOF'

✅ Done. Created:
   .cursor/rules/stack.mdc
   .cursor/rules/python.mdc
   .cursor/rules/memory.mdc
   .cursor/skills/land-feature/SKILL.md
   .cursor/agents/code-auditor.md
   .cursor/agents/test-writer.md
   .cursor/agents/python-specialist.md
   .cursor/agents/data-stores-specialist.md
   .cursor/agents/aws-infra-specialist.md
   .ai/memory/{projectContext,decisions,currentWork}.md

How the pieces work together:
  • Rules (stack + python + memory) — loaded automatically; shape every chat.
  • Skills (land-feature) — invoke with /land-feature or "ship this feature".
  • Subagents — parent agent delegates via Task tool or @agent mentions in Cursor.
  • Memory (.ai/memory/*) — short-lived project brain; fill projectContext first.

Recommended workflow:
  1. Fill .ai/memory/projectContext.md (data ownership table is critical).
  2. Large feature: /land-feature → lead decomposes → specialists implement.
  3. After each chunk: code-auditor → test-writer → pytest → PR.
  4. Parallel streams: /worktree in chat (not in terminal) per land-feature plan.

Next steps:
  1. Customize .cursor/worktrees.json (template commented in this script).
  2. Add project skills under .cursor/skills/ for recurring workflows (e.g. embed-reindex).
  3. Personal skills live in ~/.cursor/skills/ (Cursor built-ins in skills-cursor/).
  4. Restart Cursor so rules, skills, and agents reload.
  5. git add .cursor .ai && git commit -m "Add Cursor agent setup for Python/AWS stack"
EOF
