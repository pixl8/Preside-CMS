---
name: Login providers control
overview: Replace the allowed login providers textarea with a checkbox list of configured admin login providers, defaulting new users to Preside when enabled, storing none when empty, and adding a setting that hides Preside on add/edit except for the system user. No DB migrations. Update and add related unit/Cypress coverage.
todos:
  - id: form-control
    content: Add adminLoginProvidersPicker form control (handler + view + i18n)
    status: completed
  - id: wire-forms
    content: Wire add/edit user forms + empty→none normalise in UserManager
    status: completed
  - id: restrict-setting
    content: Add admin-login-security setting to hide preside except system user
    status: completed
  - id: tests
    content: Update Cypress helper/specs; add unit tests for control/restrict/normalise
    status: in_progress
  - id: docs-plan
    content: Save plan under docs/ai/plans when executing (Preside-CMS/docs if present)
    status: pending
isProject: false
---

# Admin login providers checkbox control

## Scope note

Local / feature-branch work only. **No DB migrations**, no data backfill. Storage stays `security_user.allowed_login_providers` (varchar list / `none` / blank legacy). Blank rows keep working at login time (`isLoginProviderAllowedForUser` already treats blank as unrestricted); the new UI never writes blank — empty submit → `none`.

## Decisions locked in

- **Empty selection** stores `none` (no interactive login).
- **Restrict setting (B)**: when enabled and at least one non-`preside` admin login provider is configured, omit the Preside checkbox on **add** and on **edit** for every user except the system user (`LoginService.getSystemUserId()`). Those users can only get SSO provider id(s) or `none`.

## Approach

```mermaid
flowchart TD
  providers[AdminLoginProviderService.listProviders] --> control[adminLoginProvidersPicker]
  setting[restrict_preside_login_to_system_user] --> control
  control -->|checked IDs| list[comma-separated list]
  control -->|none checked| noneVal[none]
  addForm[admin.add default] --> presideDefault[preside if enabled and not restricted]
```

### 1. Form control

Add `adminLoginProvidersPicker` (handler + view), modelled on [WebsitePermissionsPicker](system/handlers/formcontrols/WebsitePermissionsPicker.cfc) / [checkboxList](system/views/formcontrols/checkboxList/index.cfm):

- Inject `adminLoginProviderService` and `loginService`.
- Options from `listProviders()`; labels via `admin.loginProviders.{id}.title` with fallback to the id. Core i18n for `preside`.
- Checkboxes share the field name; values are provider ids.
- Display: stored `none` or blank → no boxes checked (next save can make blank explicit as `none`).
- When restrict setting applies and context is add (or edit of non-system user), filter `preside` out of options.

### 2. Wire forms + persist normalise

- [admin.add.xml](system/forms/preside-objects/security_user/admin.add.xml) / [admin.edit.xml](system/forms/preside-objects/security_user/admin.edit.xml): `control="adminLoginProvidersPicker"`.
- Add form default: `preside` when that provider is enabled **and** restrict setting does not apply; otherwise first available non-preside provider, or no default → `none` on save.
- Update help text in [security_user.properties](system/i18n/preside-objects/security_user.properties) (no more “comma-separated”).
- In [UserManager.cfc](system/handlers/admin/UserManager.cfc) `addUserAction` / `editUserAction`: if `allowed_login_providers` is missing/empty after form submit, set `none` before insert/update. Optionally strip `preside` server-side when restrict applies and target is not system user (defence in depth).

### 3. Setting

- Add `restrict_preside_login_to_system_user` (yesNoSwitch, default false) to [admin-login-security.xml](system/forms/system-config/admin-login-security.xml) under a small “Login providers” fieldset/tab, plus i18n in [admin-login-security.properties](system/i18n/system-config/admin-login-security.properties).
- Effective only when `adminLoginProviders` contains at least one id other than `preside`.

### 4. Tests (required)

**Update existing**

- [adminLoginSecurity.js](tests/e2e/tests/cypress/support/adminLoginSecurity.js) `createAdminQaUserViaUi`: stop typing into a textarea. For `allowedLoginProviders`:
  - `"none"` → leave all provider checkboxes unchecked (or uncheck any defaulted `preside`).
  - comma/list values → check matching `input[name=allowed_login_providers][value=…]` (use `force: true`).
- [adminLoginMethods.cy.js](tests/e2e/tests/cypress/e2e/security/adminLoginMethods.cy.js): keep CP-108/110 behaviour; ensure helper still creates `none` / SSO-only users correctly. If specs use a fake provider id like `sso` that is not in `adminLoginProviders`, either register a stub provider in the test harness Config or check a real configured non-preside id; prefer stubbing/appending a test provider id in e2e Config if needed so the checkbox exists.

**Add unit coverage**

- Form-control / helper logic (new TestBox specs or extend [AdminLoginProviderServiceTest](tests/unit/api/admin/AdminLoginProviderServiceTest.cfc)):
  - Option list from configured providers + labels.
  - Restrict setting hides `preside` unless editing system user id.
  - Empty selection normalises to `none` (test the UserManager helper or extracted pure function).
- Keep [LoginServiceTest](tests/unit/api/admin/LoginServiceTest.cfc) auth semantics as-is (`none` / list / blank).

**Add Cypress (or extend methods suite)**

- Add user: with Preside enabled and restrict off → `preside` checked by default; save → stored allow-list includes `preside`.
- Uncheck all → user behaves as no-login (`none`).
- With restrict on + a non-preside provider present: add-user form has no Preside checkbox; edit of non-system user has no Preside checkbox; edit of system user still shows it.

### 5. Docs on execute

Per application-documentation skill: when implementing, save this plan under the repo’s `docs/ai/plans/` if that tree exists (or create a short note). No product migration docs.

## Key files

- New: `system/handlers/formcontrols/AdminLoginProvidersPicker.cfc`, `system/views/formcontrols/adminLoginProvidersPicker/index.cfm`
- Forms/i18n: user add/edit XML, `security_user.properties`, `admin-login-security` XML + properties, `admin.loginProviders.*.properties` (or cms keys)
- [UserManager.cfc](system/handlers/admin/UserManager.cfc)
- Tests under `tests/e2e/...` and `tests/unit/...`
