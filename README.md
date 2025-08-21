# Line Status (DOTM Queue Management)

Digital queue management for DOTM (Nepal) with multi-room, multi-stage tokens, real-time updates, and role-based UX.

## Supabase Schema (SQL)

Run in Supabase SQL Editor:

```sql
-- services
create table if not exists public.services (
  id bigserial primary key,
  name text not null,
  description text,
  average_time_per_token int default 5,
  is_active boolean default true,
  created_at timestamp with time zone default now()
);

-- rooms
create table if not exists public.rooms (
  id bigserial primary key,
  name text not null,
  description text,
  service_id bigint references public.services(id) on delete cascade,
  is_active boolean default true,
  created_at timestamp with time zone default now()
);

-- stages
create table if not exists public.stages (
  id bigserial primary key,
  service_id bigint references public.services(id) on delete cascade,
  room_id bigint references public.rooms(id) on delete set null,
  name text not null,
  description text,
  stage_number int not null,
  next_stage_id bigint references public.stages(id) on delete set null,
  is_final boolean default false
);

-- tokens
create table if not exists public.tokens (
  id uuid primary key default gen_random_uuid(),
  user_id uuid references auth.users(id) on delete cascade,
  service_id bigint references public.services(id) on delete set null,
  service_name text,
  token_number int not null,
  status text not null default 'waiting',
  current_stage_id bigint references public.stages(id) on delete set null,
  current_room_id bigint references public.rooms(id) on delete set null,
  completed_stages bigint[] default '{}',
  booking_date date default current_date,
  position int,
  estimated_time int,
  notes text,
  created_at timestamp with time zone default now(),
  updated_at timestamp with time zone default now()
);

-- token history
create table if not exists public.token_history (
  id bigserial primary key,
  token_id uuid references public.tokens(id) on delete cascade,
  action text not null,
  from_status text,
  to_status text,
  from_stage_id bigint,
  to_stage_id bigint,
  from_room_id bigint,
  to_room_id bigint,
  performed_by uuid references auth.users(id),
  notes text,
  timestamp timestamp with time zone default now()
);

-- staff assignments
create table if not exists public.staff_assignments (
  id bigserial primary key,
  staff_id uuid references auth.users(id) on delete cascade,
  room_id bigint references public.rooms(id) on delete set null,
  stage_id bigint references public.stages(id) on delete set null,
  assignment_date date default current_date,
  is_active boolean default true
);

-- operations
create table if not exists public.operations (
  id bigserial primary key,
  room_id bigint references public.rooms(id) on delete cascade,
  date date not null,
  started boolean default false,
  ended boolean default false,
  start_time timestamp with time zone,
  end_time timestamp with time zone,
  notes text
);

-- notifications
create table if not exists public.notifications (
  id bigserial primary key,
  user_id uuid references auth.users(id) on delete cascade,
  token_id uuid references public.tokens(id) on delete cascade,
  title text not null,
  message text not null,
  is_read boolean default false,
  created_at timestamp with time zone default now()
);

-- optional public.users mirror of auth metadata
create table if not exists public.users (
  id uuid primary key,
  email text,
  full_name text,
  phone_number text,
  user_type text default 'user'
);

-- RLS
alter table public.tokens enable row level security;
create policy "tokens_read_own" on public.tokens for select using (auth.uid() = user_id);
create policy "tokens_insert_own" on public.tokens for insert with check (auth.uid() = user_id);
create policy "tokens_update_staff" on public.tokens for update using (
  exists(select 1 from public.users u where u.id = auth.uid() and (u.user_type = 'staff' or u.user_type = 'admin'))
);
```

## Seed example services and stages

```sql
insert into public.services (name, description, average_time_per_token) values
('License Renewal', 'Renew existing driving license', 5),
('New License', 'New driver license issuance', 7);

insert into public.rooms (name, description, service_id) values
('Room 1 - Document Check', 'Verify documents', (select id from services where name='License Renewal')),
('Room 2 - Payment', 'Payment desk', (select id from services where name='License Renewal')),
('Room 3 - Biometrics', 'Photo and fingerprint', (select id from services where name='License Renewal'));

-- create stages
insert into public.stages (service_id, room_id, name, stage_number, is_final)
select s.id, r.id, 'Document Check', 1, false from services s join rooms r on r.service_id = s.id where s.name='License Renewal' and r.name like 'Room 1%';
insert into public.stages (service_id, room_id, name, stage_number, is_final)
select s.id, r.id, 'Payment', 2, false from services s join rooms r on r.service_id = s.id where s.name='License Renewal' and r.name like 'Room 2%';
insert into public.stages (service_id, room_id, name, stage_number, is_final)
select s.id, r.id, 'Biometrics', 3, true from services s join rooms r on r.service_id = s.id where s.name='License Renewal' and r.name like 'Room 3%';

-- chain next_stage_id
with ordered as (
  select id, stage_number, service_id from stages where service_id = (select id from services where name='License Renewal') order by stage_number
)
update stages s
set next_stage_id = o2.id
from ordered o1
join ordered o2 on o2.stage_number = o1.stage_number + 1 and o1.service_id = o2.service_id
where s.id = o1.id;
```

## Notes
- Enable Realtime on `tokens` table (insert/update) for live UI.
- Email OTP signup -> Complete Profile -> choose role; staff redirects to staff dashboard.
- Staff processing moves token to next room/stage automatically when applicable.
