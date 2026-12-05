-- =====================================================================
-- Trabalho Extensionista — Implementação de Banco de Dados (UFN)
-- Banco: museutrezemaio2 (Museu Treze de Maio) — MySQL 8
-- Alunos: Eduardo Butzen e Vitor Dorneles
--
-- Como executar:
--   1. Rode criar_banco.sql e popular_banco.sql (arquivos do professor).
--   2. Execute a PARTE 1 inteira (raio ⚡): cria as 4 melhorias.
--   3. Na PARTE 2, execute um comando por vez (Ctrl+Enter): são os
--      testes que DEVEM dar erro.
-- =====================================================================

USE museutrezemaio2;
SET SQL_SAFE_UPDATES = 0;


-- =====================================================================
-- PARTE 1 — MELHORIAS
-- =====================================================================

-- ---------------------------------------------------------------------
-- MELHORIA 1 — Restrição de integridade (CHECK)            Aula 08
-- Problema: o status do item só pode ser Ativo, Inativo ou Restauração,
-- mas o banco aceita qualquer texto.
-- ---------------------------------------------------------------------

-- ANTES: o banco aceita um status inválido (testamos e desfazemos)
START TRANSACTION;
UPDATE item_acervo SET status = 'Perdido' WHERE id_item_acervo = 1;
SELECT id_item_acervo, status FROM item_acervo WHERE id_item_acervo = 1;
ROLLBACK;

-- SOLUÇÃO
ALTER TABLE item_acervo
  ADD CONSTRAINT ck_status CHECK (status IN ('Ativo', 'Inativo', 'Restauração'));


-- ---------------------------------------------------------------------
-- MELHORIA 2 — Trigger de histórico                        Aula 07
-- Problema: quando o status de uma peça muda, o valor antigo se perde.
-- ---------------------------------------------------------------------

-- SOLUÇÃO
CREATE TABLE historico_status (
  id              INT AUTO_INCREMENT PRIMARY KEY,
  id_item_acervo  INT NOT NULL,
  status_anterior VARCHAR(255),
  status_novo     VARCHAR(255),
  data_hora       DATETIME DEFAULT CURRENT_TIMESTAMP
);

DELIMITER $$
CREATE TRIGGER trg_historico_status
AFTER UPDATE ON item_acervo
FOR EACH ROW
BEGIN
  IF OLD.status <> NEW.status THEN
    INSERT INTO historico_status (id_item_acervo, status_anterior, status_novo)
    VALUES (NEW.id_item_acervo, OLD.status, NEW.status);
  END IF;
END$$
DELIMITER ;

-- DEPOIS: a peça 25 vai para restauração e volta; as duas mudanças ficam salvas
UPDATE item_acervo SET status = 'Restauração' WHERE id_item_acervo = 25;
UPDATE item_acervo SET status = 'Ativo'       WHERE id_item_acervo = 25;
SELECT * FROM historico_status;


-- ---------------------------------------------------------------------
-- MELHORIA 3 — Procedure com transação                  Aulas 05 e 06
-- Problema: um livro é gravado em 2 tabelas (item_acervo e livro).
-- Se a 2ª falhar, a 1ª fica gravada pela metade.
-- Solução: os 2 INSERTs numa transação — grava tudo ou nada.
-- ---------------------------------------------------------------------

-- SOLUÇÃO
DELIMITER $$
CREATE PROCEDURE sp_cadastrar_livro(IN p_titulo VARCHAR(255), IN p_codigo VARCHAR(255), IN p_ano INT)
BEGIN
  DECLARE EXIT HANDLER FOR SQLEXCEPTION   -- se der erro: desfaz tudo
  BEGIN
    ROLLBACK;
    RESIGNAL;                             -- e mostra o erro
  END;

  START TRANSACTION;
    INSERT INTO item_acervo (titulo, status, idioma, tipo, numero_paginas, localizacao_acervo, visibilidade_notas)
    VALUES (p_titulo, 'Ativo', 'Português', 'Livro', 0, 'A definir', 0);

    INSERT INTO livro (id_item_acervo, codigo_livro, edicao, ano_publicacao, ilustrado, ativo)
    VALUES (LAST_INSERT_ID(), p_codigo, '1ª edição', p_ano, 0, 1);
  COMMIT;
END$$
DELIMITER ;

-- DEPOIS: cadastro correto grava nas 2 tabelas
CALL sp_cadastrar_livro('Livro de teste', 'LIV-TESTE', 2024);
SELECT i.titulo, l.codigo_livro
FROM item_acervo i JOIN livro l ON l.id_item_acervo = i.id_item_acervo
WHERE i.titulo = 'Livro de teste';


-- ---------------------------------------------------------------------
-- MELHORIA 4 — View e usuário com acesso restrito        Aulas 09 e 11
-- Problema: quem lê a tabela item_acervo vê as notas internas das
-- peças, e o banco só tem o usuário root.
-- ---------------------------------------------------------------------

-- ANTES: notas internas que qualquer leitor da tabela consegue ver
SELECT COUNT(*) AS notas_internas FROM item_acervo
WHERE visibilidade_notas = 0 AND notas IS NOT NULL;

-- SOLUÇÃO: a view mostra só itens ativos e só as notas públicas
CREATE VIEW vw_catalogo_publico AS
SELECT titulo, subtitulo, tipo, idioma,
       CASE WHEN visibilidade_notas = 1 THEN notas END AS notas
FROM item_acervo
WHERE status = 'Ativo';

-- e um usuário que só pode ler a view (senha só para teste)
CREATE USER 'museu_portal'@'%' IDENTIFIED BY 'Portal#2026';
GRANT SELECT ON museutrezemaio2.vw_catalogo_publico TO 'museu_portal'@'%';

-- DEPOIS: o catálogo público
SELECT * FROM vw_catalogo_publico LIMIT 10;


-- =====================================================================
-- PARTE 2 — TESTES QUE DEVEM DAR ERRO (execute um por vez: Ctrl+Enter)
-- =====================================================================

-- Melhoria 1: status inválido agora é recusado
--   erro 3819: Check constraint 'ck_status' is violated
UPDATE item_acervo SET status = 'Perdido' WHERE id_item_acervo = 1;

-- Melhoria 3: o código LIV-00001 já existe, então o 2º INSERT falha...
--   erro 1062: Duplicate entry 'LIV-00001'
CALL sp_cadastrar_livro('Livro repetido', 'LIV-00001', 2024);
-- ...e o 1º INSERT foi desfeito: o resultado é 0
SELECT COUNT(*) FROM item_acervo WHERE titulo = 'Livro repetido';

-- Melhoria 4: conecte no Workbench com o usuário museu_portal
-- (senha Portal#2026) e rode:
--   SELECT * FROM museutrezemaio2.vw_catalogo_publico;  -- funciona
--   SELECT * FROM museutrezemaio2.item_acervo;          -- erro 1142: acesso negado
