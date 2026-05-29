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
