-- Cron Installation --
create extension if not exists pg_cron;

-- Delete deactivated users nightly at midnight ET --
SELECT cron.schedule(
    'delete_deactivated_users',
    '0 5 * * *', 
    $$DELETE FROM auth.users WHERE id IN (SELECT id FROM public.users WHERE (deactivated_at < (NOW()-INTERVAL '7 days')))$$
);