-- Rode DEPOIS do schema.sql, no SQL Editor do Supabase.

-- 1) Função is_coach: fixa o search_path e restringe quem pode executá-la
create or replace function is_coach() returns boolean
language sql stable security definer set search_path = public as
$$ select exists(select 1 from public.profiles where id = auth.uid() and role = 'coach') $$;
revoke execute on function is_coach() from public, anon;
grant execute on function is_coach() to authenticated;

-- 2) Visitantes sem login não têm nenhum privilégio nas tabelas
revoke all on all tables in schema public from anon;

-- 3) Validações no banco (valem mesmo se alguém chamar a API direto)
alter table prescribed_workouts
  add constraint p_zone check (target_zone is null or target_zone in ('Z1','Z2','Z3','Z4','Z5')),
  add constraint p_rpe check (target_rpe is null or target_rpe between 1 and 10),
  add constraint p_km check (target_km is null or target_km between 0 and 500),
  add constraint p_hr check ((target_hr_avg is null or target_hr_avg between 30 and 250) and (target_hr_max is null or target_hr_max between 30 and 250)),
  add constraint p_time check (target_time is null or target_time ~ '^\d{1,2}:\d{2}(:\d{2})?$'),
  add constraint p_pace check (target_pace is null or target_pace ~ '^\d{1,2}:\d{2}$'),
  add constraint p_phase check (phase is null or phase in ('Transição','Base','Volume','Específica','Pico','Taper','Ativação','Livre')),
  add constraint p_type check (workout_type is null or workout_type in ('Leve','Progressivo','Ritmo','Intervalado','Longão')),
  add constraint p_notes check (notes is null or length(notes) <= 2000);

alter table completed_workouts
  add constraint c_zone check (actual_zone is null or actual_zone in ('Z1','Z2','Z3','Z4','Z5')),
  add constraint c_rpe check (actual_rpe is null or actual_rpe between 1 and 10),
  add constraint c_km check (actual_km is null or actual_km between 0 and 500),
  add constraint c_hr check ((actual_hr_avg is null or actual_hr_avg between 30 and 250) and (actual_hr_max is null or actual_hr_max between 30 and 250)),
  add constraint c_time check (actual_time is null or actual_time ~ '^\d{1,2}:\d{2}(:\d{2})?$'),
  add constraint c_pace check (actual_pace is null or actual_pace ~ '^\d{1,2}:\d{2}$'),
  add constraint c_source check (source in ('manual','gpx','fit','strava')),
  add constraint c_notes check (athlete_notes is null or length(athlete_notes) <= 2000);

alter table races_cycles
  add constraint r_title check (length(title) <= 120),
  add constraint r_dist check (target_distance_km is null or target_distance_km between 0 and 500);

-- 4) Perfis: ninguém altera role nem cria perfil pela API (já não há política de escrita)
-- Confirme em Authentication > Providers > Email: "Allow new users to sign up" DESLIGADO.

-- Rode no SQL Editor do Supabase ANTES de importar GPX com mapa.
-- alter table completed_workouts add column route jsonb;
-- alter table completed_workouts add constraint c_route
--   check (route is null or (jsonb_typeof(route) = 'array' and jsonb_array_length(route) <= 1000));