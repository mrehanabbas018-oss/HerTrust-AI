-- PREPARED ONLY. Local-only after successful approved restore. NO hosted use.
-- Three-table grants reconstructed from owner-supplied metadata, not the archive.
begin;
do $$ begin
 if current_database()<>'hertrust_restore_lab' or current_user<>'hertrust_recovery'
   or inet_server_addr() is distinct from '127.0.0.1'::inet or inet_server_port()<>55432 then
   raise exception 'Expected hertrust_restore_lab / hertrust_recovery on 127.0.0.1:55432';
 end if;
end $$;
revoke all on schema auth from public;
grant usage on schema auth,public to authenticated,anon,service_role;
grant execute on function auth.uid(),auth.jwt(),auth.email(),auth.role() to authenticated,anon,service_role;
revoke all on public.sellers,public.expenses,public.delivery_records,public.ai_marketing_usage from public,anon,authenticated,service_role;
grant select,insert,update on public.sellers to authenticated;
grant select,insert,update,delete on public.expenses,public.delivery_records to authenticated;
grant all on public.sellers,public.expenses,public.delivery_records to service_role;
revoke all on auth.users,auth.identities from public,anon,authenticated,service_role;
-- AI grants were not backed up: deny client execution until separate evidence exists.
revoke all on function public.claim_ai_marketing_request() from public,anon,authenticated,service_role;
commit;
-- Local ownership mapping and service-role restrictions differ from Supabase.
-- These statements do not claim exact AI/backend privilege recovery.
