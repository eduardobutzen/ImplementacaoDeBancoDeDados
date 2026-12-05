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
| 1 | Integridade | 3 restrições `CHECK` (status do item, mês da revista, senha BCrypt) e chave primária nas 2 tabelas de junção | 08 |
| 2 | Trigger | `trg_item_acervo_historico` grava em `historico_item` cada mudança de status ou localização | 07 |
| 3 | Procedure com transação | `sp_cadastrar_livro` grava item, livro e autor: ou tudo, ou nada | 05 e 06 |
| 4 | View e acesso | `vw_catalogo_publico` sem notas internas e o usuário `museu_portal`, que só lê essa view | 09 e 11 |

Resultado: 12 de 12 casos de teste com o resultado esperado. As 3 tentativas de acesso indevido do usuário restrito foram negadas.

## Antes de entregar

- [ ] Preencher o nome e os dados do(a) colega no `.tex` e nos slides 1 e 12.
- [ ] Preencher os ORCIDs no `.tex`.
- [ ] Revisar a declaração de uso de IA no `.tex` para que descreva o uso real.
