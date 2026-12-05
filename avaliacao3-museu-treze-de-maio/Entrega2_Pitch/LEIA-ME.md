# Entrega 2: pitch (5 a 10 min)

**Slides:** https://claude.ai/artifact/PuG5ybCaLQCmmTHByFZifd

O deck é privado. Para compartilhar com Vitor, use o menu **Share** do próprio deck. Para baixar em PowerPoint ou PDF, use **Share › Export**. Se for apresentar sem internet no laboratório, exporte antes.

Cada slide tem o roteiro de fala nas notas do apresentador.

## Divisão de falas e tempo

| # | Slide | Quem fala | Tempo |
|---|-------|-----------|-------|
| 1 | Capa | Eduardo | 0:30 |
| 2 | O sistema e o seu banco | Eduardo | 0:45 |
| 3 | O que o diagnóstico encontrou | Eduardo | 0:40 |
| 4 | Quatro melhorias | Eduardo | 0:40 |
| 5 | Como provamos cada melhoria | Vitor | 0:40 |
| 6 | Melhoria 1: CHECK no status | Eduardo | 0:40 |
| 7 | Melhoria 2: trigger de histórico | Eduardo | 0:40 |
| 8 | Melhoria 3: procedure com transação | Vitor | 0:45 |
| 9 | Melhoria 4: view e acesso restrito | Vitor | 0:45 |
| 10 | Resultado | Vitor | 0:25 |
| 11 | Impacto e próximos passos | Vitor | 0:35 |
| 12 | Encerramento | Ambos | 0:15 |
| | **Total** | | **≈ 7 min** |

## Demonstração ao vivo (opcional, cerca de 30 s, no slide 6)

Com o script `melhorias_museu_treze_de_maio.sql` já executado, rode no Workbench:

```sql
UPDATE item_acervo SET status = 'Perdido' WHERE id_item_acervo = 1;
```

O MySQL responde: `Error Code: 3819. Check constraint 'ck_status' is violated.`
