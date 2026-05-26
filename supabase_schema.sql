create table if not exists public.rentproof_cases (
  user_id uuid primary key references auth.users(id) on delete cascade,
  case_data jsonb not null default '{}'::jsonb,
  updated_at timestamptz not null default now()
);

alter table public.rentproof_cases enable row level security;

drop policy if exists "Users can read their RentProof case" on public.rentproof_cases;
create policy "Users can read their RentProof case"
on public.rentproof_cases
for select
to authenticated
using (auth.uid() = user_id);

drop policy if exists "Users can insert their RentProof case" on public.rentproof_cases;
create policy "Users can insert their RentProof case"
on public.rentproof_cases
for insert
to authenticated
with check (auth.uid() = user_id);

drop policy if exists "Users can update their RentProof case" on public.rentproof_cases;
create policy "Users can update their RentProof case"
on public.rentproof_cases
for update
to authenticated
using (auth.uid() = user_id)
with check (auth.uid() = user_id);

insert into storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
values ('leases', 'leases', false, 10485760, array['application/pdf'])
on conflict (id) do update
set public = excluded.public,
    file_size_limit = excluded.file_size_limit,
    allowed_mime_types = excluded.allowed_mime_types;

drop policy if exists "Users can read their lease PDFs" on storage.objects;
create policy "Users can read their lease PDFs"
on storage.objects
for select
to authenticated
using (
  bucket_id = 'leases'
  and lower((storage.foldername(name))[1]) = auth.uid()::text
);

drop policy if exists "Users can upload their lease PDFs" on storage.objects;
create policy "Users can upload their lease PDFs"
on storage.objects
for insert
to authenticated
with check (
  bucket_id = 'leases'
  and lower((storage.foldername(name))[1]) = auth.uid()::text
);

drop policy if exists "Users can replace their lease PDFs" on storage.objects;
create policy "Users can replace their lease PDFs"
on storage.objects
for update
to authenticated
using (
  bucket_id = 'leases'
  and lower((storage.foldername(name))[1]) = auth.uid()::text
)
with check (
  bucket_id = 'leases'
  and lower((storage.foldername(name))[1]) = auth.uid()::text
);

drop policy if exists "Users can delete their lease PDFs" on storage.objects;
create policy "Users can delete their lease PDFs"
on storage.objects
for delete
to authenticated
using (
  bucket_id = 'leases'
  and lower((storage.foldername(name))[1]) = auth.uid()::text
);
