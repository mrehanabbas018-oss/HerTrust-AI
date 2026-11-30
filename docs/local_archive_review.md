# Local archive TOC review — 13 November 2026

Read only W:\HerTrustRecovery\backup-contents.txt. No restore, SQL connection, migration, cleanup or hosted access occurred. Local endpoint 127.0.0.1:55432 is owner-reported; database name, current contents, listener restrictions and role were not independently checked in this step.

## Observed coverage

Archive: 393 TOC entries, source PostgreSQL 17.11, pg_dump 18.7, custom format 1.16, gzip. TOC entries identify objects, not their data row counts or complete dependencies.

Public TABLE / TABLE DATA entries:

- sellers: 358 / 4340
- expenses: 359 / 4341
- delivery_records: 363 / 4345
- ai_marketing_usage: 362 / 4344

Public function claim_ai_marketing_request(): 418. Four public PKs, four public FKs, delivery seller index, ROW SECURITY entries for all four tables, and 11 policies for sellers/expenses/delivery are present. No AI-usage policy appears in the TOC; this may be intentional access through a privileged backend/RPC. Do not grant client access to compensate without reviewing source security. New business tables/RPCs are absent as expected for a pre-migration backup.

Auth includes users and identities, their data, enums, uid/jwt/email/role functions, MFA/WebAuthn/SSO/OAuth/SCIM structures, audit data, migration bookkeeping, session/refresh/one-time tokens and indexes/FKs/RLS. Presence of TABLE DATA entries does not establish that a table is nonempty. Sensitive token-bearing tables should be excluded from the initial selective recovery scope.

Storage includes buckets, objects, multipart upload records, vector/analytics buckets, lifecycle tables, database migration bookkeeping, helper/protection functions, triggers, indexes/FKs and RLS. No Storage service or file bytes are contained in these SQL metadata entries.

## Dependencies and conflicts

- Original owners include postgres, pg_database_owner, supabase_admin, supabase_auth_admin and supabase_storage_admin. A plain local cluster does not automatically have the platform roles. Policies also depend on authenticated (and potentially anon/service_role); confirm exact roles from extracted schema. Restore owners must be mapped or reproduced as restricted local NOLOGIN roles; role simulation must never use a superuser/BYPASSRLS account to claim seller isolation.
- sellers/delivery/AI usage have Auth-related FKs; expenses references sellers. Review exact FK definitions before ordering Auth users → sellers → dependent public records. Identities needs auth.users. Public policies require a valid auth.uid() implementation.
- Supabase Auth helpers can use PostgreSQL request JWT settings; inspect archived definitions first. Prefer compatible authentic definitions; if a fixture replaces one, record the difference and do not claim real JWT/login verification.
- claim_ai_marketing_request() may depend on auth settings, usage limits and AI-usage table structure. Review its body privately before restore. Do not invoke it during data verification because it may write data; no Gemini calls are part of this rehearsal.
- Storage helpers may depend on extensions, custom settings or other objects outside selected schemas. Restoring all Storage/Auth entries blindly can fail or produce incomplete service semantics. Initial scope: compatible auth.users/identities definitions/data and public recovery. Additional Auth/Storage scope must be explicitly reviewed.
- public schema already exists in a new local database; exclude its CREATE/COMMENT/owner changes rather than dropping it. Stop if target application tables already exist. Do not use --clean/--create or ignore errors.
- No ACL or DEFAULT ACL entries appear in the supplied TOC. Grants are therefore not demonstrated as backed up. Compare schema extraction; reconstruct reviewed original effective grants from reference_schema_metadata.json for the three original public tables. AI table/function grants and actual owner/security settings need separate metadata evidence if absent from archive. Do not mark privilege recovery complete until that gap is resolved.
- Plain PostgreSQL will not validate GoTrue login, PostgREST, Storage API/file recovery, Edge Functions or project Secrets. No platform keys/passwords should be imported as compatibility fixtures.

## Selective plan (not executed)

1. Extract schema only to encrypted W:, then inspect privately for dependencies, owners, security-definer settings, roles and external side effects. No row data need be extracted. Preserve original archive/hash.
2. Confirm the local-only target database name, owner, current objects, server version and loopback binding through separately approved read-only checks. Never assume an empty database from the endpoint alone.
3. Prepare explicit TOC allowlists for compatible Auth users/identities and required enums/helpers plus all four public tables, their data, constraints/indexes/RLS/policies and reviewed AI function. Include needed dependent definitions; defer Auth session/token/managed migration data and Storage until reviewed. Avoid arbitrary table-only filters that silently omit dependencies.
4. Prepare separately reviewed local compatibility-role/namespace/helper/grant SQL. No role creation or other setup is currently executed. Using --no-owner for restore changes ownership fidelity; if selected, record it and re-establish/test reviewed ownership and grants deliberately. Do not use --no-acl as evidence of privilege preservation.
5. After explicit approval, execute setup and selective transactional restore with stop-on-error and explicit local host/port/database. No business migration or staging fixtures. Keep all logs inside W: without copied records/passwords.
6. Verify recovered counts: sellers 2, expenses 1, delivery_records 2. Determine ai_marketing_usage count from the restored snapshot (not guessed). Verify Auth users/identities linkage, zero orphan public references, constraints validated, column/default/index parity, RLS flags and policy definitions. Check private value/UUID integrity beyond counts and test non-owner seller isolation using approved temporary test transactions that roll back. No hosted reads are needed for this phase.

## Next exact step — schema extraction only

Owner may run the following in normal PowerShell. It makes a NEW local file in encrypted W:, does not connect to any database, and does not execute the schema. Stop if the file already exists. The schema may contain sensitive function definitions; do not paste it wholesale into chat.

```powershell
$archive = 'V:\HerTrustDevBackup\HerTrust-AI-Dev-20261113-161731.dump'
$schema = 'W:\HerTrustRecovery\backup-schema-review.sql'
$restore = 'C:\Users\Muhammad Rehan\AppData\Local\Programs\PostgreSQL\Server18Portable\pgsql\bin\pg_restore.exe'
if (!(Test-Path -LiteralPath $archive)) { throw 'Mount the original backup vault privately first; stop if unavailable' }
if (!(Test-Path -LiteralPath 'W:\HerTrustRecovery')) { throw 'Recovery vault is not ready' }
if (Test-Path -LiteralPath $schema) { throw 'Review file exists; do not overwrite' }
& $restore --schema-only --file=$schema $archive
if ($LASTEXITCODE -ne 0) { throw 'Schema extraction failed; stop' }
Get-Item -LiteralPath $schema | Select-Object Length
```

Report only that extraction succeeded. Subsequent local schema review and TOC preparation must precede any restore approval. Nothing has yet demonstrated successful recovery.

## Extracted schema review � completed locally, 13 November 2026

Actual file found: W:\HerTrustRecovery\backup-schema-review.sql (192725 bytes). The backslash before .sql in the message was formatting; no alternate path was assumed. Schema definitions were inspected locally; no row data, secrets or passwords were copied into repository files. No SQL or restore was executed.

Confirmed public definitions: sellers (7 columns); expenses (6 columns, amount>0, CURRENT_DATE); delivery_records (10 columns, completed_steps/created_at NOT NULL); ai_marketing_usage (user_id,used_on,request_count with 0..10 check, composite PK). Three public FKs point to auth.users; expenses points to public.sellers. All four public tables have RLS enabled. Eleven seller/expense/delivery policies use authenticated and auth.uid(); no AI-usage policy and no GRANT/REVOKE/DEFAULT PRIVILEGES statements are present in extracted schema.

Auth uid/jwt helpers are invoker functions reading PostgreSQL request JWT settings, not network services. The AI function is SECURITY DEFINER and depends on auth.uid and public.ai_marketing_usage; it writes usage state, with no detected external HTTP invocation. Do not invoke it in the recovery verification. Selected auth.users and auth.identities use standard PostgreSQL types/generated columns and core gen_random_uuid, with no detected extra extension dependency. Auth enums apply to other Auth objects excluded from initial scope. Storage functions/triggers/lifecycle operations require broader service/settings review and are excluded.

Prepared, NOT executed:
- supabase/recovery/application_auth_subset.list: 60 archived entries selecting auth schema, four archived Auth helpers, users/identities definitions/data/constraints/indexes/RLS, and all public application definitions/data/constraints/indexes/policies/RLS plus AI function. Excludes public schema CREATE, Storage, sessions/tokens, managed migration state and comments. Inspect list against archive before execution; pg_restore -L does not automatically include omitted dependencies.
- supabase/recovery/compatibility_roles_review.sql: local-loopback/port guarded NOLOGIN nonprivileged anon/authenticated/service_role roles. Existing role collisions abort. No platform-admin roles are required if approved restore uses --no-owner. That ownership mapping intentionally differs from source.
- supabase/recovery/post_restore_grants_review.sql: reconstructs three original tables' known grants from reference metadata, protects Auth data and denies AI function client execution while its original grants remain unknown. Source service_role BYPASSRLS is deliberately not simulated. This is restricted local compatibility, not exact platform-role recovery.

Suggested future restore options (not an execution command/approval): explicit local host 127.0.0.1/port 55432, confirmed NEW empty target database, --use-list for prepared allowlist, --no-owner, --exit-on-error, --single-transaction, password prompt. No --clean, --create, --disable-triggers or ignoring errors. Before any SQL, verify actual local database name, role, version and application/auth objects absent. If current database is not empty, stop rather than deleting objects.

Verification after an approved restore: counts sellers=2/expenses=1/delivery_records=2; report AI/Auth counts without guessing; validated PK/FK/checks and zero orphan UUID relationships; metadata/index/RLS parity; 11 exact policies; effective reconstructed grants; nonowner/non-BYPASSRLS seller role tests using transaction-local settings. Compare private values as well as counts without printing them. No login/Storage/Gemini service-recovery claim is justified by standalone PostgreSQL.

Next exact step: on the existing local psql connection, owner may run the following READ-ONLY query and provide its output (no password/connection string). No schema setup/restore is authorized by this step:

```sql
select current_database() as target_database, current_user as inspection_role,
       inet_server_addr() as server_address, inet_server_port() as server_port,
       current_setting('server_version') as server_version,
       to_regclass('public.sellers') as existing_sellers,
       to_regclass('public.expenses') as existing_expenses,
       to_regclass('public.delivery_records') as existing_deliveries,
       to_regclass('public.ai_marketing_usage') as existing_ai_usage,
       to_regclass('auth.users') as existing_auth_users,
       to_regclass('auth.identities') as existing_auth_identities;
```

Require 127.0.0.1:55432 and all six object results null before preparing final approved setup/restore commands. The database name must be a dedicated recovery target; if it is postgres, do not assume it is disposable�review the intended dedicated database creation separately. Keep the encrypted source and recovery vaults mounted only as needed; do not dismount while a local server uses W:.
