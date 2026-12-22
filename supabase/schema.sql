-- DRAFT: not executed. Demo uses localStorage. Auth is required before real data.
create table public.dogs (
 id uuid primary key default gen_random_uuid(),
 owner_id uuid not null references auth.users(id) on delete cascade,
 name text not null, breed text, age numeric, weight_kg numeric,
 care_reason text, next_visit date
);
create table public.clinic_links (
 dog_id uuid not null references public.dogs(id) on delete cascade,
 clinician_id uuid not null references auth.users(id) on delete cascade,
 consent boolean not null default false,
 primary key(dog_id, clinician_id)
);
create table public.urine_tests (
 id uuid primary key default gen_random_uuid(),
 dog_id uuid not null references public.dogs(id) on delete cascade,
 measured_at timestamptz not null default now(),
 valid boolean not null, ph numeric, occult_blood text, invalid_reason text,
 shared boolean not null default false,
 check ((valid and ph is not null and ph between 0 and 14 and occult_blood is not null)
    or (not valid and ph is null and occult_blood is null))
);
create table public.test_reviews (
 test_id uuid not null references public.urine_tests(id) on delete cascade,
 clinician_id uuid not null references auth.users(id) on delete cascade,
 reviewed_at timestamptz not null default now(), primary key(test_id, clinician_id)
);
create table public.clinic_feedback (
 id uuid primary key default gen_random_uuid(),
 dog_id uuid not null references public.dogs(id) on delete cascade,
 clinician_id uuid not null references auth.users(id) on delete cascade,
 created_at timestamptz not null default now(), message text not null
);
create table public.care_journal (
 id uuid primary key default gen_random_uuid(), dog_id uuid not null references public.dogs(id) on delete cascade,
 observed_at timestamptz not null default now(), appetite text, water text, activity text, urination text, note text
);
create table public.medication_checks (
 id uuid primary key default gen_random_uuid(), dog_id uuid not null references public.dogs(id) on delete cascade,
 medication_name text not null, scheduled_at timestamptz not null, completed_at timestamptz, prescription_note text
);
create table public.devices (
 id uuid primary key default gen_random_uuid(), dog_id uuid not null references public.dogs(id) on delete cascade,
 serial text unique, connected boolean not null default false, pad_ready boolean not null default false, battery_percent integer check (battery_percent between 0 and 100), pad_stock integer not null default 0 check (pad_stock>=0)
);
alter table public.dogs enable row level security;
alter table public.clinic_links enable row level security;
alter table public.urine_tests enable row level security;
alter table public.test_reviews enable row level security;
alter table public.clinic_feedback enable row level security;
alter table public.care_journal enable row level security;
alter table public.medication_checks enable row level security;
alter table public.devices enable row level security;
create policy "owner dogs" on public.dogs for all to authenticated using (owner_id=auth.uid()) with check (owner_id=auth.uid());
create policy "owner tests" on public.urine_tests for select to authenticated using (exists(select 1 from public.dogs d where d.id=dog_id and d.owner_id=auth.uid()));
create policy "owner journal" on public.care_journal for all to authenticated using (exists(select 1 from public.dogs d where d.id=dog_id and d.owner_id=auth.uid())) with check (exists(select 1 from public.dogs d where d.id=dog_id and d.owner_id=auth.uid()));
create policy "owner medication" on public.medication_checks for all to authenticated using (exists(select 1 from public.dogs d where d.id=dog_id and d.owner_id=auth.uid())) with check (exists(select 1 from public.dogs d where d.id=dog_id and d.owner_id=auth.uid()));
create policy "owner devices" on public.devices for select to authenticated using (exists(select 1 from public.dogs d where d.id=dog_id and d.owner_id=auth.uid()));
-- Clinician authorization, test inserts, and feedback delivery require a verified authenticated backend.
-- Do not put a service-role credential in the browser.
