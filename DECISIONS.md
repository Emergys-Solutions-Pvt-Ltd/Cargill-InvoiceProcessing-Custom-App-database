# Decisions — Cargill-InvoiceProcessing-Custom-App-database

Decisions that affect only this repo. Cross-repo decisions: `../DECISIONS.md`.
Newest on top. Never delete; mark replaced ones `Superseded by D-DB-xxx`.

## Template
```markdown
### D-DB-000 — YYYY-MM-DD — Short title
- Decided by: user | inferred from code (confirm)
- Decision:
- Why:
- Rejected alternatives:
```

---

### D-DB-009 — 2026-12-11 — Sync cancellation and profile default follow the starting status
- Decided by: user, in the O2 chat ("Starting status"), requests H-BE-DB-002 / O2; extends D-DB-007
- Decision: an empty / missing `cancellation_rule.onlyWhenStatusIn` means the application's starting status (was `Pending`).
  A profile saved without `default_status` stores the starting status. Stored rules `["Pending"]` are rewritten to `[]` by
  `migrations/cancel_rule_starting_status.sql` (audited in `integration_audit_log`). `Pending` remains only for an app
  without a starting status.
- Why: new invoices start in the starting status; a rule naming `Pending` would never cancel anything.

### D-DB-008 — 2026-12-11 — Exception to D-DB-006: ROSPBU Super User reopen
- Decided by: user, in the O2 chat ("Follow the rules"), from rules R0146 / R0152 / R0153 (brief H-OR-DB-003)
- Decision: a transition flag `reopens_closed` lets a rule start from a closed status. Only two rules carry it: ROSPBU Super User
  Rejected -> Pending VIP and Completed -> Pending VIP (all record types). The move hands the invoice to Pending VIP's default team
  (ROSPBU VIP Team). Every other move out of a closed status stays CA400; the admin save refuses an active rule out of a closed status
  unless it carries the flag, and refuses the flag on a rule whose from-status is not closed.
- Why: the extracted rules give the Super User exactly this reopen; data-driven, not a hard-coded role check.
- Rejected alternatives: a role flag (would open every closed status to the role); hard-coding ROSPBU in the engine.

### D-DB-007 — 2026-12-11 — Integration sync creates invoices in the starting status
- Decided by: user, in the O2 chat ("Use starting status"), brief H-OR-DB-002
- Decision: `<app>.usp_sync_invoice_apply` creates a new invoice in the application's initial workflow state
  (`app.ufn_workflow_initial_status`). The profile's `default_status` is used only by an application without initial states.
- Why: every invoice enters the workflow at its start; a profile cannot bypass it.
- Rejected alternatives: keep the profile's `default_status` (default `Pending`, not a workflow state of GP / SJO / ROSPBU).

### D-DB-006 — 2026-12-11 — Closed statuses are final
- Decided by: user, in the O2 chat ("Yes, final"), brief H-OR-DB-002
- Decision: closed = `app.workflow_states.is_closed` (GP Converted / Payed / Rejected; ROSPBU Completed / Rejected / Rechazado / Payed;
  SJO Completed / Rejected). No options and no move out of a closed status (CA400); a comment that keeps the status is still allowed.
  The admin transition save refuses an active rule whose from-status is closed.
- Why: a finished invoice must not re-open by a rule or a fallback row.

### D-DB-005 — 2026-12-11 — ROSPBU "any user -> Indexing" only for the owning team
- Decided by: user, in the O2 chat ("Limit to team roles"), brief H-OR-DB-002
- Decision: the ANY_USER fallback row is deactivated; each ROSPBU team role (Indexing, Requisition, VIP, Exception) gets a fallback
  row to Indexing limited to invoices its team owns. A user with no role on the invoice (e.g. VIP member, invoice owned by Indexing) gets no option.
- Why: the ANY_USER row let any user, including a VIP-only user, move any ROSPBU invoice to Indexing (security).
- Rejected alternatives: a fallback for every team role on every invoice (would give the VIP user the same option).

### D-DB-004 — 2026-12-11 — A user may be in several teams of one application
- Decided by: user, in the O2 chat ("Allow several"), brief H-OR-DB-002
- Decision: `app.app_team_members` unique is (module, team, e-mail), was (module, e-mail). One row per team link.
  `usp_team_member_add` refuses only the same team twice (CA409). Roles are not stored per user: a member holds the
  TEAM / SUPER_USER roles of its teams. `usp_app_member_list` lists links with team and roles.
- Why: the workflow engine already supports several roles per user; real users work in more than one queue.

### D-DB-003 — existing — Per-app invoice SQL is generated
- Decided by: inferred from code (confirm)
- Decision: the per-app invoice objects are generated from `postgres/tools/templates/**/*.sql.tpl` into `postgres/latam_v3/**` and `postgres/seed/`; never edited by hand.

### D-DB-002 — existing — Table changes only through UPGRADES sections
- Decided by: inferred from README (confirm)
- Decision: no migration tool; table changes are guarded, idempotent statements appended to `-- ---- UPGRADES ----`.
  `deploy_schema.sql` must run twice cleanly.

### D-DB-001 — existing — Schema `app_auth`, never `auth`
- Decided by: inferred from README (confirm)
- Why: Supabase reserves `auth`.
