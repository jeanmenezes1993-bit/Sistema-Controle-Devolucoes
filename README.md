# Controle de Devoluções ao Estoque

Sistema web em um único `index.html` (JavaScript puro, sem build), no mesmo padrão do Gerenciador de Pautas: GitHub Pages + Supabase.

## Arquivos
- `index.html`: o sistema inteiro (8 telas do menu lateral).
- `supabase-schema.sql`: as tabelas (`dev_movimentos`, `dev_erros`, `dev_auditoria`, `dev_relatorios`, `dev_config`) e a segurança (RLS). Só usuários logados acessam. Nenhuma tabela aceita exclusão, e a auditoria não aceita alteração.

## Modos de funcionamento
- **Modo local**: é o que vale quando `SUPABASE_URL` e `SUPABASE_ANON_KEY` estão vazios no topo do script. Os dados ficam só no navegador e servem apenas para testes.
- **Banco na nuvem**: basta preencher os dois campos no objeto `CONFIG` dentro do `index.html`. Aparece a tela de login (Supabase Auth). O usuário `estoque` é convertido em `estoque@estoque.local`.

## Para colocar no ar
1. No painel do Supabase, abra o SQL Editor, cole o `supabase-schema.sql` e clique em Run.
2. Preencha `CONFIG.SUPABASE_URL` e `CONFIG.SUPABASE_ANON_KEY` no `index.html`.
3. Crie um repositório no GitHub, envie o `index.html` e ative o GitHub Pages no branch `main`.
4. A cada nova publicação, atualize `APP_VERSAO`.

## Regras implementadas
- O número do movimento não pode se repetir: o sistema bloqueia na tela e também no banco (índice único, sem diferenciar maiúsculas de minúsculas).
- Toda operação fica registrada na auditoria com usuário, data/hora, valores de antes e depois e motivo: início, finalização, edição, cancelamento, registro de erro, exclusão de erro e mudança de configurações.
- Para editar um movimento é obrigatório informar o motivo. O movimento nunca é apagado: no máximo é cancelado, com motivo, e deixa de contar nas métricas.
- As métricas de produtividade usam apenas movimentos finalizados e o tempo efetivamente registrado (fim − início).
- Um movimento fica "atrasado" quando está em andamento há mais tempo que o limite (60 min por padrão, ajustável em Configurações) ou quando foi iniciado em outro dia.
- O erro só pode ser registrado para um movimento que já está cadastrado, e fica vinculado a ele. A loja/PDV vem do movimento.
