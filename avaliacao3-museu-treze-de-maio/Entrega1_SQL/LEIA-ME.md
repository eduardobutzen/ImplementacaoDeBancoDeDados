# Entrega 1: scripts SQL das melhorias

Banco do sistema do **Museu Treze de Maio** (`museutrezemaio2`), em **MySQL 8**. A versão mínima é a 8.0.16, a partir da qual as restrições `CHECK` são aplicadas. Testado em MySQL 8.4.

## Melhorias

| # | Melhoria | Arquivo |
|---|----------|---------|
| 1 | Integridade: 3 `CHECK` e 2 chaves primárias | `01_melhoria_integridade.sql` |
| 2 | Trigger de histórico de status e localização | `02_melhoria_trigger_historico.sql` |
| 3 | Procedure de cadastro de livro com transação | `03_melhoria_procedure_transacao.sql` |
| 4 | View de catálogo público e usuário restrito | `04_melhoria_view_acesso.sql` e `04b_teste_acesso_usuario.sql` |

Cada script tem a mesma estrutura:

- **cabeçalho**: situação, proposta, justificativa e impacto na aplicação;
- **Parte A (ANTES)**: mostra o problema;
- **Parte B (IMPLEMENTAÇÃO)**: os comandos da melhoria;
- **Parte C (DEPOIS)**: repete os testes e mostra uma tabela ANTES × DEPOIS.

## Ordem de execução

1. `criar_banco.sql` e `popular_banco.sql` (fornecidos pelo professor; ver `COMO_POPULAR.md` do material)
2. `00_diagnostico_e_preparacao.sql`: análise do banco e criação dos objetos de teste
3. `01_melhoria_integridade.sql`
4. `02_melhoria_trigger_historico.sql`
5. `03_melhoria_procedure_transacao.sql`
6. `04_melhoria_view_acesso.sql`
7. `04b_teste_acesso_usuario.sql`: **conectado como `museu_portal`**, não como root (veja abaixo)
8. `05_relatorio_final_testes.sql`: tabela com todos os testes

### No MySQL Workbench

- Abra cada arquivo e execute tudo com o raio ⚡ (Ctrl+Shift+Enter).
- Os testes que **deveriam falhar** não interrompem o script. A procedure `teste_tentar` captura o erro, desfaz a operação com `ROLLBACK` e registra o resultado.
- A última aba de resultado de cada script mostra a tabela **ANTES × DEPOIS**, com a coluna `teste` (PASSOU/FALHOU).

### Teste com o usuário restrito (`04b`)

Crie uma conexão nova no Workbench com o usuário `museu_portal` e a senha de teste `Portal#Museu2026`. Execute **um comando por vez** (Ctrl+Enter). Os comandos marcados `ESPERADO: ERRO 1142` falham de propósito. Troque essa senha antes de usar em qualquer servidor real.

## Repetir os testes do zero

Os scripts 01 a 04 alteram a estrutura do banco, então a parte **ANTES** só faz sentido na primeira execução. Para repetir:

```sql
DROP DATABASE museutrezemaio2;
```

Depois rode de novo `criar_banco.sql`, `popular_banco.sql` e os scripts 00 a 05.

## Evidência

`resultado_execucao.txt` é a saída de uma execução completa do zero (MySQL 8.4.13).
