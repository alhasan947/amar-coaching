-- Phase 2 / Migration 2: Row Level Security (RLS) & Role Verification Functions
-- Security principle: Never trust client-supplied role claims or user_metadata.
-- All authorization checks resolve against public.profiles using auth.uid().

-- 1. Trusted Role Helper Functions
CREATE OR REPLACE FUNCTION public.is_active_admin()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE id = auth.uid()
      AND role = 'admin'
      AND is_blocked = false
  );
$$;

CREATE OR REPLACE FUNCTION public.is_active_student()
RETURNS BOOLEAN
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = ''
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.profiles
    WHERE id = auth.uid()
      AND role = 'student'
      AND is_blocked = false
  );
$$;

REVOKE ALL ON FUNCTION public.is_active_admin() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_active_admin() TO authenticated;

REVOKE ALL ON FUNCTION public.is_active_student() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_active_student() TO authenticated;

-- 2. Enable RLS on Every Table
ALTER TABLE private.auth_identities ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.batches ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.student_monthly_fees ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.app_settings ENABLE ROW LEVEL SECURITY;

-- 3. Tighten Base Table Privileges (Defense in Depth alongside RLS)
REVOKE ALL ON public.batches FROM PUBLIC, anon;
REVOKE ALL ON public.profiles FROM PUBLIC, anon;
REVOKE ALL ON public.student_monthly_fees FROM PUBLIC, anon;
REVOKE ALL ON public.payments FROM PUBLIC, anon;
REVOKE ALL ON public.notices FROM PUBLIC, anon;
REVOKE ALL ON public.app_settings FROM PUBLIC;

GRANT SELECT ON public.app_settings TO anon, authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.batches TO authenticated;
-- Students & Admin cannot directly INSERT/DELETE profiles via client SDK;
-- student provisioning & permanent deletion run through server-only service_role actions.
GRANT SELECT, UPDATE ON public.profiles TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.student_monthly_fees TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.payments TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.notices TO authenticated;

-- 4. RLS Policies: private.auth_identities
-- No policies are granted to anon or authenticated; default deny applies.
-- Only server-side service_role can access internal auth mappings.

-- 5. RLS Policies: public.app_settings
-- Non-sensitive display config (coaching_name, fixed welcome messages) is readable;
-- writes are denied to all app roles so fixed welcome messages remain non-editable.
CREATE POLICY "app_settings_read_all"
  ON public.app_settings
  FOR SELECT
  TO anon, authenticated
  USING (true);

-- 6. RLS Policies: public.batches
-- Active Admin and active (unblocked) Students can read batch info; only Admin can mutate.
CREATE POLICY "batches_select_authenticated_active"
  ON public.batches
  FOR SELECT
  TO authenticated
  USING (public.is_active_admin() OR public.is_active_student());

CREATE POLICY "batches_insert_admin_only"
  ON public.batches
  FOR INSERT
  TO authenticated
  WITH CHECK (public.is_active_admin());

CREATE POLICY "batches_update_admin_only"
  ON public.batches
  FOR UPDATE
  TO authenticated
  USING (public.is_active_admin())
  WITH CHECK (public.is_active_admin());

CREATE POLICY "batches_delete_admin_only"
  ON public.batches
  FOR DELETE
  TO authenticated
  USING (public.is_active_admin());

-- 7. RLS Policies: public.profiles
-- Security: Student can read/update only their own unblocked row;
-- column-level immutability (role, student_id, batch_id, is_blocked) is enforced by trg_profiles_guard_columns.
CREATE POLICY "profiles_select_admin_all"
  ON public.profiles
  FOR SELECT
  TO authenticated
  USING (public.is_active_admin());

CREATE POLICY "profiles_select_student_own"
  ON public.profiles
  FOR SELECT
  TO authenticated
  USING (id = auth.uid() AND public.is_active_student());

CREATE POLICY "profiles_update_admin_all"
  ON public.profiles
  FOR UPDATE
  TO authenticated
  USING (public.is_active_admin())
  WITH CHECK (public.is_active_admin());

CREATE POLICY "profiles_update_student_own"
  ON public.profiles
  FOR UPDATE
  TO authenticated
  USING (id = auth.uid() AND public.is_active_student())
  WITH CHECK (id = auth.uid() AND role = 'student' AND is_blocked = false);

-- 8. RLS Policies: public.student_monthly_fees
-- Security: Student can only inspect their own monthly fee snapshots; Admin manages all.
CREATE POLICY "student_monthly_fees_select_admin_all"
  ON public.student_monthly_fees
  FOR SELECT
  TO authenticated
  USING (public.is_active_admin());

CREATE POLICY "student_monthly_fees_select_student_own"
  ON public.student_monthly_fees
  FOR SELECT
  TO authenticated
  USING (student_id = auth.uid() AND public.is_active_student());

CREATE POLICY "student_monthly_fees_insert_admin_only"
  ON public.student_monthly_fees
  FOR INSERT
  TO authenticated
  WITH CHECK (public.is_active_admin());

CREATE POLICY "student_monthly_fees_update_admin_only"
  ON public.student_monthly_fees
  FOR UPDATE
  TO authenticated
  USING (public.is_active_admin())
  WITH CHECK (public.is_active_admin());

CREATE POLICY "student_monthly_fees_delete_admin_only"
  ON public.student_monthly_fees
  FOR DELETE
  TO authenticated
  USING (public.is_active_admin());

-- 9. RLS Policies: public.payments
-- Security: Ownership verified via parent student_monthly_fees row; Students have read-only access.
CREATE POLICY "payments_select_admin_all"
  ON public.payments
  FOR SELECT
  TO authenticated
  USING (public.is_active_admin());

CREATE POLICY "payments_select_student_own"
  ON public.payments
  FOR SELECT
  TO authenticated
  USING (
    public.is_active_student()
    AND EXISTS (
      SELECT 1
      FROM public.student_monthly_fees smf
      WHERE smf.id = payments.student_monthly_fee_id
        AND smf.student_id = auth.uid()
    )
  );

CREATE POLICY "payments_insert_admin_only"
  ON public.payments
  FOR INSERT
  TO authenticated
  WITH CHECK (public.is_active_admin());

CREATE POLICY "payments_update_admin_only"
  ON public.payments
  FOR UPDATE
  TO authenticated
  USING (public.is_active_admin())
  WITH CHECK (public.is_active_admin());

CREATE POLICY "payments_delete_admin_only"
  ON public.payments
  FOR DELETE
  TO authenticated
  USING (public.is_active_admin());

-- 10. RLS Policies: public.notices
-- Active authenticated users (Admin & unblocked Students) read notices; only Admin writes/pins/deletes.
CREATE POLICY "notices_select_authenticated_active"
  ON public.notices
  FOR SELECT
  TO authenticated
  USING (public.is_active_admin() OR public.is_active_student());

CREATE POLICY "notices_insert_admin_only"
  ON public.notices
  FOR INSERT
  TO authenticated
  WITH CHECK (public.is_active_admin());

CREATE POLICY "notices_update_admin_only"
  ON public.notices
  FOR UPDATE
  TO authenticated
  USING (public.is_active_admin())
  WITH CHECK (public.is_active_admin());

CREATE POLICY "notices_delete_admin_only"
  ON public.notices
  FOR DELETE
  TO authenticated
  USING (public.is_active_admin());
