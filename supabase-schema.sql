-- =====================================================================
-- Controle de Devoluções ao Estoque — estrutura do banco (Supabase)
-- Já aplicado em 2026-12-16 no projeto "Sistema Análise G5 - Processamento - Pautas"
-- (ref dsxotthnlhlsblorlvxe) pelas migrações "devolucoes_schema_inicial" e
-- "devolucoes_status_excluido".
-- Tudo fica na pasta (schema) "devolucoes"; nada no schema public é tocado.
-- Depois de rodar, liberar o schema em Settings → Data API → Exposed schemas
-- (ACRESCENTAR "devolucoes", mantendo "public" na lista). Não marcar as tabelas
-- em "Exposed tables": isso daria acesso geral, inclusive para apagar.
-- =====================================================================

create schema if not exists devolucoes;

create table if not exists devolucoes.movimentos (
  id uuid primary key default gen_random_uuid(),
  numero text not null,
  loja text,
  inicio timestamptz not null,
  fim timestamptz,
  colaborador text not null,
  quantidade integer,
  observacoes text,
  -- "excluido" = removido pelo botão Excluir (fica guardado para auditoria); "cancelado" = valor antigo equivalente
  status text not null default 'andamento' check (status in ('andamento','finalizado','cancelado','excluido')),
  criado_em timestamptz not null default now(),
  criado_por text,
  atualizado_em timestamptz,
  atualizado_por text,
  finalizado_em timestamptz,
  finalizado_por text,
  cancelado_motivo text      -- motivo da exclusão
);
-- impede número de movimento duplicado entre os ativos (ignora maiúsculas e espaços);
-- um movimento excluído libera o número para ser cadastrado de novo
create unique index if not exists movimentos_numero_uk on devolucoes.movimentos (upper(trim(numero))) where status not in ('excluido','cancelado');

create table if not exists devolucoes.erros (
  id uuid primary key default gen_random_uuid(),
  movimento_id uuid not null references devolucoes.movimentos(id),
  numero_movimento text not null,
  data_identificacao date not null,
  colaborador_envio text not null,
  tipos text[] not null,
  descricao text,
  responsavel text not null,
  loja text,
  criado_em timestamptz not null default now(),
  criado_por text,
  excluido boolean not null default false,
  excluido_em timestamptz,
  excluido_por text,
  excluido_motivo text
);
create index if not exists erros_mov_idx on devolucoes.erros (movimento_id);

create table if not exists devolucoes.auditoria (
  id uuid primary key default gen_random_uuid(),
  tabela text not null,
  registro_id uuid,
  numero_movimento text,
  acao text not null,
  usuario text,
  quando timestamptz not null default now(),
  antes jsonb,
  depois jsonb,
  motivo text
);
create index if not exists auditoria_reg_idx on devolucoes.auditoria (registro_id);

create table if not exists devolucoes.relatorios (
  id uuid primary key default gen_random_uuid(),
  tipo text not null,
  referencia text,
  titulo text,
  filtros jsonb,
  gerado_em timestamptz not null default now(),
  gerado_por text
);

create table if not exists devolucoes.config (
  chave text primary key,
  valor jsonb,
  atualizado_em timestamptz not null default now()
);

-- acesso: só usuários logados; sem DELETE em nada; auditoria só leitura e inclusão
grant usage on schema devolucoes to authenticated;
grant select, insert, update on devolucoes.movimentos, devolucoes.erros, devolucoes.relatorios, devolucoes.config to authenticated;
grant select, insert on devolucoes.auditoria to authenticated;

alter table devolucoes.movimentos enable row level security;
alter table devolucoes.erros      enable row level security;
alter table devolucoes.auditoria  enable row level security;
alter table devolucoes.relatorios enable row level security;
alter table devolucoes.config     enable row level security;

do $$
declare t text;
begin
  foreach t in array array['movimentos','erros','relatorios','config'] loop
    execute format('create policy %I on devolucoes.%I for select to authenticated using (true)', t||'_sel', t);
    execute format('create policy %I on devolucoes.%I for insert to authenticated with check (true)', t||'_ins', t);
    execute format('create policy %I on devolucoes.%I for update to authenticated using (true) with check (true)', t||'_upd', t);
  end loop;
end $$;
create policy auditoria_sel on devolucoes.auditoria for select to authenticated using (true);
create policy auditoria_ins on devolucoes.auditoria for insert to authenticated with check (true);
