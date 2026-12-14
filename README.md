# AfroLinkJP v0.36 — Integration & Reliability

Current release: **RELEASE-v0.36.md**. Private staging candidate. No new SQL for a working v0.35 installation.

---

# AfroLinkJP v0.34 — Independent feed recommendations

Current release: **RELEASE-v0.34.md**. No new SQL migration for a working v0.33 installation. Private test build; read release notes before deployment.

---

# AfroLinkJP v0.32 — Live Video Experience

Current release: **RELEASE-v0.32.md**. No new SQL migration for a working v0.31 installation. Private test build; read release notes before deployment.

---

# AfroLinkJP v0.31 — Social Experience

Current release: **RELEASE-v0.31.md**. No new SQL migration for a working v0.30 installation. Read the release notes before testing or deploying.

---

# AfroLinkJP v0.21 — Creative Studio & Dating Spaces

Current release: see RELEASE-v0.21.md. Apply `supabase/v0.21-media-dating.sql` after the v0.17 migration and before deploying.

# AfroLinkJP v0.20 — Account menu & logout

Current release: see RELEASE-v0.20.md.

AfroLinkJP v0.18 — Auth Flow & Welcome UI

# AfroLinkJP v0.17 — Trust & Administration

Start with **RELEASE-v0.17.md**. Incremental upgrade from v0.16 Signature UI.
- Existing Supabase project: back up first, apply `supabase/v0.17-trust-admin.sql` after v0.15/v0.16 setup.
- Administration: `admin.html`, role bootstrap via `supabase/BOOTSTRAP-ADMIN-v0.17.sql`, MFA required.
- Email templates: `supabase/email-templates/` (configure custom SMTP and redirect URLs).
- Local testing: extract ZIP and use `START-AFROLINKJP.bat`.
- QA: `QA-RESULTS-v0.17-*.json`; simulated browser results only, live backend pending.
