-- Close three Supabase security advisor errors:
--   rls_disabled_in_public  (scraper_domain_patterns)
--   auth_users_exposed      (scraping_queue_view)
--   security_definer_view   (scraping_queue_view, competitor_scan_history)
--
-- State before this migration (checked 2026-12-18):
--   * scraper_domain_patterns had RLS off and anon/authenticated held every
--     privilege, so anyone with the public anon key could read, edit or
--     TRUNCATE it.
--   * scraping_queue_view ran with its owner's rights and was granted to anon,
--     exposing all source_registry rows, tenant names and staff emails / names
--     from auth.users without RLS.
--   * competitor_scan_history is a single-table (auto-updatable) view over
--     inventory_snapshots_unified, also owner-rights and granted to anon with
--     INSERT/UPDATE/DELETE, so competitor snapshots could be changed or deleted
--     through the public API.
--
-- Who still has access afterwards:
--   * scraper_domain_patterns: only the Playwright scraper, which connects with
--     the service-role key (bypasses RLS). No policies are needed.
--   * scraping_queue_view: nobody through the API. No app, edge function or
--     scraper code reads it.
--   * competitor_scan_history: signed-in users can still SELECT; rows are
--     filtered by inventory_snapshots_unified's own RLS ("Anyone can view
--     competitor snapshots"). No writes through the view.
--
-- No BEGIN/COMMIT: the migration runner (and the SQL editor, for a
-- multi-statement script) already runs this as one transaction.

-- 1. scraper_domain_patterns: only the scraper service uses it (service-role key, which skips RLS).
alter table public.scraper_domain_patterns enable row level security;
revoke all on table public.scraper_domain_patterns from anon, authenticated;

-- 2. scraping_queue_view: joins auth.users (staff emails/names); no app code reads it.
alter view public.scraping_queue_view set (security_invoker = true);
revoke all on table public.scraping_queue_view from anon, authenticated;

-- 3. competitor_scan_history: deprecated; signed-in users keep read access under the table's own RLS.
alter view public.competitor_scan_history set (security_invoker = true);
revoke all on table public.competitor_scan_history from anon;
revoke insert, update, delete, truncate, references, trigger
  on table public.competitor_scan_history from authenticated;
