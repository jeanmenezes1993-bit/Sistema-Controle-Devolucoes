# Controle de Devoluções ao Estoque

Sistema web em um único `index.html` (JavaScript puro, sem build), no mesmo padrão do Gerenciador de Pautas: GitHub Pages + Supabase.

## Arquivos
- `index.html`: o sistema inteiro (8 telas do menu lateral).
- `supabase-schema.sql`: as tabelas (`movimentos`, `erros`, `auditoria`, `relatorios`, `config`), todas na pasta (schema) `devolucoes`, e a segurança (RLS). Só usuários logados acessam. Nenhuma tabela aceita exclusão, e a auditoria não aceita alteração.

## Banco de dados
- O banco fica no projeto Supabase do Pautas (`dsxotthnlhlsblorlvxe`, São Paulo), mas numa pasta separada, `devolucoes`. As tabelas do schema `public` não são tocadas.
- O login é o mesmo do Pautas: o usuário `estoque` é convertido em `estoque@estoque.local`.
- O schema `devolucoes` precisa estar liberado em Settings → API → Exposed schemas, e o `public` tem que continuar na lista.
- **Modo local**: se `SUPABASE_URL` e `SUPABASE_ANON_KEY` ficarem vazios, os dados vão só para o navegador. Serve apenas para testes.

## Para publicar
1. Crie um repositório no GitHub, envie o `index.html` e ative o GitHub Pages no branch `main`.
2. A cada nova publicação, atualize `APP_VERSAO`.

## Regras implementadas
- O número do movimento não pode se repetir: o sistema bloqueia na tela e também no banco (índice único, sem diferenciar maiúsculas de minúsculas).
- Toda operação fica registrada na auditoria com usuário, data/hora, valores de antes e depois e motivo: início, finalização, edição, cancelamento, registro de erro, exclusão de erro e mudança de configurações.
- Para editar um movimento é obrigatório informar o motivo. O movimento nunca é apagado: no máximo é cancelado, com motivo, e deixa de contar nas métricas.
- As métricas de produtividade usam apenas movimentos finalizados e o tempo efetivamente registrado (fim − início).
- Um movimento fica "atrasado" quando está em andamento há mais tempo que o limite (60 min por padrão, ajustável em Configurações) ou quando foi iniciado em outro dia.
- O erro só pode ser registrado para um movimento que já está cadastrado, e fica vinculado a ele. A loja/PDV vem do movimento.
