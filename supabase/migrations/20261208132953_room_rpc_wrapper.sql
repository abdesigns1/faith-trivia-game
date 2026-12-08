-- Keep the privileged implementation outside the Data API schema.
alter function public.live_room_command(text,jsonb) set schema app_private;
revoke all on function app_private.live_room_command(text,jsonb) from public, anon;
grant execute on function app_private.live_room_command(text,jsonb) to authenticated;
create function public.live_room_command(p_action text, p_payload jsonb default '{}'::jsonb)
returns jsonb language sql security invoker set search_path = '' as $$
  select app_private.live_room_command(p_action,p_payload);
$$;
revoke all on function public.live_room_command(text,jsonb) from public, anon;
grant execute on function public.live_room_command(text,jsonb) to authenticated;
