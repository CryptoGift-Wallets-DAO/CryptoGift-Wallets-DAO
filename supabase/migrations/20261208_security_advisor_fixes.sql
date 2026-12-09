-- Supabase Security Advisor fixes (alert of Dec 6, 2026), applied in production
-- on Dec 9, 2026 from the SQL editor. Security Advisor: 0 errors afterwards.
--
-- 1. rls_disabled_in_public (critical): public.vehicles and public.vehicle_images
--    had no Row-Level Security, so the public anon key could read, edit and
--    delete them. They are empty leftovers of the AutosMALL schema (that app has
--    its own database) and nothing in this repo uses them.
ALTER TABLE IF EXISTS public.vehicles ENABLE ROW LEVEL SECURITY;
ALTER TABLE IF EXISTS public.vehicle_images ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  IF to_regclass('public.vehicles') IS NOT NULL THEN
    DROP POLICY IF EXISTS vehicles_service_role_all ON public.vehicles;
    CREATE POLICY vehicles_service_role_all ON public.vehicles
      FOR ALL TO service_role USING (true) WITH CHECK (true);
    REVOKE ALL ON public.vehicles FROM anon, authenticated;
  END IF;
  IF to_regclass('public.vehicle_images') IS NOT NULL THEN
    DROP POLICY IF EXISTS vehicle_images_service_role_all ON public.vehicle_images;
    CREATE POLICY vehicle_images_service_role_all ON public.vehicle_images
      FOR ALL TO service_role USING (true) WITH CHECK (true);
    REVOKE ALL ON public.vehicle_images FROM anon, authenticated;
  END IF;
  -- 20260108_team_members.sql never ran in production; if it does, the table
  -- must not be open either (the app only uses it with the service key).
  IF to_regclass('public.team_members') IS NOT NULL THEN
    ALTER TABLE public.team_members ENABLE ROW LEVEL SECURITY;
    DROP POLICY IF EXISTS team_members_service_role_all ON public.team_members;
    CREATE POLICY team_members_service_role_all ON public.team_members
      FOR ALL TO service_role USING (true) WITH CHECK (true);
    REVOKE ALL ON public.team_members FROM anon, authenticated;
  END IF;
END $$;

-- 2. security_definer_view: active_grant_applications ran with its owner's
--    rights, so the anon key could read the admin-only grant_applications
--    summary through it. Nothing in the app reads this view.
ALTER VIEW IF EXISTS public.active_grant_applications SET (security_invoker = true);
REVOKE ALL ON public.active_grant_applications FROM anon, authenticated;

-- Check: every table in public must have RLS on (expect zero rows).
-- SELECT c.relname FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
-- WHERE n.nspname = 'public' AND c.relkind IN ('r', 'p') AND NOT c.relrowsecurity;
