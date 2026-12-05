# Avaliação III: banco de dados do Museu Treze de Maio

Trabalho Extensionista da disciplina de Implementação de Banco de Dados (UFN). Quatro melhorias simples, implementadas e testadas em MySQL 8.

| Entrega | Onde está |
|---------|-----------|
| 1. Script SQL com testes | `Entrega1_SQL/melhorias_museu_treze_de_maio.sql`: um único arquivo com tudo. Rode `criar_banco.sql` e `popular_banco.sql` antes; as instruções estão no topo do arquivo. |
| 2. Pitch | `Entrega2_Pitch/LEIA-ME.md`: link dos slides, divisão de falas e tempos |
| 3. Resumo expandido (SEPE) | `Entrega3_Resumo_SEPE/`: envie `resumo_expandido_sepe.tex` e `sepe_cabecalho.png` ao Overleaf. `resumo_expandido_sepe_previa.pdf` é como ele fica compilado. |

## As 4 melhorias

| # | Melhoria | O que foi feito | Aula |
|---|----------|-----------------|------|
| 1 | Integridade | Uma `CHECK` (`ck_status`): o status só aceita Ativo, Inativo ou Restauração | 08 |
| 2 | Trigger | `trg_historico_status` grava em `historico_status` o status antigo e o novo a cada mudança | 07 |
| 3 | Procedure com transação | `sp_cadastrar_livro` grava em `item_acervo` e `livro`: ou tudo, ou nada | 05 e 06 |
| 4 | View e acesso | `vw_catalogo_publico` sem notas internas e o usuário `museu_portal`, que só lê essa view | 09 e 11 |

Resultado: as 4 melhorias funcionaram. O status inválido é rejeitado, o histórico é gravado, o cadastro com erro é desfeito e o acesso à tabela é negado ao usuário restrito.

## Antes de entregar

- [ ] Preencher o curso e o e-mail de Vitor Dorneles no `.tex`.
- [ ] Preencher os ORCIDs no `.tex`.
- [ ] Revisar a declaração de uso de IA no `.tex` para que descreva o uso real.
