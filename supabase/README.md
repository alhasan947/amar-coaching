# Supabase Database Migrations & Security Setup

This directory contains the version-controlled PostgreSQL migrations for `YOUR_COACHING_NAME`.

## Migration Files (Apply in Order)

1. `migrations/202612050001_initial_schema.sql`
   - Creates `private.auth_identities` (non-exposed schema for Student ID / Admin login mapping).
   - Creates `batches`, `profiles`, `student_monthly_fees`, `payments`, `notices`, and `app_settings`.
   - Adds constraints and triggers:
     - Single Admin enforcement (`idx_profiles_single_admin`).
     - Case-insensitive unique `student_id`.
     - Maximum 10 batches (`enforce_max_batches`).
     - Batch capacity lock & floor checks (`enforce_student_batch_capacity`, `enforce_batch_capacity_floor`).
     - Profile column guard preventing non-admin escalation (`guard_profile_columns`).
     - Historical fee snapshot immutability (`guard_historical_fee_snapshot`).
     - Original payment timestamp preservation (`guard_payment_immutability`).
     - Atomic 10-notice retention deleting oldest unpinned first (`enforce_notice_retention`).

2. `migrations/202612050002_rls_policies.sql`
   - Creates `is_active_admin()` and `is_active_student()` reading `public.profiles` directly.
   - Enables RLS on every table (including `private.auth_identities`).
   - Tightens base table `GRANT`/`REVOKE` permissions.
   - Applies strict Admin-all / Student-own-read-only RLS policies.

3. `migrations/202612050003_views_and_rpcs.sql`
   - Creates `v_student_monthly_fee_summary` (`security_invoker = true`).
   - Creates transactional RPCs:
     - `ensure_student_monthly_fees`
     - `update_batch_safe`
     - `transfer_student_batch`
     - `record_student_payment`
     - `get_admin_dashboard_stats`
     - `get_student_fee_overview`

## How to Apply Migrations

### Option A: Supabase CLI (Recommended)

1. Install Supabase CLI and link your free-tier project:
   ```bash
   npx supabase login
   npx supabase link --project-ref <your-project-ref>
   ```
2. Push migrations to your remote Supabase database:
   ```bash
   npx supabase db push
   ```

### Option B: Supabase Dashboard SQL Editor

1. Open your Supabase project dashboard → **SQL Editor**.
2. Run each file in exact order (`202612050001_initial_schema.sql`, then `202612050002_rls_policies.sql`, then `202612050003_views_and_rpcs.sql`).

## Security & Privilege Escalation Checklist

- **No client-supplied role trust:** `is_active_admin()` and `is_active_student()` ignore `user_metadata` and query `public.profiles` by `auth.uid()`.
- **Blocked students locked out:** Every student policy and helper requires `is_blocked = false`.
- **No self-escalation:** Students have `UPDATE` on `public.profiles`, but `guard_profile_columns` rejects changes to `role`, `student_id`, `batch_id`, `enrolled_month`, and `is_blocked`.
- **Non-exposed auth mapping:** `private.auth_identities` is outside the `public` schema and has zero `anon`/`authenticated` grants or policies.
- **View isolation:** `v_student_monthly_fee_summary` uses `security_invoker = true` so callers only see rows permitted by their own RLS policies.
- **RPC authorization:** All `SECURITY DEFINER` RPCs set `SET search_path = ''`, revoke `PUBLIC` execute, and explicitly verify `is_active_admin()` (or own-student `auth.uid()`).

> **Note:** Admin account bootstrap and login integration will be implemented in **Phase 3 (Authentication & Route Protection)**. Never commit real passwords or `SUPABASE_SERVICE_ROLE_KEY` to Git.
