-- Vinti e persi: tavoli condivisi.
-- Chi conosce il codice del tavolo (inviato nell'intestazione x-tavolo) vede e modifica solo quel tavolo.
-- Nessuno puo' elencare i tavoli degli altri.

create or replace function public.tavolo_richiesto() returns text
language sql stable set search_path = '' as $$
  select coalesce(nullif(current_setting('request.headers', true), '')::json ->> 'x-tavolo', '')
$$;

create table if not exists public.tavoli (
  codice text primary key check (codice ~ '^[A-Z0-9]{6,12}$'),
  giocatori jsonb not null default '[]'::jsonb
    check (jsonb_typeof(giocatori) = 'array' and jsonb_array_length(giocatori) <= 60),
  creato bigint not null default 0
);

create table if not exists public.partite (
  tavolo text not null references public.tavoli(codice) on delete cascade,
  id text not null check (length(id) between 1 and 40),
  p text not null check (length(p) between 1 and 24),
  g text not null check (length(g) between 1 and 40),
  a double precision not null check (a > -100000 and a < 100000),
  d text not null check (d ~ '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'),
  n text not null default '' check (length(n) <= 80),
  t bigint not null default 0,
  primary key (tavolo, id)
);

alter table public.tavoli enable row level security;
alter table public.partite enable row level security;

drop policy if exists "solo il proprio tavolo" on public.tavoli;
create policy "solo il proprio tavolo" on public.tavoli for all to anon
  using (codice = public.tavolo_richiesto())
  with check (codice = public.tavolo_richiesto());

drop policy if exists "solo il proprio tavolo" on public.partite;
create policy "solo il proprio tavolo" on public.partite for all to anon
  using (tavolo = public.tavolo_richiesto())
  with check (tavolo = public.tavolo_richiesto());

revoke all on public.tavoli, public.partite from anon, authenticated;
grant select, insert, update on public.tavoli to anon;
grant select, insert, update, delete on public.partite to anon;
grant execute on function public.tavolo_richiesto() to anon;
