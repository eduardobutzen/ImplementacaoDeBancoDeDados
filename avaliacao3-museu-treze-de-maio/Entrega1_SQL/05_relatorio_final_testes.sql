-- =====================================================================
-- SCRIPT 05 — Relatório final dos testes
-- Pré-requisito: scripts 00 a 04 executados.
-- =====================================================================

USE museutrezemaio2;
SET NAMES utf8mb4;

-- R1. Todos os casos de teste: ANTES x DEPOIS
SELECT melhoria,
       caso,
       COALESCE(MAX(CASE WHEN fase = 'ANTES' THEN resultado END), '—') AS antes,
       MAX(CASE WHEN fase = 'DEPOIS' THEN resultado END)               AS depois,
       IF(SUM(situacao = 'DIVERGENTE') = 0, 'PASSOU', 'FALHOU')        AS teste
FROM teste_resultado
GROUP BY melhoria, caso
ORDER BY MIN(id);

-- R2. Objetos criados pelas melhorias
SELECT 'Restrições CHECK' AS objeto, COUNT(*) AS quantidade
  FROM information_schema.TABLE_CONSTRAINTS
 WHERE TABLE_SCHEMA = 'museutrezemaio2' AND CONSTRAINT_TYPE = 'CHECK'
UNION ALL
SELECT 'Chaves primárias novas', COUNT(*)
  FROM information_schema.TABLE_CONSTRAINTS
 WHERE TABLE_SCHEMA = 'museutrezemaio2' AND CONSTRAINT_TYPE = 'PRIMARY KEY'
   AND TABLE_NAME IN ('item_acervo_assunto', 'item_acervo_colaborador')
UNION ALL
SELECT 'Triggers', COUNT(*)
  FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA = 'museutrezemaio2'
UNION ALL
SELECT 'Procedures (sem as de teste)', COUNT(*)
  FROM information_schema.ROUTINES
 WHERE ROUTINE_SCHEMA = 'museutrezemaio2' AND ROUTINE_NAME NOT LIKE 'teste%'
UNION ALL
SELECT 'Views', COUNT(*)
  FROM information_schema.VIEWS WHERE TABLE_SCHEMA = 'museutrezemaio2'
UNION ALL
SELECT 'Usuários restritos', COUNT(*)
  FROM mysql.user WHERE user = 'museu_portal';

-- R3. Os dados originais continuam iguais
SELECT 'item_acervo' AS tabela, COUNT(*) AS registros FROM item_acervo
UNION ALL SELECT 'livro', COUNT(*) FROM livro
UNION ALL SELECT 'item_acervo_colaborador', COUNT(*) FROM item_acervo_colaborador
UNION ALL SELECT 'item_acervo_assunto', COUNT(*) FROM item_acervo_assunto;

-- (Opcional) remover os objetos auxiliares de teste depois da apresentação:
-- DROP PROCEDURE IF EXISTS teste_tentar;
-- DROP PROCEDURE IF EXISTS teste_verificar;
-- DROP TABLE IF EXISTS teste_resultado;
