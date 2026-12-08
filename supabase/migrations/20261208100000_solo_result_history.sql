-- A saved player may read only their own completed solo results.
create policy game_results_owner_read on public.game_results
for select to authenticated
using ((select auth.uid()) = user_id);

grant select on public.game_results to authenticated;
