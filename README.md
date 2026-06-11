# cursed-cobol — COBOL-as-a-Service

A web "application" whose entire backend is a **COBOL program from the
disco-adjacent era of computing (designed 1959)**, compiled with GnuCOBOL and
serving HTTP one forked process per connection via `socat`.

Purpose: stress-test Limelite Deploy's claim that `runtime: docker` can ship
*anything* with a Dockerfile.

```
GET /            → green-phosphor HTML shrine to COBOL
GET /api/health  → {"status":"ok","language":"COBOL","born":1959,...}
```

Stack: `GnuCOBOL → socat → Docker → ECR → EC2 → nginx → Let's Encrypt`

This branch lives as an orphan branch on the receipt-vault test repo because
the sandbox can push git but cannot reach the GitHub API to create new repos.
