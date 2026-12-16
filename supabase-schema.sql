-- =====================================================================
-- Controle de Devoluções ao Estoque — estrutura do banco (Supabase)
-- Cole este arquivo inteiro no SQL Editor do painel Supabase e clique em Run.
-- Todas as tabelas usam o prefixo dev_ para ficarem isoladas de outros sistemas
-- que estejam no mesmo projeto. Pode ser executado mais de uma vez sem problema.
-- =====================================================================

create extension if not exists pgcrypto;

-- Movimentos de devolução recebidos pelo estoque
create table if not exists public.dev_movimentos (
  id               uuid primary key default gen_random_uuid(),
  numero           text not null,
  loja             text,
  inicio           timestamptz not null,
  fim              timestamptz,
  colaborador      text not null,
  quantidade       integer,
  observacoes      text,
  status           text not null default 'andamento'
                   check (status in ('andamento','finalizado','cancelado')),
  criado_em        timestamptz not null default now(),
  criado_por       text,
  atualizado_em    timestamptz,
  atualizado_por   text,
  finalizado_em    timestamptz,
  finalizado_por   text,
  cancelado_motivo text
);
-- Impede número de movimento duplicado (ignora maiúsculas e espaços nas pontas)
create unique index if not exists dev_movimentos_numero_uk
  on public.dev_movimentos (upper(trim(numero)));

-- Erros identificados nas devoluções (vários por movimento, várias categorias por registro)
create table if not exists public.dev_erros (
  id                 uuid primary key default gen_random_uuid(),
  movimento_id       uuid not null references public.dev_movimentos(id),
  numero_movimento   text not null,
  data_identificacao date not null,
  colaborador_envio  text not null,
  tipos              text[] not null,
  descricao          text,
  responsavel        text not null,
  loja               text,
  criado_em          timestamptz not null default now(),
  criado_por         text,
  excluido           boolean not null default false,
  excluido_em        timestamptz,
  excluido_por       text,
  excluido_motivo    text
);
create index if not exists dev_erros_mov_idx on public.dev_erros (movimento_id);

-- Trilha de auditoria: toda operação fica registrada aqui (só inclusão, nunca alteração)
create table if not exists public.dev_auditoria (
  id               uuid primary key default gen_random_uuid(),
  tabela           text not null,
  registro_id      uuid,
  numero_movimento text,
  acao             text not null,
  usuario          text,
  quando           timestamptz not null default now(),
  antes            jsonb,
  depois           jsonb,
  motivo           text
);
create index if not exists dev_auditoria_reg_idx on public.dev_auditoria (registro_id);

-- Relatórios gerados (para consultar relatórios anteriores)
create table if not exists public.dev_relatorios (
  id         uuid primary key default gen_random_uuid(),
  tipo       text not null,
  referencia text,
  titulo     text,
  filtros    jsonb,
  gerado_em  timestamptz not null default now(),
  gerado_por text
);

-- Configurações do sistema (limite de atraso, categorias de erro, lojas)
create table if not exists public.dev_config (
  chave         text primary key,
  valor         jsonb,
  atualizado_em timestamptz not null default now()
);

-- ---------------------------------------------------------------------
-- Segurança (RLS): só usuários logados leem e gravam. Não existe política
-- de DELETE em nenhuma tabela, e a auditoria não aceita UPDATE.
-- ---------------------------------------------------------------------
alter table public.dev_movimentos enable row level security;
alter table public.dev_erros      enable row level security;
alter table public.dev_auditoria  enable row level security;
alter table public.dev_relatorios enable row level security;
alter table public.dev_config     enable row level security;

do $$
declare t text;
begin
  foreach t in array array['dev_movimentos','dev_erros','dev_relatorios','dev_config'] loop
    execute format('drop policy if exists %I on public.%I', t||'_sel', t);
    execute format('drop policy if exists %I on public.%I', t||'_ins', t);
    execute format('drop policy if exists %I on public.%I', t||'_upd', t);
    execute format('create policy %I on public.%I for select to authenticated using (true)', t||'_sel', t);
    execute format('create policy %I on public.%I for insert to authenticated with check (true)', t||'_ins', t);
    execute format('create policy %I on public.%I for update to authenticated using (true) with check (true)', t||'_upd', t);
  end loop;
end $$;

drop policy if exists dev_auditoria_sel on public.dev_auditoria;
drop policy if exists dev_auditoria_ins on public.dev_auditoria;
create policy dev_auditoria_sel on public.dev_auditoria for select to authenticated using (true);
create policy dev_auditoria_ins on public.dev_auditoria for insert to authenticated with check (true);
