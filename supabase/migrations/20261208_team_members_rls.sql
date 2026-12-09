-- Supabase Security Advisor, Dec 6 2026: critical "rls_disabled_in_public".
-- public.team_members (20260108_team_members.sql) was created without
-- Row-Level Security, so anyone with the project URL and the public anon key
-- could read, edit and delete the team cards shown on mbxarts.com.
--
-- The app only touches this table from app/api/team and app/api/team/avatar,
-- both with the service key, which is not limited by RLS: nothing breaks.
ALTER TABLE public.team_members ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS team_members_service_role_all ON public.team_members;
CREATE POLICY team_members_service_role_all ON public.team_members
  FOR ALL TO service_role USING (true) WITH CHECK (true);

REVOKE ALL ON public.team_members FROM anon, authenticated;

-- Check: every table in public must have RLS on (expect zero rows).
-- SELECT c.relname FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
-- WHERE n.nspname = 'public' AND c.relkind IN ('r', 'p') AND NOT c.relrowsecurity;
