-- This project already had an RLS auto-enable event trigger. Its SECURITY
-- DEFINER function does not need to be callable via the API.
do $$
begin
  if to_regprocedure('public.rls_auto_enable()') is not null then
    revoke execute on function public.rls_auto_enable() from public, anon, authenticated;
  end if;
end;
$$;
