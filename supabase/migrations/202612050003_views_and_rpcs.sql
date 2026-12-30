-- Phase 2 / Migration 3: Derived Views and Transactional Business RPCs
-- All derived fee totals, statuses, and dashboard aggregations live here
-- to maintain a single source of truth across Admin and Student portals.

-- 1. Derived Monthly Fee Summary View (Caller-scoped via security_invoker)
CREATE OR REPLACE VIEW public.v_student_monthly_fee_summary
WITH (security_invoker = true) AS
SELECT
  smf.id,
  smf.student_id,
  smf.fee_month,
  smf.total_fee,
  COALESCE(SUM(p.amount), 0)::INTEGER AS paid_amount,
  GREATEST(smf.total_fee - COALESCE(SUM(p.amount), 0), 0)::INTEGER AS due_amount,
  CASE
    WHEN COALESCE(SUM(p.amount), 0) >= smf.total_fee THEN 'Paid'
    WHEN COALESCE(SUM(p.amount), 0) > 0 THEN 'Partial'
    ELSE 'Due'
  END AS status,
  smf.created_at
FROM public.student_monthly_fees smf
LEFT JOIN public.payments p
  ON p.student_monthly_fee_id = smf.id
GROUP BY smf.id, smf.student_id, smf.fee_month, smf.total_fee, smf.created_at;

REVOKE ALL ON public.v_student_monthly_fee_summary FROM PUBLIC, anon;
GRANT SELECT ON public.v_student_monthly_fee_summary TO authenticated;

-- 2. Idempotent Monthly Fee Snapshot Generator
-- Materializes missing student_monthly_fees rows from enrolled_month up to target month
-- without ever overwriting existing snapshots (e.g. custom first_month_fee or past months).
CREATE OR REPLACE FUNCTION public.ensure_student_monthly_fees(
  p_student_id UUID DEFAULT NULL,
  p_through_month DATE DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_current_month DATE := public.dhaka_current_month();
  v_through_month DATE;
  v_is_admin BOOLEAN := public.is_active_admin();
  v_is_student BOOLEAN := public.is_active_student();
BEGIN
  IF NOT v_is_admin THEN
    IF NOT (v_is_student AND p_student_id IS NOT NULL AND p_student_id = auth.uid()) THEN
      RAISE EXCEPTION 'Forbidden'
        USING ERRCODE = 'insufficient_privilege';
    END IF;
  END IF;

  v_through_month := COALESCE(
    pg_catalog.date_trunc('month', p_through_month)::date,
    v_current_month
  );

  -- Students cannot materialize snapshots beyond the current Dhaka calendar month
  IF NOT v_is_admin AND v_through_month > v_current_month THEN
    v_through_month := v_current_month;
  END IF;

  INSERT INTO public.student_monthly_fees (student_id, fee_month, total_fee)
  SELECT
    p.id,
    gs.month_start::date,
    b.monthly_fee
  FROM public.profiles p
  JOIN public.batches b
    ON b.id = p.batch_id
  CROSS JOIN LATERAL pg_catalog.generate_series(
    p.enrolled_month::timestamp,
    v_through_month::timestamp,
    INTERVAL '1 month'
  ) AS gs(month_start)
  WHERE p.role = 'student'
    AND (p_student_id IS NULL OR p.id = p_student_id)
    AND p.enrolled_month IS NOT NULL
    AND p.enrolled_month <= v_through_month
  ON CONFLICT (student_id, fee_month) DO NOTHING;
END;
$$;

REVOKE ALL ON FUNCTION public.ensure_student_monthly_fees(UUID, DATE) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.ensure_student_monthly_fees(UUID, DATE) TO authenticated;

-- 3. Admin RPC: Update Batch Safely (locks current month fee before applying new fee to next month+)
CREATE OR REPLACE FUNCTION public.update_batch_safe(
  p_batch_id UUID,
  p_name TEXT,
  p_monthly_fee INTEGER,
  p_capacity INTEGER
)
RETURNS public.batches
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_updated public.batches;
  v_student RECORD;
  v_current_month DATE := public.dhaka_current_month();
BEGIN
  IF NOT public.is_active_admin() THEN
    RAISE EXCEPTION 'Forbidden'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- Lock current-month fee snapshots at the existing batch fee for all students in this batch
  -- so any monthly_fee change takes effect from the next calendar month onward.
  FOR v_student IN
    SELECT id
    FROM public.profiles
    WHERE batch_id = p_batch_id AND role = 'student'
  LOOP
    PERFORM public.ensure_student_monthly_fees(v_student.id, v_current_month);
  END LOOP;

  UPDATE public.batches
  SET
    name = btrim(p_name),
    monthly_fee = p_monthly_fee,
    capacity = p_capacity
  WHERE id = p_batch_id
  RETURNING * INTO v_updated;

  IF v_updated.id IS NULL THEN
    RAISE EXCEPTION 'Batch not found.'
      USING ERRCODE = 'no_data_found';
  END IF;

  RETURN v_updated;
END;
$$;

REVOKE ALL ON FUNCTION public.update_batch_safe(UUID, TEXT, INTEGER, INTEGER) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.update_batch_safe(UUID, TEXT, INTEGER, INTEGER) TO authenticated;

-- 4. Admin RPC: Transfer Student Batch Safely (locks current month fee before moving)
CREATE OR REPLACE FUNCTION public.transfer_student_batch(
  p_student_id UUID,
  p_new_batch_id UUID
)
RETURNS public.profiles
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_updated public.profiles;
BEGIN
  IF NOT public.is_active_admin() THEN
    RAISE EXCEPTION 'Forbidden'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- Lock current month snapshot at previous batch fee so new batch fee starts next calendar month
  PERFORM public.ensure_student_monthly_fees(p_student_id, public.dhaka_current_month());

  UPDATE public.profiles
  SET batch_id = p_new_batch_id
  WHERE id = p_student_id
    AND role = 'student'
  RETURNING * INTO v_updated;

  IF v_updated.id IS NULL THEN
    RAISE EXCEPTION 'Student not found.'
      USING ERRCODE = 'no_data_found';
  END IF;

  RETURN v_updated;
END;
$$;

REVOKE ALL ON FUNCTION public.transfer_student_batch(UUID, UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.transfer_student_batch(UUID, UUID) TO authenticated;

-- 5. Admin RPC: Record Payment Safely (supports advance/future month, preserves historical snapshot)
CREATE OR REPLACE FUNCTION public.record_student_payment(
  p_student_id UUID,
  p_fee_month DATE,
  p_amount INTEGER
)
RETURNS public.payments
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_month DATE := pg_catalog.date_trunc('month', p_fee_month)::date;
  v_enrolled_month DATE;
  v_fee_id UUID;
  v_payment public.payments;
BEGIN
  IF NOT public.is_active_admin() THEN
    RAISE EXCEPTION 'Forbidden'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF p_amount IS NULL OR p_amount <= 0 THEN
    RAISE EXCEPTION 'Payment amount must be a positive integer.'
      USING ERRCODE = 'check_violation';
  END IF;

  SELECT enrolled_month
  INTO v_enrolled_month
  FROM public.profiles
  WHERE id = p_student_id AND role = 'student';

  IF v_enrolled_month IS NULL THEN
    RAISE EXCEPTION 'Student not found.'
      USING ERRCODE = 'no_data_found';
  END IF;

  IF v_month < v_enrolled_month THEN
    RAISE EXCEPTION 'Cannot record payment before student enrollment month (%).', v_enrolled_month
      USING ERRCODE = 'check_violation';
  END IF;

  -- Materialize snapshot if missing (including advance future month payments)
  PERFORM public.ensure_student_monthly_fees(p_student_id, v_month);

  SELECT id
  INTO v_fee_id
  FROM public.student_monthly_fees
  WHERE student_id = p_student_id AND fee_month = v_month;

  INSERT INTO public.payments (student_monthly_fee_id, amount, paid_at, created_by)
  VALUES (v_fee_id, p_amount, pg_catalog.now(), auth.uid())
  RETURNING * INTO v_payment;

  RETURN v_payment;
END;
$$;

REVOKE ALL ON FUNCTION public.record_student_payment(UUID, DATE, INTEGER) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.record_student_payment(UUID, DATE, INTEGER) TO authenticated;

-- 6. Admin RPC: Dashboard Aggregates (Single Source of Truth)
CREATE OR REPLACE FUNCTION public.get_admin_dashboard_stats(
  p_target_month DATE DEFAULT NULL
)
RETURNS TABLE (
  total_students BIGINT,
  total_batches BIGINT,
  total_fee_collected BIGINT,
  total_due_fee BIGINT,
  current_month_collection BIGINT,
  selected_month DATE,
  selected_month_collection BIGINT,
  selected_month_due BIGINT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_current_month DATE := public.dhaka_current_month();
  v_selected_month DATE := COALESCE(
    pg_catalog.date_trunc('month', p_target_month)::date,
    v_current_month
  );
BEGIN
  IF NOT public.is_active_admin() THEN
    RAISE EXCEPTION 'Forbidden'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- Ensure all enrolled students have snapshots up through the current Dhaka month
  PERFORM public.ensure_student_monthly_fees(NULL, v_current_month);

  RETURN QUERY
  SELECT
    (SELECT COUNT(*) FROM public.profiles WHERE role = 'student')::BIGINT AS total_students,
    (SELECT COUNT(*) FROM public.batches)::BIGINT AS total_batches,
    COALESCE((SELECT SUM(amount) FROM public.payments), 0)::BIGINT AS total_fee_collected,
    COALESCE((
      SELECT SUM(due_amount)
      FROM public.v_student_monthly_fee_summary
      WHERE fee_month <= v_current_month
    ), 0)::BIGINT AS total_due_fee,
    COALESCE((
      SELECT SUM(paid_amount)
      FROM public.v_student_monthly_fee_summary
      WHERE fee_month = v_current_month
    ), 0)::BIGINT AS current_month_collection,
    v_selected_month AS selected_month,
    COALESCE((
      SELECT SUM(paid_amount)
      FROM public.v_student_monthly_fee_summary
      WHERE fee_month = v_selected_month
    ), 0)::BIGINT AS selected_month_collection,
    COALESCE((
      SELECT SUM(due_amount)
      FROM public.v_student_monthly_fee_summary
      WHERE fee_month = v_selected_month
    ), 0)::BIGINT AS selected_month_due;
END;
$$;

REVOKE ALL ON FUNCTION public.get_admin_dashboard_stats(DATE) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_admin_dashboard_stats(DATE) TO authenticated;

-- 7. Student/Admin RPC: Student Fee Overview (Totals + Last Payment)
CREATE OR REPLACE FUNCTION public.get_student_fee_overview(
  p_student_id UUID
)
RETURNS TABLE (
  total_paid BIGINT,
  total_due BIGINT,
  paid_months BIGINT,
  last_payment_amount INTEGER,
  last_payment_date TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_current_month DATE := public.dhaka_current_month();
BEGIN
  IF NOT public.is_active_admin() THEN
    IF NOT (public.is_active_student() AND p_student_id = auth.uid()) THEN
      RAISE EXCEPTION 'Forbidden'
        USING ERRCODE = 'insufficient_privilege';
    END IF;
  END IF;

  PERFORM public.ensure_student_monthly_fees(p_student_id, v_current_month);

  RETURN QUERY
  SELECT
    COALESCE((
      SELECT SUM(s.paid_amount)
      FROM public.v_student_monthly_fee_summary s
      WHERE s.student_id = p_student_id
    ), 0)::BIGINT AS total_paid,
    COALESCE((
      SELECT SUM(s.due_amount)
      FROM public.v_student_monthly_fee_summary s
      WHERE s.student_id = p_student_id
        AND s.fee_month <= v_current_month
    ), 0)::BIGINT AS total_due,
    COALESCE((
      SELECT COUNT(*)
      FROM public.v_student_monthly_fee_summary s
      WHERE s.student_id = p_student_id
        AND s.status = 'Paid'
        AND (s.fee_month <= v_current_month OR s.paid_amount > 0)
    ), 0)::BIGINT AS paid_months,
    (
      SELECT p.amount
      FROM public.payments p
      JOIN public.student_monthly_fees smf ON smf.id = p.student_monthly_fee_id
      WHERE smf.student_id = p_student_id
      ORDER BY p.paid_at DESC, p.created_at DESC
      LIMIT 1
    ) AS last_payment_amount,
    (
      SELECT p.paid_at
      FROM public.payments p
      JOIN public.student_monthly_fees smf ON smf.id = p.student_monthly_fee_id
      WHERE smf.student_id = p_student_id
      ORDER BY p.paid_at DESC, p.created_at DESC
      LIMIT 1
    ) AS last_payment_date;
END;
$$;

REVOKE ALL ON FUNCTION public.get_student_fee_overview(UUID) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_student_fee_overview(UUID) TO authenticated;
