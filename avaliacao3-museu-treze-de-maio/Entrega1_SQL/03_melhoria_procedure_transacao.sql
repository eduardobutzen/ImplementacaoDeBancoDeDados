-- =====================================================================
-- MELHORIA 3 — Stored procedure com transação
-- Conteúdo da disciplina: Aula 05 — Stored Procedures; Aula 06 — Transações
-- Pré-requisitos: scripts 00 a 02 executados.
-- =====================================================================
--
-- SITUAÇÃO IDENTIFICADA
--   Cadastrar um livro exige gravar em 3 tabelas: item_acervo (dados
--   gerais), livro (dados do livro) e item_acervo_colaborador (autor).
--   Feito comando a comando, se o 3º passo falhar o livro fica gravado
--   pela metade — sem autor.
--
-- PROPOSTA DE SOLUÇÃO
--   Procedure sp_cadastrar_livro, que faz os 3 INSERTs dentro de uma
--   transação: ou grava tudo (COMMIT) ou não grava nada (ROLLBACK).
--
-- JUSTIFICATIVA TÉCNICA
--   Transação garante atomicidade ("tudo ou nada"). No MySQL não existe
--   TRY...CATCH como no SQL Server visto em aula: usa-se
--   DECLARE EXIT HANDLER FOR SQLEXCEPTION, que executa ROLLBACK e
--   RESIGNAL (devolve o erro original para quem chamou).
--
-- IMPACTO NA APLICAÇÃO
--   Nenhum: a aplicação continua usando o Hibernate. A procedure fica
--   disponível para cargas de dados, importações e manutenção.
-- =====================================================================

USE museutrezemaio2;
SET NAMES utf8mb4;
SET SQL_SAFE_UPDATES = 0;

SET @m := 'M3 Procedure com transação';

-- =====================================================================
-- PARTE A — ANTES: cadastro comando a comando, sem transação
-- =====================================================================
INSERT INTO item_acervo (titulo, status, idioma, tipo, numero_paginas, localizacao_acervo, visibilidade_notas)
VALUES ('TESTE - Livro sem transação', 'Ativo', 'Português', 'Livro', 120, 'Sala A - Estante 1', 0);
SET @id_parcial := LAST_INSERT_ID();

INSERT INTO livro (id_item_acervo, codigo_livro, edicao, ano_publicacao, ilustrado, ativo)
VALUES (@id_parcial, 'LIV-TESTE-1', '1ª edição', 2020, 0, 1);

-- 3º passo falha: o colaborador 99999 não existe
CALL teste_tentar(@m, '3º passo falha (colaborador 99999 não existe)', 'ANTES', 'REJEITADO',
  CONCAT('INSERT INTO item_acervo_colaborador (id_item_acervo, id_colaborador) VALUES (', @id_parcial, ', 99999)'));

-- ...e o livro ficou gravado sem autor
SELECT i.id_item_acervo, i.titulo, l.codigo_livro,
       (SELECT COUNT(*) FROM item_acervo_colaborador c WHERE c.id_item_acervo = i.id_item_acervo) AS autores
FROM item_acervo i JOIN livro l ON l.id_item_acervo = i.id_item_acervo
WHERE i.id_item_acervo = @id_parcial;

CALL teste_verificar(@m, 'Falha no cadastro não deixa livro pela metade', 'ANTES', 'NÃO',
  NOT EXISTS (SELECT 1 FROM item_acervo WHERE titulo = 'TESTE - Livro sem transação'),
  'Item e livro ficaram gravados sem autor');

-- limpeza do registro parcial
DELETE FROM livro WHERE id_item_acervo = @id_parcial;
DELETE FROM item_acervo WHERE id_item_acervo = @id_parcial;


-- =====================================================================
-- PARTE B — IMPLEMENTAÇÃO
-- =====================================================================
DROP PROCEDURE IF EXISTS sp_cadastrar_livro;

DELIMITER $$

CREATE PROCEDURE sp_cadastrar_livro(
  IN  p_titulo          VARCHAR(255),
  IN  p_idioma          VARCHAR(255),
  IN  p_localizacao     VARCHAR(255),
  IN  p_numero_paginas  INT,
  IN  p_codigo_livro    VARCHAR(255),
  IN  p_edicao          VARCHAR(255),
  IN  p_ano_publicacao  INT,
  IN  p_id_colaborador  INT,
  OUT p_id_item         INT
)
BEGIN
  -- se qualquer comando falhar: desfaz tudo e devolve o erro
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;

    -- 1. dados gerais do item
    INSERT INTO item_acervo (titulo, status, idioma, tipo, numero_paginas,
                             localizacao_acervo, visibilidade_notas)
    VALUES (p_titulo, 'Ativo', p_idioma, 'Livro', p_numero_paginas, p_localizacao, 0);

    SET p_id_item = LAST_INSERT_ID();

    -- 2. dados específicos do livro
    INSERT INTO livro (id_item_acervo, codigo_livro, edicao, ano_publicacao, ilustrado, ativo)
    VALUES (p_id_item, p_codigo_livro, p_edicao, p_ano_publicacao, 0, 1);

    -- 3. autor do livro
    INSERT INTO item_acervo_colaborador (id_item_acervo, id_colaborador)
    VALUES (p_id_item, p_id_colaborador);

  COMMIT;
END$$

DELIMITER ;


-- =====================================================================
-- PARTE C — DEPOIS
-- =====================================================================

-- C1. Mesma falha no 3º passo, agora pela procedure
CALL teste_tentar(@m, '3º passo falha (colaborador 99999 não existe)', 'DEPOIS', 'REJEITADO',
  'CALL sp_cadastrar_livro(''TESTE - Livro com transação'', ''Português'', ''Sala A - Estante 1'', 120, ''LIV-TESTE-2'', ''1ª edição'', 2020, 99999, @id)');

CALL teste_verificar(@m, 'Falha no cadastro não deixa livro pela metade', 'DEPOIS', 'SIM',
  NOT EXISTS (SELECT 1 FROM item_acervo WHERE titulo = 'TESTE - Livro com transação'),
  'O ROLLBACK desfez os passos 1 e 2');

-- C2. Cadastro válido: grava as 3 tabelas
CALL sp_cadastrar_livro('TESTE - Livro completo', 'Português', 'Sala A - Estante 1',
                        180, 'LIV-TESTE-3', '1ª edição', 2024, 1, @id_novo);

SELECT 'item_acervo' AS tabela, COUNT(*) AS linhas FROM item_acervo WHERE id_item_acervo = @id_novo
UNION ALL SELECT 'livro', COUNT(*) FROM livro WHERE id_item_acervo = @id_novo
UNION ALL SELECT 'item_acervo_colaborador', COUNT(*) FROM item_acervo_colaborador WHERE id_item_acervo = @id_novo;

CALL teste_verificar(@m, 'Cadastro válido grava item, livro e autor', 'DEPOIS', 'SIM',
  (SELECT COUNT(*) FROM livro WHERE id_item_acervo = @id_novo) = 1
  AND (SELECT COUNT(*) FROM item_acervo_colaborador WHERE id_item_acervo = @id_novo) = 1,
  'COMMIT gravou as 3 tabelas');

-- remove o livro de teste
DELETE FROM item_acervo_colaborador WHERE id_item_acervo = @id_novo;
DELETE FROM livro                   WHERE id_item_acervo = @id_novo;
DELETE FROM item_acervo             WHERE id_item_acervo = @id_novo;

-- Resultado ANTES x DEPOIS
SELECT caso,
       MAX(CASE WHEN fase = 'ANTES'  THEN resultado END) AS antes,
       MAX(CASE WHEN fase = 'DEPOIS' THEN resultado END) AS depois,
       IF(SUM(situacao = 'DIVERGENTE') = 0, 'PASSOU', 'FALHOU') AS teste,
       MAX(CASE WHEN fase = 'DEPOIS' THEN mensagem END) AS detalhe
FROM teste_resultado
WHERE melhoria = @m
GROUP BY caso
ORDER BY MIN(id);
