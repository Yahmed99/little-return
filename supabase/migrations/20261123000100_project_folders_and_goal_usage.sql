begin;

alter table public.sessions add column if not exists folder_name text not null default ''
  check (length(folder_name) <= 80);

create or replace function public.get_goal_api_usage(caller_id uuid)
returns jsonb
language sql
security definer
set search_path = ''
as $$
  select jsonb_build_object(
    'used', coalesce(quota.attempts, 0),
    'limit', 10,
    'resetsAt', ((today.day + 1)::timestamp at time zone 'UTC')
  )
  from (select (now() at time zone 'UTC')::date as day) today
  left join private.goal_api_quota quota
    on quota.day = today.day and quota.scope = caller_id::text
  where caller_id is not null;
$$;

revoke all on function public.get_goal_api_usage(uuid) from public, anon, authenticated;
grant execute on function public.get_goal_api_usage(uuid) to service_role;

commit;
