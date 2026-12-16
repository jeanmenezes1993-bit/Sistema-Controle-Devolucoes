-- =====================================================================
-- Controle de DevoluÃ§Ãµes ao Estoque â€” estrutura do banco (Supabase)
-- JÃ¡ aplicado em 2026-12-16 no projeto "Sistema AnÃ¡lise G5 - Processamento - Pautas"
-- (ref dsxotthnlhlsblorlvxe) como a migraÃ§Ã£o "devolucoes_schema_inicial".
-- Tudo fica na pasta (schema) "devolucoes"; nada no schema public Ã© tocado.
-- Depois de rodar, liberar o schema em Settings â†’ API â†’ Exposed schemas
-- (ACRESCENTAR "devolucoes", mantendo "public" na lista).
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
  status text not null default 'andamento' check (status in ('andamento','finalizado','cancelado','excluido')),
  criado_em timestamptz not null default now(),
  criado_por text,
  atualizado_em timestamptz,
  atualizado_por text,
  finalizado_em timestamptz,
  finalizado_por text,
  cancelado_motivo text
);
-- impede nÃºmero de movimento duplicado (ignora maiÃºsculas e espaÃ§os nas pontas)
create unique index if not exists movimentos_numero_uk on devolucoes.movimentos (upper(trim(numero)));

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

-- acesso: sÃ³ usuÃ¡rios logados; sem DELETE em nada; auditoria sÃ³ leitura e inclusÃ£o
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
