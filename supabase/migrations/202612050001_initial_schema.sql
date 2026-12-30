-- Phase 2 / Migration 1: Core Schema, Constraints, Indexes, and Integrity Triggers
-- Timezone convention: All timestamps stored in UTC (timestamptz); calendar months
-- are aligned to Asia/Dhaka date boundaries (YYYY-MM-01).
-- Money convention: Whole BDT integers (no floating-point types).

-- Enable required extensions
CREATE EXTENSION IF NOT EXISTS pgcrypto;

-- 1. Domain Enums
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'user_role') THEN
    CREATE TYPE public.user_role AS ENUM ('admin', 'student');
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_type WHERE typname = 'notice_category') THEN
    CREATE TYPE public.notice_category AS ENUM ('Class Update', 'Holiday', 'Exam', 'General');
  END IF;
END
$$;

-- 2. Private Schema for Sensitive Auth Mapping
-- Security: Kept outside the exposed `public` schema so anon/authenticated
-- PostgREST clients can never query internal Auth emails or recovery addresses.
CREATE SCHEMA IF NOT EXISTS private;
REVOKE ALL ON SCHEMA private FROM PUBLIC;
REVOKE ALL ON SCHEMA private FROM anon, authenticated;

CREATE TABLE IF NOT EXISTS private.auth_identities (
  user_id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  login_id TEXT UNIQUE,
  auth_email TEXT UNIQUE NOT NULL,
  recovery_email TEXT UNIQUE,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

REVOKE ALL ON TABLE private.auth_identities FROM PUBLIC;
REVOKE ALL ON TABLE private.auth_identities FROM anon, authenticated;

-- 3. Batches Table
CREATE TABLE IF NOT EXISTS public.batches (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  monthly_fee INTEGER NOT NULL CHECK (monthly_fee >= 0),
  capacity INTEGER NOT NULL DEFAULT 30 CHECK (capacity >= 1),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT batches_name_not_blank CHECK (length(btrim(name)) > 0)
);

-- Case-insensitive unique batch names
CREATE UNIQUE INDEX IF NOT EXISTS idx_batches_name_unique
  ON public.batches (lower(btrim(name)));

-- 4. Profiles Table
CREATE TABLE IF NOT EXISTS public.profiles (
  id UUID PRIMARY KEY REFERENCES auth.users(id) ON DELETE CASCADE,
  role public.user_role NOT NULL,
  student_id TEXT,
  full_name TEXT NOT NULL,
  phone TEXT,
  batch_id UUID REFERENCES public.batches(id) ON DELETE RESTRICT,
  enrolled_month DATE,
  is_blocked BOOLEAN NOT NULL DEFAULT false,
  preferred_language TEXT NOT NULL DEFAULT 'bn' CHECK (preferred_language IN ('bn', 'en')),
  theme TEXT NOT NULL DEFAULT 'light' CHECK (theme IN ('light', 'dark')),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT profiles_full_name_not_blank CHECK (length(btrim(full_name)) > 0),
  CONSTRAINT profiles_enrolled_month_first_day CHECK (
    enrolled_month IS NULL OR enrolled_month = date_trunc('month', enrolled_month)::date
  ),
  CONSTRAINT profiles_role_fields_consistency CHECK (
    (
      role = 'admin'
      AND batch_id IS NULL
      AND enrolled_month IS NULL
      AND is_blocked = false
    )
    OR (
      role = 'student'
      AND student_id IS NOT NULL
      AND length(btrim(student_id)) > 0
      AND batch_id IS NOT NULL
      AND enrolled_month IS NOT NULL
    )
  )
);

-- Security: Enforce at most ONE Admin account in the entire database.
CREATE UNIQUE INDEX IF NOT EXISTS idx_profiles_single_admin
  ON public.profiles ((true))
  WHERE role = 'admin';

-- Case-insensitive unique Student ID (ignoring NULL for admin if unused)
CREATE UNIQUE INDEX IF NOT EXISTS idx_profiles_student_id_unique
  ON public.profiles (lower(btrim(student_id)))
  WHERE student_id IS NOT NULL;

CREATE INDEX IF NOT EXISTS idx_profiles_batch_id
  ON public.profiles (batch_id)
  WHERE role = 'student';

-- 5. Student Monthly Fees Table (Historical Snapshot Ledger)
CREATE TABLE IF NOT EXISTS public.student_monthly_fees (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  fee_month DATE NOT NULL,
  total_fee INTEGER NOT NULL CHECK (total_fee >= 0),
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT student_monthly_fees_first_day CHECK (
    fee_month = date_trunc('month', fee_month)::date
  ),
  CONSTRAINT student_monthly_fees_unique_month UNIQUE (student_id, fee_month)
);

CREATE INDEX IF NOT EXISTS idx_student_monthly_fees_month
  ON public.student_monthly_fees (fee_month, student_id);

-- 6. Payments Table (No note column per specification)
CREATE TABLE IF NOT EXISTS public.payments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  student_monthly_fee_id UUID NOT NULL REFERENCES public.student_monthly_fees(id) ON DELETE CASCADE,
  amount INTEGER NOT NULL CHECK (amount > 0),
  paid_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_payments_fee_id
  ON public.payments (student_monthly_fee_id, paid_at DESC);

-- 7. Notices Table (Max 10 retained atomically)
CREATE TABLE IF NOT EXISTS public.notices (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  category public.notice_category NOT NULL,
  is_pinned BOOLEAN NOT NULL DEFAULT false,
  published_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  created_by UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now(),
  CONSTRAINT notices_title_not_blank CHECK (length(btrim(title)) > 0),
  CONSTRAINT notices_description_not_blank CHECK (length(btrim(description)) > 0)
);

CREATE INDEX IF NOT EXISTS idx_notices_display_order
  ON public.notices (is_pinned DESC, published_at DESC, created_at DESC);

-- 8. App Settings Table (Single-row global configuration)
CREATE TABLE IF NOT EXISTS public.app_settings (
  id BOOLEAN PRIMARY KEY DEFAULT true CHECK (id = true),
  coaching_name TEXT NOT NULL DEFAULT 'YOUR_COACHING_NAME',
  fixed_welcome_message_bn TEXT NOT NULL DEFAULT 'আপনার ড্যাশবোর্ডে স্বাগতম। নিয়মিত উপস্থিতি ও সময়মতো ফি পরিশোধের জন্য ধন্যবাদ।',
  fixed_welcome_message_en TEXT NOT NULL DEFAULT 'Welcome to your dashboard. Thank you for your regular attendance and timely fee payments.',
  updated_at TIMESTAMPTZ NOT NULL DEFAULT now()
);

INSERT INTO public.app_settings (id)
VALUES (true)
ON CONFLICT (id) DO NOTHING;

-- 9. Shared Helper & Integrity Triggers

-- Generic updated_at timestamp maintenance
CREATE OR REPLACE FUNCTION public.set_updated_at()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  NEW.updated_at := pg_catalog.now();
  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_batches_updated_at
  BEFORE UPDATE ON public.batches
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_profiles_updated_at
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_payments_updated_at
  BEFORE UPDATE ON public.payments
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_notices_updated_at
  BEFORE UPDATE ON public.notices
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

CREATE TRIGGER trg_private_auth_identities_updated_at
  BEFORE UPDATE ON private.auth_identities
  FOR EACH ROW EXECUTE FUNCTION public.set_updated_at();

-- Helper: current calendar month in Asia/Dhaka (YYYY-MM-01)
CREATE OR REPLACE FUNCTION public.dhaka_current_month()
RETURNS DATE
LANGUAGE sql
STABLE
SET search_path = ''
AS $$
  SELECT pg_catalog.date_trunc('month', pg_catalog.now() AT TIME ZONE 'Asia/Dhaka')::date;
$$;

-- Enforce maximum 10 batches at the database level (race-condition safe)
CREATE OR REPLACE FUNCTION public.enforce_max_batches()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_count INTEGER;
BEGIN
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('coaching_max_batches'));
  SELECT COUNT(*) INTO v_count FROM public.batches;

  IF v_count >= 10 THEN
    RAISE EXCEPTION 'Maximum limit of 10 batches reached.'
      USING ERRCODE = 'check_violation';
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_batches_max_count
  BEFORE INSERT ON public.batches
  FOR EACH ROW EXECUTE FUNCTION public.enforce_max_batches();

-- Prevent shrinking batch capacity below current enrolled student count
CREATE OR REPLACE FUNCTION public.enforce_batch_capacity_floor()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_enrolled INTEGER;
BEGIN
  IF NEW.capacity < OLD.capacity THEN
    SELECT COUNT(*)
    INTO v_enrolled
    FROM public.profiles
    WHERE batch_id = NEW.id AND role = 'student';

    IF NEW.capacity < v_enrolled THEN
      RAISE EXCEPTION 'Batch capacity (%) cannot be lower than enrolled students (%).', NEW.capacity, v_enrolled
        USING ERRCODE = 'check_violation';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_batches_capacity_floor
  BEFORE UPDATE OF capacity ON public.batches
  FOR EACH ROW EXECUTE FUNCTION public.enforce_batch_capacity_floor();

-- Enforce batch capacity when assigning or moving a student (locks target batch row)
CREATE OR REPLACE FUNCTION public.enforce_student_batch_capacity()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_capacity INTEGER;
  v_enrolled INTEGER;
BEGIN
  IF NEW.role = 'student' AND NEW.batch_id IS NOT NULL THEN
    IF TG_OP = 'INSERT' OR OLD.batch_id IS DISTINCT FROM NEW.batch_id THEN
      SELECT capacity
      INTO v_capacity
      FROM public.batches
      WHERE id = NEW.batch_id
      FOR UPDATE;

      IF v_capacity IS NULL THEN
        RAISE EXCEPTION 'Target batch does not exist.'
          USING ERRCODE = 'foreign_key_violation';
      END IF;

      SELECT COUNT(*)
      INTO v_enrolled
      FROM public.profiles
      WHERE batch_id = NEW.batch_id
        AND role = 'student'
        AND id <> NEW.id;

      IF v_enrolled >= v_capacity THEN
        RAISE EXCEPTION 'Selected batch is at full capacity (%).', v_capacity
          USING ERRCODE = 'check_violation';
      END IF;
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_profiles_batch_capacity
  BEFORE INSERT OR UPDATE OF batch_id ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.enforce_student_batch_capacity();

-- Security: Prevent non-admin users (and client-side updates) from mutating protected profile fields
CREATE OR REPLACE FUNCTION public.guard_profile_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
DECLARE
  v_caller_role public.user_role;
  v_caller_blocked BOOLEAN;
BEGIN
  -- Allow trusted server-side service_role or direct DB migrations to manage student setup
  IF pg_catalog.current_setting('role', true) = 'service_role'
    OR (auth.uid() IS NULL AND session_user IN ('postgres', 'supabase_admin'))
  THEN
    IF NEW.id IS DISTINCT FROM OLD.id OR NEW.role IS DISTINCT FROM OLD.role THEN
      RAISE EXCEPTION 'Profile id and role are immutable.'
        USING ERRCODE = 'insufficient_privilege';
    END IF;
    RETURN NEW;
  END IF;

  SELECT role, is_blocked
  INTO v_caller_role, v_caller_blocked
  FROM public.profiles
  WHERE id = auth.uid();

  IF v_caller_role IS NULL OR v_caller_blocked IS TRUE THEN
    RAISE EXCEPTION 'Unauthorized profile modification.'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- Immutable for everyone via authenticated sessions
  IF NEW.id IS DISTINCT FROM OLD.id OR NEW.role IS DISTINCT FROM OLD.role THEN
    RAISE EXCEPTION 'Profile id and role cannot be modified.'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- Students can only edit full_name, phone, preferred_language, theme
  IF v_caller_role <> 'admin' THEN
    IF NEW.student_id IS DISTINCT FROM OLD.student_id
      OR NEW.batch_id IS DISTINCT FROM OLD.batch_id
      OR NEW.enrolled_month IS DISTINCT FROM OLD.enrolled_month
      OR NEW.is_blocked IS DISTINCT FROM OLD.is_blocked
    THEN
      RAISE EXCEPTION 'Students cannot modify Student ID, batch, enrollment month, or block status.'
        USING ERRCODE = 'insufficient_privilege';
    END IF;
  ELSE
    -- Admin cannot block themselves
    IF OLD.role = 'admin' AND NEW.is_blocked IS TRUE THEN
      RAISE EXCEPTION 'Admin account cannot be blocked.'
        USING ERRCODE = 'check_violation';
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_profiles_guard_columns
  BEFORE UPDATE ON public.profiles
  FOR EACH ROW EXECUTE FUNCTION public.guard_profile_columns();

-- Preserve historical fee snapshots: past calendar months cannot be altered
CREATE OR REPLACE FUNCTION public.guard_historical_fee_snapshot()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF NEW.student_id IS DISTINCT FROM OLD.student_id
    OR NEW.fee_month IS DISTINCT FROM OLD.fee_month
    OR NEW.created_at IS DISTINCT FROM OLD.created_at
  THEN
    RAISE EXCEPTION 'Fee snapshot identity and month are immutable.'
      USING ERRCODE = 'check_violation';
  END IF;

  IF NEW.total_fee IS DISTINCT FROM OLD.total_fee
    AND OLD.fee_month < public.dhaka_current_month()
  THEN
    RAISE EXCEPTION 'Historical fee snapshots from past months cannot be modified.'
      USING ERRCODE = 'check_violation';
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_student_monthly_fees_guard
  BEFORE UPDATE ON public.student_monthly_fees
  FOR EACH ROW EXECUTE FUNCTION public.guard_historical_fee_snapshot();

-- Preserve original payment timestamp when Admin edits a payment amount
CREATE OR REPLACE FUNCTION public.guard_payment_immutability()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path = ''
AS $$
BEGIN
  IF NEW.id IS DISTINCT FROM OLD.id
    OR NEW.student_monthly_fee_id IS DISTINCT FROM OLD.student_monthly_fee_id
    OR NEW.paid_at IS DISTINCT FROM OLD.paid_at
    OR NEW.created_by IS DISTINCT FROM OLD.created_by
    OR NEW.created_at IS DISTINCT FROM OLD.created_at
  THEN
    RAISE EXCEPTION 'Only payment amount can be edited; payment date and target fee record remain preserved.'
      USING ERRCODE = 'check_violation';
  END IF;

  RETURN NEW;
END;
$$;

CREATE TRIGGER trg_payments_guard_immutable_fields
  BEFORE UPDATE ON public.payments
  FOR EACH ROW EXECUTE FUNCTION public.guard_payment_immutability();

-- Enforce 10-notice maximum retention atomically (auto-delete oldest unpinned first)
CREATE OR REPLACE FUNCTION public.enforce_notice_retention()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = ''
AS $$
BEGIN
  PERFORM pg_catalog.pg_advisory_xact_lock(pg_catalog.hashtext('coaching_notices_retention'));

  -- Keep NEW + top 9 existing notices (pinned first, then newest first).
  -- This deletes the oldest unpinned notices first, falling back to oldest pinned only if >9 pinned exist.
  DELETE FROM public.notices
  WHERE id IN (
    SELECT id
    FROM public.notices
    WHERE id <> NEW.id
    ORDER BY is_pinned DESC, published_at DESC, created_at DESC, id DESC
    OFFSET 9
  );

  RETURN NULL;
END;
$$;

CREATE TRIGGER trg_notices_retention
  AFTER INSERT ON public.notices
  FOR EACH ROW EXECUTE FUNCTION public.enforce_notice_retention();
