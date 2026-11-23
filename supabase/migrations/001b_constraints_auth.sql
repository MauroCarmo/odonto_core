-- ============================================================================
-- MIGRATION: 001b_constraints_auth.sql
-- DESCRIÇÃO: Constraints de integridade e sanitização na RPC de Onboarding.
-- ============================================================================

-- 1. Constraints nas tabelas
alter table public.clinicas
  add constraint clinicas_nome_min_len check (char_length(trim(nome)) >= 3),
  add constraint clinicas_cor_hex_valida check (cor_primaria ~* '^#[0-9a-f]{6}$');

alter table public.dentistas
  add constraint dentistas_nome_min_len check (char_length(trim(nome)) >= 3),
  add constraint dentistas_cro_formato check (cro ~* '^CRO-[A-Z]{2}\s[0-9]{3,7}$'),
  add constraint dentistas_telefone_min_len check (char_length(regexp_replace(telefone_consultorio, '\D', '', 'g')) between 10 and 11),
  add constraint dentistas_especialidades_nao_vazia check (cardinality(especialidades) >= 1);

-- 2. Atualiza a RPC de Onboarding para sanitizar os dados antes de gravar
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
  v_cro_normalizado text;
begin
  if auth.uid() is null then
    raise exception 'Usuário não autenticado.';
  end if;

  if exists (select 1 from public.dentistas where user_id = auth.uid()) then
    raise exception 'Este usuário já possui um consultório cadastrado.';
  end if;

  -- Garante prefixo "CRO-" único e caixa alta mesmo se vier sem prefixo
  v_cro_normalizado := upper(trim(p_cro));
  if v_cro_normalizado not like 'CRO-%' then
    v_cro_normalizado := 'CRO-' || v_cro_normalizado;
  end if;

  insert into public.clinicas (nome, cor_primaria, status_assinatura)
  values (
    trim(p_nome_clinica),
    coalesce(nullif(upper(trim(p_cor_primaria)), ''), '#0D9488'),
    'ativo'
  )
  returning id into v_clinica_id;

  insert into public.dentistas (
    user_id, clinica_id, nome, cro, endereco_consultorio, telefone_consultorio, especialidades
  ) values (
    auth.uid(),
    v_clinica_id,
    trim(p_nome_dentista),
    v_cro_normalizado,
    trim(p_endereco),
    trim(p_telefone),
    p_especialidades
  );

  return v_clinica_id;
end;
$$;