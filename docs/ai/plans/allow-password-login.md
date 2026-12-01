---
name: Allow password login
overview: Boolean allow_password_login on security_user. SSO is always allowed; no-login/pseudo-users deferred.
todos:
  - id: tt-stories
    content: Rewrite/skip TestTrek CP-108–111 (and soften CP-106/107/121 wording)
    status: completed
  - id: auto-tests
    content: Update Cypress helpers/specs and LoginService/provider unit tests for boolean flag
    status: completed
  - id: impl-boolean
    content: Add allow_password_login; simplify services/UI/settings
    status: completed
  - id: docs-note
    content: Update docs/ai/plans note for the simplification
    status: completed
isProject: false
---

# allow_password_login

Supersedes [login-providers-checkbox-control.md](login-providers-checkbox-control.md). Feature-branch only — no legacy allow-list column or data migration.

## Model

- `security_user.allow_password_login` (`boolean`, default `true`) gates Preside password login only.
- SSO / other admin login providers are always allowed.
- Setting `restrict_preside_login_to_system_user`: when enabled and a non-preside provider exists, new users default to password login off; only the system user can enable password login in the UI.

## UI

- Add/edit user forms use `yesNoSwitch` for `allow_password_login`.
- Restricted merge forms hide the field on add and on edit for non-system users.

## Follow-up

- Separate story for no-login / pseudo users (former CP-110).
