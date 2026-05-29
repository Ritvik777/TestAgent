# Architectural Decisions Log

> Newest at top. Format: date — decision — why — alternatives rejected.

2026-05-29 — Consolidated overlapping agents/skills to a single build-product pipeline — Removed `code-auditor` (→ `code-reviewer`), `test-writer` (→ `test-engineer`), `python-specialist` (→ `implementer`), and the `land-feature` skill (→ `build-product`); kept `data-stores-specialist` and `aws-infra-specialist` as distinct domain specialists wired into the IMPLEMENT stage — Rejected keeping duplicates (ambiguous delegation, drift risk).

2026-05-29 — Cursor agent scaffold targets Python + MongoDB + PostgreSQL + Qdrant on AWS/Cloudflare — Replaced Rails/GraphQL/React/K8s template from initial `setup-cursor.sh`; subagents are `python-specialist`, `data-stores-specialist`, `aws-infra-specialist` — Rejected keeping `graphql-specialist` (not in stack).

