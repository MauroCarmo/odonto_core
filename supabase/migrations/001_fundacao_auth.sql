-- ============================================================================
-- MIGRATION: 001_fundacao_auth.sql
-- DESCRIÇÃO: Fundação Multi-Tenant (Clínicas + Dentistas), White-Label,
--            Storage de Logos, RLS e RPC de Onboarding.
-- AUTOR: Mauro Carmo
-- DATA: 2026-11-23
-- ============================================================================

create extension if not exists "uuid-ossp";

-- ----------------------------------------------------------------------------
-- 1. TABELA DE CLÍNICAS (Isolamento Multi-Tenant e White-Label)
-- ----------------------------------------------------------------------------
create table public.clinicas (
  id uuid primary key default uuid_generate_v4(),
  nome text not null,
  cor_primaria text not null default '#0D9488',
  logo_url text,
  status_assinatura text not null default 'ativo'
    check (status_assinatura in ('ativo', 'trial', 'bloqueado')),
  data_vencimento timestamptz,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.clinicas is 'Tabela raiz de isolamento multi-tenant e identidade visual do consultório.';
comment on column public.clinicas.cor_primaria is 'Cor hexadecimal escolhida pela dentista para o tema dinâmico do app.';
comment on column public.clinicas.status_assinatura is 'Controla o bloqueio de acesso: ativo, trial ou bloqueado.';

-- ----------------------------------------------------------------------------
-- 2. TABELA DE DENTISTAS (Perfil Profissional vinculado ao auth.users)
-- ----------------------------------------------------------------------------
create table public.dentistas (
  id uuid primary key default uuid_generate_v4(),
  user_id uuid not null unique references auth.users(id) on delete cascade,
  clinica_id uuid not null references public.clinicas(id) on delete cascade,
  nome text not null,
  cro text not null,
  endereco_consultorio text not null,
  telefone_consultorio text not null,
  especialidades text[] not null default '{}',
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

comment on table public.dentistas is 'Dados profissionais e de carimbo do cirurgião-dentista.';

-- ----------------------------------------------------------------------------
-- 3. ROW LEVEL SECURITY (RLS)
-- ----------------------------------------------------------------------------
alter table public.clinicas enable row level security;
alter table public.dentistas enable row level security;

create policy "Dentista visualiza propria clinica"
  on public.clinicas for select
  using (
    id in (select clinica_id from public.dentistas where user_id = auth.uid())
  );

create policy "Dentista atualiza propria clinica"
  on public.clinicas for update
  using (
    id in (select clinica_id from public.dentistas where user_id = auth.uid())
  );

create policy "Dentista gerencia proprio perfil"
  on public.dentistas for all
  using (user_id = auth.uid())
  with check (user_id = auth.uid());

-- ----------------------------------------------------------------------------
-- 4. RPC DE ONBOARDING (Cria Clínica + Dentista em transação única)
-- ----------------------------------------------------------------------------
create or replace function public.cadastrar_consultorio_inicial(
  p_nome_clinica text,
  p_cor_primaria text,
  p_nome_dentista text,
  p_cro text,
  p_endereco text,
  p_telefone text,
  p_especialidades text[]
) returns uuid
language plpgsql
security definer
set search_path = public
as $$
declare
  v_clinica_id uuid;
begin
  if auth.uid() is null then
    raise exception 'Usuário não autenticado.';
  end if;

  if exists (select 1 from public.dentistas where user_id = auth.uid()) then
    raise exception 'Este usuário já possui um consultório cadastrado.';
  end if;

  insert into public.clinicas (nome, cor_primaria, status_assinatura)
  values (p_nome_clinica, coalesce(nullif(p_cor_primaria, ''), '#0D9488'), 'ativo')
  returning id into v_clinica_id;

  insert into public.dentistas (
    user_id, clinica_id, nome, cro, endereco_consultorio, telefone_consultorio, especialidades
  ) values (
    auth.uid(), v_clinica_id, p_nome_dentista, p_cro, p_endereco, p_telefone, p_especialidades
  );

  return v_clinica_id;
end;
$$;

-- ----------------------------------------------------------------------------
-- 5. STORAGE PARA LOGOS DOS CONSULTÓRIOS
-- ----------------------------------------------------------------------------
insert into storage.buckets (id, name, public)
values ('logos_clinicas', 'logos_clinicas', true)
on conflict (id) do nothing;

create policy "Logos sao publicas para leitura"
  on storage.objects for select
  using (bucket_id = 'logos_clinicas');

create policy "Usuario autenticado sobe logo na propria pasta"
  on storage.objects for insert
  with check (
    bucket_id = 'logos_clinicas'
    and auth.role() = 'authenticated'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

  -- Garante permissões de acesso aos roles do Supabase nas tabelas públicas
grant usage on schema public to anon, authenticated;
grant select, insert, update, delete on table public.clinicas to authenticated;
grant select, insert, update, delete on table public.dentistas to authenticated;
grant execute on function public.cadastrar_consultorio_inicial to authenticated;