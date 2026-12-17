-- =============================================================================
-- Hardening (from Supabase's security advisor)
-- =============================================================================

-- Fixed search_path for the timestamp trigger.
alter function public.set_updated_at() set search_path = public;

-- Trigger functions are never called through the API.
revoke execute on function public.handle_new_user() from public, anon, authenticated;
revoke execute on function public.notify_order_change() from public, anon, authenticated;
revoke execute on function public.set_updated_at() from public, anon, authenticated;

-- RLS helper functions: signed-in users need EXECUTE because policies run
-- them as the caller; anonymous visitors don't.
revoke execute on function public.current_role_is(public.user_role) from public, anon;
revoke execute on function public.owns_restaurant(uuid) from public, anon;
revoke execute on function public.can_view_profile(uuid) from public, anon;
grant  execute on function public.current_role_is(public.user_role) to authenticated;
grant  execute on function public.owns_restaurant(uuid) to authenticated;
grant  execute on function public.can_view_profile(uuid) to authenticated;
