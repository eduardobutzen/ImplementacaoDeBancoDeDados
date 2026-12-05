# Entrega 2: pitch (5 a 10 min)

**Slides:** https://claude.ai/artifact/PuG5ybCaLQCmmTHByFZifd

O deck é privado. Para mostrar ao(à) colega, use o menu **Share** do próprio deck. Para baixar em PowerPoint ou PDF, use **Share › Export**. Se for apresentar sem internet no laboratório, exporte antes.

Cada slide tem o roteiro de fala nas notas do apresentador.

## Divisão de falas e tempo

| # | Slide | Quem fala | Tempo |
|---|-------|-----------|-------|
| 1 | Capa | Eduardo | 0:30 |
| 2 | O sistema e o seu banco | Eduardo | 0:45 |
| 3 | O que o diagnóstico encontrou | Eduardo | 0:40 |
| 4 | Quatro melhorias | Eduardo | 0:40 |
| 5 | Como provamos cada melhoria | Colega | 0:45 |
| 6 | Melhoria 1: integridade | Eduardo | 0:50 |
| 7 | Melhoria 2: trigger de histórico | Eduardo | 0:50 |
| 8 | Melhoria 3: procedure com transação | Colega | 0:50 |
| 9 | Melhoria 4: view e acesso restrito | Colega | 0:50 |
| 10 | 12 de 12 testes | Colega | 0:30 |
| 11 | Impacto e próximos passos | Colega | 0:40 |
| 12 | Encerramento | Ambos | 0:15 |
| | **Total** | | **≈ 8 min** |

## Demonstração ao vivo (opcional, cerca de 30 s, no slide 6)

Com o script `melhorias_museu_treze_de_maio.sql` já executado, rode no Workbench:

```sql
INSERT INTO usuario (ativo, email, nome, senha, sobrenome, tipo)
VALUES (1, 'demo@museu.org', 'Demo', '123456', 'Teste', 'ADMIN');
```

O MySQL responde: `Error Code: 3819. Check constraint 'ck_usuario_senha_bcrypt' is violated.`
