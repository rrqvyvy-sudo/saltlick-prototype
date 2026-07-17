-- ═══════════════════════════════════════════════════════════════════
-- SIIA Studio — skema Supabase untuk prototype spatial menu
-- Dipakai bersama oleh BOY'N'COW (BNC-) dan SALTLICK (SLK-).
-- Cukup jalankan SEKALI di satu project Supabase (SQL Editor → Run).
--
-- Akses: sama terbukanya seperti PocketBase lama (tanpa login), supaya
-- halaman kasir (admin.html) langsung jalan begitu dibuka.
--   - Customer kirim order  → fungsi create_order
--   - Customer cek status   → fungsi order_status
--   - Customer bayar        → fungsi confirm_payment
--   - Kasir baca + ubah status order → langsung ke tabel orders
--
-- CATATAN KEAMANAN (untuk produksi nanti, bukan blocker demo):
-- tanpa login, siapa pun yang tahu URL admin.html bisa melihat order.
-- Kalau nanti perlu dikunci, cukup ganti "to anon, authenticated"
-- menjadi "to authenticated" di policy bawah + tambah login di UI.
-- ═══════════════════════════════════════════════════════════════════

-- ── Tabel ──────────────────────────────────────────────────────────
create table if not exists public.orders (
  id               uuid primary key default gen_random_uuid(),
  created          timestamptz not null default now(),
  venue            text not null check (venue in ('boyncow','saltlick')),
  order_number     text not null unique,
  table_number     text not null default '00',
  customer_name    text not null default 'Guest',
  customer_phone   text not null default '',
  special_requests text not null default '',
  status           text not null default 'pending'
                   check (status in ('pending','preparing','ready','completed','cancelled')),
  payment_status   text not null default 'pending',
  subtotal         numeric not null default 0,
  tax              numeric not null default 0,
  total            numeric not null default 0,
  items            jsonb   not null default '[]'::jsonb
);

create table if not exists public.order_tracking (
  id             uuid primary key default gen_random_uuid(),
  created        timestamptz not null default now(),
  order_id       uuid not null references public.orders(id) on delete cascade,
  current_status text  not null default 'pending',
  status_history jsonb not null default '[]'::jsonb
);

create index if not exists orders_venue_created_idx on public.orders (venue, created desc);
create index if not exists order_tracking_order_idx on public.order_tracking (order_id);

-- ── Row Level Security ─────────────────────────────────────────────
alter table public.orders         enable row level security;
alter table public.order_tracking enable row level security;

-- Halaman kasir membaca daftar order & mengubah statusnya.
drop policy if exists "kasir reads orders" on public.orders;
create policy "kasir reads orders" on public.orders
  for select to anon, authenticated
  using (true);

-- Hanya kolom status yang wajar diubah kasir. INSERT sengaja TIDAK
-- diberikan: order hanya boleh lahir lewat create_order, supaya
-- order_number & jejak tracking selalu konsisten.
drop policy if exists "kasir updates status" on public.orders;
create policy "kasir updates status" on public.orders
  for update to anon, authenticated
  using (true)
  with check (true);

drop policy if exists "kasir reads tracking" on public.order_tracking;
create policy "kasir reads tracking" on public.order_tracking
  for select to anon, authenticated
  using (true);

-- ── Fungsi: customer kirim order ───────────────────────────────────
-- SECURITY DEFINER = jalan dengan hak pemilik, jadi bisa menulis ke
-- tabel meski anon tidak punya akses tabel. Hanya mengembalikan id +
-- order_number, bukan isi tabel.
create or replace function public.create_order(p jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  new_id  uuid;
  new_num text;
  v_venue text := p ->> 'venue';
begin
  if v_venue not in ('boyncow','saltlick') then
    raise exception 'venue tidak valid';
  end if;

  insert into public.orders (
    venue, order_number, table_number, customer_name, customer_phone,
    special_requests, status, payment_status, subtotal, tax, total, items
  ) values (
    v_venue,
    coalesce(p ->> 'order_number', ''),
    coalesce(p ->> 'table_number', '00'),
    coalesce(p ->> 'customer_name', 'Guest'),
    coalesce(p ->> 'customer_phone', ''),
    coalesce(p ->> 'special_requests', ''),
    'pending',
    'pending',
    coalesce((p ->> 'subtotal')::numeric, 0),
    coalesce((p ->> 'tax')::numeric, 0),
    coalesce((p ->> 'total')::numeric, 0),
    coalesce(p -> 'items', '[]'::jsonb)
  )
  returning id, order_number into new_id, new_num;

  insert into public.order_tracking (order_id, current_status, status_history)
  values (new_id, 'pending',
          jsonb_build_array(jsonb_build_object('status','pending','time', now())));

  return jsonb_build_object('id', new_id, 'order_number', new_num);
end;
$$;

-- ── Fungsi: customer cek status ordernya ───────────────────────────
-- Hanya mengembalikan status (bukan data customer lain), dan hanya
-- kalau id-nya tepat — jadi tidak bisa dipakai menyisir isi tabel.
create or replace function public.order_status(p_id uuid)
returns text
language sql
security definer
set search_path = public
as $$
  select status from public.orders where id = p_id;
$$;

-- ── Fungsi: customer konfirmasi sudah bayar ────────────────────────
-- Hanya boleh mengubah payment_status, tidak bisa menyentuh field lain
-- (mis. total atau status dapur). Aman dipanggil dari HP customer.
create or replace function public.confirm_payment(p_id uuid)
returns void
language sql
security definer
set search_path = public
as $$
  update public.orders set payment_status = 'completed' where id = p_id;
$$;

-- ── Hak akses fungsi ───────────────────────────────────────────────
revoke all on function public.create_order(jsonb)    from public, anon, authenticated;
revoke all on function public.order_status(uuid)     from public, anon, authenticated;
revoke all on function public.confirm_payment(uuid)  from public, anon, authenticated;
grant execute on function public.create_order(jsonb)   to anon, authenticated;
grant execute on function public.order_status(uuid)    to anon, authenticated;
grant execute on function public.confirm_payment(uuid) to anon, authenticated;
