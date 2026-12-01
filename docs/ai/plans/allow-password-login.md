---
name: Allow password login
overview: Replace the allowed_login_providers allow-list with a boolean allow_password_login on security_user. SSO is always allowed; no-login/pseudo-users deferred.
todos:
  - id: tt-stories
    content: Rewrite/skip TestTrek CP-108–111 (and soften CP-106/107/121 wording)
    status: completed
  - id: auto-tests
    content: Update Cypress helpers/specs and LoginService/provider unit tests for boolean flag
    status: completed
  - id: impl-boolean
    content: Replace allow-list with allow_password_login; simplify services/UI/settings
    status: completed
  - id: impl-migration
    content: Replace migration to map legacy providers → allow_password_login
    status: completed
  - id: docs-note
    content: Update docs/ai/plans note for the simplification
    status: completed
isProject: false
---

# Simplify to allow_password_login

Supersedes [login-providers-checkbox-control.md](login-providers-checkbox-control.md).

## Model

- `security_user.allow_password_login` (`boolean`, default `true`) gates Preside password login only.
- SSO / other admin login providers are always allowed.
- Legacy `allowed_login_providers` remains on the object (hidden) so the dbmigration can map values before a later cleanup drops the column.
- Setting `restrict_preside_login_to_system_user`: when enabled and a non-preside provider exists, new users default to password login off; only the system user can enable password login in the UI.

## Migration map

- blank / contains `preside` → `allow_password_login=true`
- `none` or list without `preside` → `false`

## UI

- Add/edit user forms use `yesNoSwitch` for `allow_password_login`.
- Restricted merge forms hide the field on add and on edit for non-system users.
- `adminLoginProvidersPicker` removed.

## Follow-up

- Drop `allowed_login_providers` from `security_user` after the migration has run on all environments.
- Separate story for no-login / pseudo users (former CP-110).
