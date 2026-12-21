-- Stop public access to the two tenant-transfer functions.
--
-- migrate_competitor_to_tenant and demote_tenant_to_competitor are SECURITY
-- DEFINER, never check the caller, and were executable by anon through
-- /rest/v1/rpc/. Anyone with the public anon key could reassign any source,
-- including one already owned by another dealer, to a tenant of their choice,
-- or strip a tenant's vehicles and snapshots and turn them into competitor data.
--
-- No app code, edge function, scraper, trigger, policy or cron job calls them.
-- They stay available to service_role and postgres for manual admin use.

-- PUBLIC must be revoked too: anon and authenticated also inherit EXECUTE from it.
revoke execute on function public.migrate_competitor_to_tenant(text, uuid) from public, anon, authenticated;
revoke execute on function public.demote_tenant_to_competitor(uuid, text) from public, anon, authenticated;

grant execute on function public.migrate_competitor_to_tenant(text, uuid) to service_role;
grant execute on function public.demote_tenant_to_competitor(uuid, text) to service_role;
