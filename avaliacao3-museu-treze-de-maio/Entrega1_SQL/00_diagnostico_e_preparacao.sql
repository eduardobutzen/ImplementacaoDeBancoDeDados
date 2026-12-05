-- =====================================================================
-- Trabalho Extensionista — Implementação de Banco de Dados (UFN)
-- Banco analisado: museutrezemaio2 (Sistema do Museu Treze de Maio)
-- SGBD: MySQL 8 (testado em MySQL 8.4)
--
-- SCRIPT 00 — Diagnóstico do banco e preparação dos testes
--
-- Pré-requisito: banco criado com criar_banco.sql e populado com
-- popular_banco.sql (arquivos fornecidos pelo professor).
--
-- Parte A — consultas que mostram os problemas encontrados;
-- Parte B — duas procedures auxiliares que registram o resultado de cada
--           teste ANTES e DEPOIS das melhorias (tabela teste_resultado).
-- Nenhuma tabela da aplicação é alterada por este script.
-- =====================================================================

USE museutrezemaio2;
SET NAMES utf8mb4;
SET SQL_SAFE_UPDATES = 0;   -- o Workbench bloqueia UPDATE/DELETE sem chave por padrão

-- =====================================================================
-- PARTE A — DIAGNÓSTICO
-- =====================================================================

-- A1. Volume de dados
SELECT 'item_acervo' AS tabela, COUNT(*) AS registros FROM item_acervo
UNION ALL SELECT 'livro', COUNT(*) FROM livro
UNION ALL SELECT 'revista', COUNT(*) FROM revista
UNION ALL SELECT 'jornal', COUNT(*) FROM jornal
UNION ALL SELECT 'exemplar', COUNT(*) FROM exemplar
UNION ALL SELECT 'colaborador', COUNT(*) FROM colaborador;

-- A2. Tipos de restrição existentes: só PRIMARY KEY, FOREIGN KEY e UNIQUE.
--     Nenhuma CHECK — as regras de valores válidos ficam só na aplicação.
SELECT CONSTRAINT_TYPE AS tipo_restricao, COUNT(*) AS quantidade
FROM information_schema.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'museutrezemaio2'
GROUP BY CONSTRAINT_TYPE;

-- A3. Tabelas sem chave primária (o mesmo vínculo pode ser gravado 2 vezes)
SELECT t.TABLE_NAME AS tabela_sem_pk
FROM information_schema.TABLES t
LEFT JOIN information_schema.TABLE_CONSTRAINTS c
       ON c.TABLE_SCHEMA = t.TABLE_SCHEMA
      AND c.TABLE_NAME = t.TABLE_NAME
      AND c.CONSTRAINT_TYPE = 'PRIMARY KEY'
WHERE t.TABLE_SCHEMA = 'museutrezemaio2'
  AND t.TABLE_TYPE = 'BASE TABLE'
  AND c.CONSTRAINT_NAME IS NULL;

-- A4. Triggers, views e procedures existentes: nenhum
SELECT 'triggers' AS objeto, COUNT(*) AS quantidade FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA = 'museutrezemaio2'
UNION ALL SELECT 'views', COUNT(*) FROM information_schema.VIEWS WHERE TABLE_SCHEMA = 'museutrezemaio2'
UNION ALL SELECT 'procedures', COUNT(*) FROM information_schema.ROUTINES WHERE ROUTINE_SCHEMA = 'museutrezemaio2';

-- A5. Notas internas (visibilidade_notas = 0) que qualquer pessoa com
--     acesso à tabela item_acervo consegue ler
SELECT COUNT(*) AS itens_com_notas_internas
FROM item_acervo
WHERE visibilidade_notas = 0 AND notas IS NOT NULL;

-- A6. Contas do servidor: só o root
SELECT user AS usuario, host FROM mysql.user
WHERE user NOT LIKE 'mysql.%'
ORDER BY user;


-- =====================================================================
-- PARTE B — PREPARAÇÃO DOS TESTES
-- =====================================================================

DROP TABLE IF EXISTS teste_resultado;
CREATE TABLE teste_resultado (
  id           INT AUTO_INCREMENT PRIMARY KEY,
  melhoria     VARCHAR(60)  NOT NULL,
  caso         VARCHAR(255) NOT NULL,
  fase         ENUM('ANTES','DEPOIS') NOT NULL,
  esperado     VARCHAR(20)  NOT NULL,
  resultado    VARCHAR(20)  NOT NULL,
  situacao     VARCHAR(10)  AS (IF(resultado = esperado, 'OK', 'DIVERGENTE')),
  mensagem     VARCHAR(512) NULL
);

DROP PROCEDURE IF EXISTS teste_tentar;
DROP PROCEDURE IF EXISTS teste_verificar;

DELIMITER $$

-- ---------------------------------------------------------------------
-- teste_tentar: executa UM comando dentro de uma transação, guarda se o
-- banco ACEITOU ou REJEITOU (com a mensagem de erro) e desfaz tudo com
-- ROLLBACK. Assim o teste não suja os dados e o script não para no erro.
-- ---------------------------------------------------------------------
CREATE PROCEDURE teste_tentar(
  IN p_melhoria VARCHAR(60),
  IN p_caso     VARCHAR(255),
  IN p_fase     VARCHAR(6),
  IN p_esperado VARCHAR(20),     -- 'ACEITO' ou 'REJEITADO'
  IN p_sql      TEXT
)
BEGIN
  DECLARE v_erro BOOLEAN DEFAULT FALSE;
  DECLARE v_msg  VARCHAR(512) DEFAULT NULL;

  BEGIN
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
      GET DIAGNOSTICS CONDITION 1 v_msg = MESSAGE_TEXT;
      SET v_erro = TRUE;
    END;

    SET @teste_sql = p_sql;
    START TRANSACTION;
    PREPARE teste_stmt FROM @teste_sql;
    EXECUTE teste_stmt;
  END;

  ROLLBACK;

  BEGIN
    DECLARE CONTINUE HANDLER FOR SQLEXCEPTION BEGIN END;
    DEALLOCATE PREPARE teste_stmt;
  END;

  INSERT INTO teste_resultado (melhoria, caso, fase, esperado, resultado, mensagem)
  VALUES (p_melhoria, p_caso, p_fase, p_esperado,
          IF(v_erro, 'REJEITADO', 'ACEITO'), v_msg);
END$$

-- ---------------------------------------------------------------------
-- teste_verificar: registra uma verificação de SIM ou NÃO
-- (ex.: "a alteração ficou no histórico?").
-- ---------------------------------------------------------------------
CREATE PROCEDURE teste_verificar(
  IN p_melhoria VARCHAR(60),
  IN p_caso     VARCHAR(255),
  IN p_fase     VARCHAR(6),
  IN p_esperado VARCHAR(20),     -- 'SIM' ou 'NÃO'
  IN p_condicao BOOLEAN,
  IN p_detalhe  VARCHAR(512)
)
BEGIN
  INSERT INTO teste_resultado (melhoria, caso, fase, esperado, resultado, mensagem)
  VALUES (p_melhoria, p_caso, p_fase, p_esperado,
          IF(p_condicao, 'SIM', 'NÃO'), p_detalhe);
END$$

DELIMITER ;

SELECT 'Script 00 concluído: diagnóstico exibido e objetos de teste criados.' AS status;
