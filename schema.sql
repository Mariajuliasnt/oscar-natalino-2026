-- Oscar Natalino 2026: execute este script no SQL Editor do Supabase.
create extension if not exists pgcrypto;

create table if not exists public.categories (
  id uuid primary key default gen_random_uuid(),
  name text not null,
  description text,
  sort_order integer not null default 0,
  active boolean not null default true
);
create table if not exists public.nominees (
  id uuid primary key default gen_random_uuid(),
  category_id uuid not null references public.categories(id) on delete cascade,
  name text not null,
  photo_url text,
  sort_order integer not null default 0,
  active boolean not null default true
);
create table if not exists public.ballots (
  id uuid primary key default gen_random_uuid(),
  voter_name text not null,
  voter_name_normalized text not null unique,
  created_at timestamptz not null default now()
);
create table if not exists public.ballot_choices (
  id uuid primary key default gen_random_uuid(),
  ballot_id uuid not null references public.ballots(id) on delete cascade,
  category_id uuid not null references public.categories(id),
  nominee_id uuid not null references public.nominees(id),
  unique(ballot_id, category_id)
);
create table if not exists public.oscar_admins (
  user_id uuid primary key references auth.users(id) on delete cascade
);

alter table public.categories enable row level security;
alter table public.nominees enable row level security;
alter table public.ballots enable row level security;
alter table public.ballot_choices enable row level security;
alter table public.oscar_admins enable row level security;

drop policy if exists "Public can read active categories" on public.categories;
create policy "Public can read active categories" on public.categories for select to anon, authenticated using (active = true);
drop policy if exists "Public can read active nominees" on public.nominees;
create policy "Public can read active nominees" on public.nominees for select to anon, authenticated using (active = true);

drop policy if exists "Admins read ballots" on public.ballots;
create policy "Admins read ballots" on public.ballots for select to authenticated
using (exists (select 1 from public.oscar_admins a where a.user_id = auth.uid()));
drop policy if exists "Admins read choices" on public.ballot_choices;
create policy "Admins read choices" on public.ballot_choices for select to authenticated
using (exists (select 1 from public.oscar_admins a where a.user_id = auth.uid()));
drop policy if exists "Admins read admin list" on public.oscar_admins;
create policy "Admins read admin list" on public.oscar_admins for select to authenticated
using (user_id = auth.uid());

create or replace function public.submit_oscar_ballot(p_voter_name text, p_votes jsonb)
returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_ballot_id uuid;
  v_name text := regexp_replace(lower(trim(coalesce(p_voter_name,''))), '\s+', ' ', 'g');
  v_expected integer;
  v_submitted integer;
  v_item jsonb;
  v_category uuid;
  v_nominee uuid;
begin
  if length(v_name) < 2 or length(v_name) > 60 then
    raise exception 'Informe um nome válido (2 a 60 caracteres).';
  end if;
  if jsonb_typeof(p_votes) <> 'array' then
    raise exception 'Formato de votação inválido.';
  end if;

  select count(*) into v_expected from public.categories where active = true;
  select count(*) into v_submitted from jsonb_array_elements(p_votes);
  if v_expected = 0 or v_submitted <> v_expected then
    raise exception 'A votação precisa conter uma escolha para cada categoria ativa.';
  end if;

  insert into public.ballots(voter_name, voter_name_normalized)
  values (trim(p_voter_name), v_name)
  returning id into v_ballot_id;

  for v_item in select * from jsonb_array_elements(p_votes) loop
    v_category := (v_item->>'category_id')::uuid;
    v_nominee := (v_item->>'nominee_id')::uuid;
    if not exists (
      select 1 from public.nominees n
      join public.categories c on c.id = n.category_id
      where n.id = v_nominee and n.category_id = v_category
        and n.active = true and c.active = true
    ) then
      raise exception 'Indicado inválido para uma das categorias.';
    end if;
    insert into public.ballot_choices(ballot_id, category_id, nominee_id)
    values (v_ballot_id, v_category, v_nominee);
  end loop;
  return v_ballot_id;
end;
$$;

revoke all on function public.submit_oscar_ballot(text,jsonb) from public;
grant execute on function public.submit_oscar_ballot(text,jsonb) to anon, authenticated;

-- Categorias e indicados iniciais de exemplo: substitua pelos nomes reais.
insert into public.categories(name,description,sort_order) values
('Espírito Natalino','Quem mais entrou no clima de Natal?',1),
('Alegria da Equipe','Quem sempre melhora o clima do time?',2),
('Mestre das Soluções','Quem sempre aparece com uma solução?',3),
('Destaque do Ano','Quem merece um reconhecimento especial?',4);

-- Indicados demonstrativos. Altere os nomes e fotos no Table Editor do Supabase.
insert into public.nominees(category_id,name,sort_order)
select c.id, n.name, n.pos
from public.categories c
cross join (values ('Indicado(a) 1',1),('Indicado(a) 2',2),('Indicado(a) 3',3)) as n(name,pos)
where c.name in ('Espírito Natalino','Alegria da Equipe','Mestre das Soluções','Destaque do Ano');

-- Importante: a conta de administrador deve ser criada no Authentication > Users.
-- Depois, copie o UUID do usuário e execute:
-- insert into public.oscar_admins(user_id) values ('UUID-DA-CONTA-ADMIN');
