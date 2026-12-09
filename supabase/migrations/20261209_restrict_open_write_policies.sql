-- Restrict the write policies that let anyone holding the public anon key
-- insert, update or delete rows (Security Advisor: "RLS Policy Always True").
-- Applied in production on Dec 9, 2026.
--
-- Before: 15 policies with USING/WITH CHECK (true) granted to the role
-- "public" (anon + authenticated) on 9 tables:
--   discord_user_links       INSERT, UPDATE
--   email_otp_verifications  ALL    (OTP codes were readable with the anon key)
--   masterclass_completions  INSERT, UPDATE
--   profile_activity_log     ALL
--   profile_recovery_requests ALL
--   proposal_votes           INSERT, UPDATE, DELETE (votes could be forged or erased)
--   referral_clicks          INSERT
--   task_proposals           INSERT, UPDATE
--   user_profiles            INSERT, UPDATE (anyone could edit any profile)
--
-- Every read and write to these tables happens in API routes and services
-- that run on the server with the service-role key, which bypasses RLS, so
-- moving the policies to service_role closes the hole without changing what
-- the app can do. Read policies (public votes, proposals, public profiles)
-- are untouched.

DO $$
DECLARE
  r record;
BEGIN
  FOR r IN
    SELECT tablename, policyname
    FROM pg_policies
    WHERE schemaname = 'public'
      AND cmd IN ('INSERT', 'UPDATE', 'DELETE', 'ALL')
      AND (qual = 'true' OR with_check = 'true')
      AND NOT (roles = ARRAY['service_role']::name[])
  LOOP
    EXECUTE format('ALTER POLICY %I ON public.%I TO service_role', r.policyname, r.tablename);
  END LOOP;
END $$;

-- Check (expected: 0 rows)
-- SELECT tablename, policyname, cmd, roles FROM pg_policies
-- WHERE schemaname = 'public' AND cmd IN ('INSERT','UPDATE','DELETE','ALL')
--   AND (qual = 'true' OR with_check = 'true')
--   AND NOT (roles = ARRAY['service_role']::name[]);
