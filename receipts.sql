-- جداول التوريدات (شغّله مرة واحدة في Supabase ← SQL Editor)
create table if not exists public.receipts(
  id uuid primary key default gen_random_uuid(),
  receipt_no bigint generated always as identity,
  supplier text, invoice_ref text, notes text,
  created_by uuid default auth.uid(),
  created_at timestamptz not null default now()
);
create table if not exists public.receipt_items(
  id uuid primary key default gen_random_uuid(),
  receipt_id uuid not null references public.receipts(id) on delete cascade,
  material_id uuid,
  material_name text not null,
  quantity numeric not null check (quantity > 0),
  unit text,
  unit_price numeric not null default 0
);
alter table public.receipts enable row level security;
alter table public.receipt_items enable row level security;

create or replace function public.mf_can_stock() returns boolean
language sql stable security definer set search_path = public as $$
  select exists(select 1 from public.profiles p
    where p.id = auth.uid() and p.is_active
      and (p.role = 'owner'
        or coalesce((p.permissions->>'manage_inventory')::boolean,false)
        or coalesce((p.permissions->>'manage_purchasing')::boolean,false)));
$$;

drop policy if exists receipts_sel on public.receipts;
drop policy if exists receipts_ins on public.receipts;
drop policy if exists receipt_items_sel on public.receipt_items;
drop policy if exists receipt_items_ins on public.receipt_items;
create policy receipts_sel on public.receipts for select to authenticated using (public.mf_can_stock());
create policy receipts_ins on public.receipts for insert to authenticated with check (public.mf_can_stock());
create policy receipt_items_sel on public.receipt_items for select to authenticated using (public.mf_can_stock());
create policy receipt_items_ins on public.receipt_items for insert to authenticated with check (public.mf_can_stock());
grant select, insert on public.receipts, public.receipt_items to authenticated;
