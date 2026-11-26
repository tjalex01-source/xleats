-- Applied to the live database 26 Nov 2026 (migration "lock_down_internal_functions").
--
-- Supabase lets anyone, signed in or not, call any function in `public` unless told otherwise.
--
-- Background jobs: only the server may run these. The /api/cron/* routes call them with the
-- service-role key. handle_new_* are triggers; they keep firing, because EXECUTE is only
-- checked when a trigger is created.
--
-- Vendor-dashboard actions already check that the caller owns the truck. Signed-out
-- visitors have no reason to call them, so they're closed to them as well.
--
-- Left open on purpose: owns_or_manages_*, can_post_live (RLS policies call them for
-- every visitor), contest_winner_first_names (public truck page), truck_follower_count,
-- truck_is_active, discover_trucks (customer app).
do $$
declare f text;
begin
  foreach f in array array[
    'public._deliver_promo_blast(uuid)',
    'public.process_due_blasts()',
    'public.expire_comped_plans()',
    'public.expire_stale_live_sessions()',
    'public.generate_scheduled_offers(date)',
    'public.seed_daily_status_from_schedule()',
    'public.send_weekly_schedule_reminder()',
    'public.handle_new_user()',
    'public.handle_new_follow()'
  ] loop
    execute format('revoke execute on function %s from public, anon, authenticated', f);
    execute format('grant execute on function %s to service_role', f);
  end loop;

  foreach f in array array[
    'public.send_promo_blast(uuid)',
    'public.resolve_contest_winners(uuid)',
    'public.redeem_contest_code(text, uuid)',
    'public.redeem_discount_code(text, uuid)',
    'public.redeem_offer_code(text, uuid)',
    'public.bump_contest_tap_count(uuid)',
    'public.bump_special_tap_count(uuid)',
    'public.offer_stats(uuid)',
    'public.truck_stats(uuid)',
    'public.truck_activity_by_week(uuid, integer)'
  ] loop
    execute format('revoke execute on function %s from public, anon', f);
    execute format('grant execute on function %s to authenticated, service_role', f);
  end loop;
end $$;

-- NOTE: any function added later with `create or replace` keeps these grants, but a brand-new
-- function starts open to everyone again. Revoke from public/anon when adding a cron-only one.
