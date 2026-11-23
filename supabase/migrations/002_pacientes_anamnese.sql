-- ============================================================================
-- MIGRATION: 002_pacientes_anamnese.sql
-- DESCRIÇÃO: Cadastro de Pacientes e Ficha de Anamnese Multi-Tenant.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. TABELA DE PACIENTES
-- ----------------------------------------------------------------------------
create table public.pacientes (
  id uuid primary key default uuid_generate_v4(),
  clinica_id uuid not null references public.clinicas(id) on delete cascade,
  nome text not null,
  cpf text,
  data_nascimento date,
  telefone text not null,
  email text,
  endereco text,
  observacoes_gerais text,
  ativo boolean not null default true,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),

  -- Constraints de integridade
  constraint pacientes_nome_min_len check (char_length(trim(nome)) >= 3),
  constraint pacientes_cpf_formato check (cpf is null or cpf ~ '^[0-9]{11}$'),
  constraint pacientes_telefone_min_len check (char_length(regexp_replace(telefone, '\D', '', 'g')) between 10 and 11)
);

-- Impede CPF duplicado dentro da mesma clínica (ignora nulos)
create unique index idx_pacientes_clinica_cpf
  on public.pacientes (clinica_id, cpf)
  where cpf is not null;

-- Índice para busca rápida por nome dentro da clínica
create index idx_pacientes_clinica_nome
  on public.pacientes (clinica_id, nome);

comment on table public.pacientes is 'Cadastro de pacientes isolado por clínica (multi-tenant).';

-- ----------------------------------------------------------------------------
-- 2. TABELA DE ANAMNESE (1 ficha ativa/histórica por paciente)
-- ----------------------------------------------------------------------------
create table public.anamneses (
  id uuid primary key default uuid_generate_v4(),
  clinica_id uuid not null references public.clinicas(id) on delete cascade,
  paciente_id uuid not null unique references public.pacientes(id) on delete cascade,
  queixa_principal text,
  alergias text,
  medicamentos_em_uso text,
  condicoes_sistemicas text[] not null default '{}',
  gestante boolean not null default false,
  fumante boolean not null default false,
  sangramento_excessivo boolean not null default false,
  problemas_anestesia boolean not null default false,
  respostas_extras jsonb not null default '{}'::jsonb,
  observacoes_clinicas text,
  updated_at timestamptz not null default now()
);

comment on table public.anamneses is 'Ficha de anamnese odontológica com alertas de risco clínico.';

-- ----------------------------------------------------------------------------
-- 3. ROW LEVEL SECURITY (RLS)
-- ----------------------------------------------------------------------------
alter table public.pacientes enable row level security;
alter table public.anamneses enable row level security;

create policy "Clinica gerencia proprios pacientes"
  on public.pacientes for all
  using (
    clinica_id in (select clinica_id from public.dentistas where user_id = auth.uid())
  )
  with check (
    clinica_id in (select clinica_id from public.dentistas where user_id = auth.uid())
  );

create policy "Clinica gerencia proprias anamneses"
  on public.anamneses for all
  using (
    clinica_id in (select clinica_id from public.dentistas where user_id = auth.uid())
  )
  with check (
    clinica_id in (select clinica_id from public.dentistas where user_id = auth.uid())
  );

-- ----------------------------------------------------------------------------
-- 4. PERMISSÕES DE ACESSO (GRANT)
-- ----------------------------------------------------------------------------
grant select, insert, update, delete on table public.pacientes to authenticated;
grant select, insert, update, delete on table public.anamneses to authenticated;