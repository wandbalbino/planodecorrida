-- Portal de Treinos: rode no SQL Editor do Supabase
create table profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  name text, role text check (role in ('coach','athlete')) not null,
  created_at timestamptz default now());

create table races_cycles (
  id uuid primary key default gen_random_uuid(),
  title text not null, race_date date, target_distance_km numeric,
  is_active boolean default false, created_at timestamptz default now());

create table prescribed_workouts (
  id uuid primary key default gen_random_uuid(),
  cycle_id uuid references races_cycles(id) on delete set null,
  scheduled_date date not null, week_number int, phase text, workout_type text,
  target_km numeric, target_time text, target_pace text,
  target_hr_avg int, target_hr_max int, target_zone text, target_rpe int, notes text,
  created_by uuid references profiles(id), created_at timestamptz default now());

create table completed_workouts (
  id uuid primary key default gen_random_uuid(),
  prescribed_workout_id uuid references prescribed_workouts(id) on delete set null,
  cycle_id uuid references races_cycles(id) on delete set null,
  is_free_workout boolean default true, workout_date date not null,
  actual_km numeric, actual_time text, actual_pace text,
  actual_hr_avg int, actual_hr_max int, actual_zone text, actual_rpe int,
  kms_splits jsonb, source text default 'manual', athlete_notes text,
  created_by uuid references profiles(id), created_at timestamptz default now());

create function is_coach() returns boolean language sql stable security definer as
$$ select exists(select 1 from profiles where id = auth.uid() and role = 'coach') $$;

alter table profiles enable row level security;
alter table races_cycles enable row level security;
alter table prescribed_workouts enable row level security;
alter table completed_workouts enable row level security;

-- leitura: qualquer usuário logado vê tudo
create policy r_profiles on profiles for select to authenticated using (true);
create policy r_cycles on races_cycles for select to authenticated using (true);
create policy r_presc on prescribed_workouts for select to authenticated using (true);
create policy r_done on completed_workouts for select to authenticated using (true);

-- provas/ciclos e prescrições: só treinador
create policy w_cycles on races_cycles for all to authenticated using (is_coach()) with check (is_coach());
create policy w_presc on prescribed_workouts for all to authenticated using (is_coach()) with check (is_coach());

-- realizados: ambos criam/editam; atleta exclui só os seus; treinador exclui todos
create policy i_done on completed_workouts for insert to authenticated with check (created_by = auth.uid());
create policy u_done on completed_workouts for update to authenticated using (is_coach() or created_by = auth.uid());
create policy d_done on completed_workouts for delete to authenticated using (is_coach() or created_by = auth.uid());

-- Depois de criar os 2 usuários em Authentication > Users, cadastre os perfis:

insert into profiles (id, name, role) values ('03a65e43-297a-4f8e-adf5-2e370c6cb2b2','Treinador','coach'), ('b5722e0a-561c-4b2b-9194-663a66423d43','Atleta','athlete');
