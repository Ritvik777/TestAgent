# Architectural Decisions Log

> Newest at top. Format: date — decision — why — alternatives rejected.

2026-05-29 — Cursor agent scaffold targets Python + MongoDB + PostgreSQL + Qdrant on AWS/Cloudflare — Replaced Rails/GraphQL/React/K8s template from initial `setup-cursor.sh`; subagents are `python-specialist`, `data-stores-specialist`, `aws-infra-specialist` — Rejected keeping `graphql-specialist` (not in stack).

