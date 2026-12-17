-- =============================================================================
-- Push notifications: every order status change calls the `send-push`
-- Edge Function through pg_net (async, never blocks the transaction).
--
-- One-time setup (SQL editor), after deploying the function:
--   select vault.create_secret('https://<project-ref>.supabase.co', 'project_url');
--   select vault.create_secret('<any long random string>', 'push_webhook_secret');
-- and set the same random string as the PUSH_WEBHOOK_SECRET function secret.
-- Until those secrets exist, the trigger silently does nothing.
-- =============================================================================

create extension if not exists pg_net with schema extensions;

create or replace function public.notify_order_change()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_url    text;
  v_secret text;
begin
  -- Only interesting changes: new status, or a driver got assigned.
  if tg_op = 'UPDATE'
     and new.status is not distinct from old.status
     and new.driver_id is not distinct from old.driver_id then
    return new;
  end if;

  -- Unpaid online orders stay silent until the webhook confirms payment.
  if new.status = 'pending_payment' then
    return new;
  end if;

  begin
    select decrypted_secret into v_url
    from vault.decrypted_secrets where name = 'project_url';
    select decrypted_secret into v_secret
    from vault.decrypted_secrets where name = 'push_webhook_secret';
  exception when others then
    return new; -- vault not available (e.g. plain Postgres in tests)
  end;

  if v_url is null or v_secret is null then
    return new;
  end if;

  perform net.http_post(
    url     := v_url || '/functions/v1/send-push',
    headers := jsonb_build_object(
      'Content-Type', 'application/json',
      'x-webhook-secret', v_secret
    ),
    body    := jsonb_build_object(
      'order_id',       new.id,
      'status',         new.status,
      'old_status',     case when tg_op = 'UPDATE' then old.status::text end,
      'driver_assigned', tg_op = 'UPDATE' and old.driver_id is null and new.driver_id is not null
    )
  );
  return new;
end;
$$;

create trigger orders_notify
  after insert or update on public.orders
  for each row execute function public.notify_order_change();
