-- ============================================================================
-- MIGRATION: 002b_assinatura_anamnese.sql
-- DESCRIÇÃO: Versionamento imutável, Hash SHA-256 e Auditoria (Lei 14.063/2020)
-- ============================================================================

create extension if not exists "pgcrypto";

-- 1. Remove restrição de 1 única anamnese para permitir histórico versionado
alter table public.anamneses
  drop constraint if exists anamneses_paciente_id_key;

-- 2. Adiciona campos de versionamento, contato de emergência e prova criptográfica
alter table public.anamneses
  add column if not exists versao integer not null default 1,
  add column if not exists contato_emergencia text,
  add column if not exists assinatura_base64 text,
  add column if not exists assinado_em timestamptz,
  add column if not exists assinatura_hash text,
  add column if not exists auditoria_assinatura jsonb;

create index if not exists idx_anamneses_paciente_versao
  on public.anamneses (paciente_id, versao desc);

-- 3. Trigger que impede qualquer alteração ou exclusão de anamnese já assinada
create or replace function public.proteger_anamnese_assinada()
returns trigger
language plpgsql
as $$
begin
  if old.assinatura_hash is not null then
    raise exception 'Violação de integridade: Anamnese já assinada eletronicamente não pode ser alterada ou excluída. Crie uma nova versão.';
  end if;
  if tg_op = 'DELETE' then
    return old;
  end if;
  return new;
end;
$$;

drop trigger if exists trg_proteger_anamnese_assinada on public.anamneses;
create trigger trg_proteger_anamnese_assinada
  before update or delete on public.anamneses
  for each row
  execute function public.proteger_anamnese_assinada();

-- 4. RPC segura que sela a assinatura com timestamp do servidor + Hash SHA-256
create or replace function public.assinar_anamnese(
  p_anamnese_id uuid,
  p_assinatura_base64 text,
  p_texto_declaracao text,
  p_metadados_dispositivo jsonb default '{}'::jsonb
) returns public.anamneses
language plpgsql
security definer
set search_path = public
as $$
declare
  v_registro public.anamneses;
  v_paciente public.pacientes;
  v_agora timestamptz := now();
  v_payload_hash text;
  v_hash text;
begin
  if auth.uid() is null then
    raise exception 'Usuário não autenticado.';
  end if;

  select * into v_registro
  from public.anamneses
  where id = p_anamnese_id
    and clinica_id in (select clinica_id from public.dentistas where user_id = auth.uid());

  if not found then
    raise exception 'Ficha de anamnese não encontrada ou sem permissão.';
  end if;

  if v_registro.assinatura_hash is not null then
    raise exception 'Esta ficha já está assinada e selada.';
  end if;

  select * into v_paciente from public.pacientes where id = v_registro.paciente_id;

  -- Monta o conteúdo canônico para cálculo do SHA-256
  v_payload_hash := concat_ws('|',
    v_registro.id::text,
    v_registro.clinica_id::text,
    v_registro.paciente_id::text,
    coalesce(v_paciente.nome, ''),
    coalesce(v_paciente.cpf, ''),
    coalesce(v_registro.queixa_principal, ''),
    coalesce(v_registro.alergias, ''),
    coalesce(v_registro.medicamentos_em_uso, ''),
    array_to_string(v_registro.condicoes_sistemicas, ','),
    v_registro.gestante::text,
    v_registro.fumante::text,
    v_registro.sangramento_excessivo::text,
    v_registro.problemas_anestesia::text,
    coalesce(v_registro.contato_emergencia, ''),
    coalesce(v_registro.observacoes_clinicas, ''),
    p_texto_declaracao,
    v_agora::text,
    digest(p_assinatura_base64, 'sha256')::text
  );

  v_hash := encode(digest(v_payload_hash, 'sha256'), 'hex');

  update public.anamneses
  set
    assinatura_base64 = p_assinatura_base64,
    assinado_em = v_agora,
    assinatura_hash = v_hash,
    auditoria_assinatura = jsonb_build_object(
      'lei_referencia', 'Lei 14.063/2020 - Assinatura Eletrônica Auditável',
      'algoritmo_integridade', 'SHA-256',
      'assinado_em_utc', v_agora,
      'coletado_por_user_id', auth.uid(),
      'paciente_nome', v_paciente.nome,
      'paciente_cpf', v_paciente.cpf,
      'texto_declaracao_aceita', p_texto_declaracao,
      'dispositivo', p_metadados_dispositivo
    ),
    updated_at = v_agora
  where id = p_anamnese_id
  returning * into v_registro;

  return v_registro;
end;
$$;

grant execute on function public.assinar_anamnese to authenticated;

create extension if not exists "pgcrypto" with schema extensions;

create or replace function public.assinar_anamnese(
  p_anamnese_id uuid,
  p_assinatura_base64 text,
  p_texto_declaracao text,
  p_metadados_dispositivo jsonb default '{}'::jsonb
) returns public.anamneses
language plpgsql
security definer
set search_path = public, extensions
as $$
declare
  v_registro public.anamneses;
  v_paciente public.pacientes;
  v_agora timestamptz := now();
  v_payload_hash text;
  v_hash text;
begin
  if auth.uid() is null then
    raise exception 'Usuário não autenticado.';
  end if;

  select * into v_registro
  from public.anamneses
  where id = p_anamnese_id
    and clinica_id in (select clinica_id from public.dentistas where user_id = auth.uid());

  if not found then
    raise exception 'Ficha de anamnese não encontrada ou sem permissão.';
  end if;

  if v_registro.assinatura_hash is not null then
    raise exception 'Esta ficha já está assinada e selada.';
  end if;

  select * into v_paciente from public.pacientes where id = v_registro.paciente_id;

  -- Monta o conteúdo canônico para cálculo do SHA-256
  v_payload_hash := concat_ws('|',
    v_registro.id::text,
    v_registro.clinica_id::text,
    v_registro.paciente_id::text,
    coalesce(v_paciente.nome, ''),
    coalesce(v_paciente.cpf, ''),
    coalesce(v_registro.queixa_principal, ''),
    coalesce(v_registro.alergias, ''),
    coalesce(v_registro.medicamentos_em_uso, ''),
    array_to_string(v_registro.condicoes_sistemicas, ','),
    v_registro.gestante::text,
    v_registro.fumante::text,
    v_registro.sangramento_excessivo::text,
    v_registro.problemas_anestesia::text,
    coalesce(v_registro.contato_emergencia, ''),
    coalesce(v_registro.observacoes_clinicas, ''),
    p_texto_declaracao,
    v_agora::text,
    encode(digest(p_assinatura_base64::bytea, 'sha256'), 'hex')
  );

  v_hash := encode(digest(v_payload_hash::bytea, 'sha256'), 'hex');

  update public.anamneses
  set
    assinatura_base64 = p_assinatura_base64,
    assinado_em = v_agora,
    assinatura_hash = v_hash,
    auditoria_assinatura = jsonb_build_object(
      'lei_referencia', 'Lei 14.063/2020 - Assinatura Eletrônica Auditável',
      'algoritmo_integridade', 'SHA-256',
      'assinado_em_utc', v_agora,
      'coletado_por_user_id', auth.uid(),
      'paciente_nome', v_paciente.nome,
      'paciente_cpf', v_paciente.cpf,
      'texto_declaracao_aceita', p_texto_declaracao,
      'dispositivo', p_metadados_dispositivo
    ),
    updated_at = v_agora
  where id = p_anamnese_id
  returning * into v_registro;

  return v_registro;
end;
$$;

grant execute on function public.assinar_anamnese to authenticated;
notify pgrst, 'reload schema';