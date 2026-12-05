-- =====================================================================
-- Trabalho Extensionista — Implementação de Banco de Dados (UFN)
-- Banco: museutrezemaio2 (Sistema do Museu Treze de Maio) — MySQL 8
-- Alunos: Eduardo Butzen e [Nome do(a) colega]
--
-- COMO EXECUTAR
--   1. Rode criar_banco.sql e popular_banco.sql (arquivos do professor).
--   2. Abra este arquivo no MySQL Workbench e execute tudo (raio ⚡).
--   3. No final aparece a tabela com o resultado ANTES x DEPOIS.
--   4. O teste do usuário museu_portal (seção 6) é feito em outra conexão.
--   Para repetir do zero: DROP DATABASE museutrezemaio2; e volte ao passo 1.
--
-- MELHORIAS
--   1. Restrições de integridade (CHECK e PRIMARY KEY) ......... Aula 08
--   2. Trigger de histórico de status e localização ............ Aula 07
--   3. Procedure de cadastro de livro com transação ......... Aulas 05/06
--   4. View de catálogo público e usuário restrito .......... Aulas 09/11
-- =====================================================================

USE museutrezemaio2;
SET NAMES utf8mb4;
SET SQL_SAFE_UPDATES = 0;   -- o Workbench bloqueia UPDATE/DELETE sem chave


-- =====================================================================
-- 0. PREPARAÇÃO DOS TESTES
-- Tabela que guarda o resultado de cada teste e a procedure "testar",
-- que tenta executar um comando, anota se o banco ACEITOU ou REJEITOU
-- e desfaz o comando (ROLLBACK). Assim um erro não para o script.
-- =====================================================================
DROP TABLE IF EXISTS resultado_testes;
CREATE TABLE resultado_testes (
  id        INT AUTO_INCREMENT PRIMARY KEY,
  momento   VARCHAR(6)   NOT NULL,   -- ANTES ou DEPOIS
  teste     VARCHAR(100) NOT NULL,
  resultado VARCHAR(255) NOT NULL
);

DROP PROCEDURE IF EXISTS testar;
DELIMITER $$
CREATE PROCEDURE testar(IN p_momento VARCHAR(6), IN p_teste VARCHAR(100), IN p_comando TEXT)
BEGIN
  -- se o comando der erro: desfaz e anota REJEITADO com a mensagem
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    GET DIAGNOSTICS CONDITION 1 @erro = MESSAGE_TEXT;
    ROLLBACK;
    INSERT INTO resultado_testes (momento, teste, resultado)
    VALUES (p_momento, p_teste, CONCAT('REJEITADO: ', LEFT(@erro, 70)));
  END;

  SET @comando = p_comando;
  START TRANSACTION;
  PREPARE cmd FROM @comando;
  EXECUTE cmd;
  ROLLBACK;                 -- deu certo, mas desfaz para não sujar os dados
  INSERT INTO resultado_testes (momento, teste, resultado)
  VALUES (p_momento, p_teste, 'ACEITO');
END$$
DELIMITER ;


-- =====================================================================
-- DIAGNÓSTICO — o que foi encontrado no banco original
-- =====================================================================
-- Não existe nenhuma restrição CHECK (só PRIMARY KEY, FOREIGN KEY e UNIQUE)
SELECT CONSTRAINT_TYPE, COUNT(*) AS quantidade
FROM information_schema.TABLE_CONSTRAINTS
WHERE TABLE_SCHEMA = 'museutrezemaio2'
GROUP BY CONSTRAINT_TYPE;

-- Não existe nenhum trigger, view ou procedure (além da de teste acima)
SELECT (SELECT COUNT(*) FROM information_schema.TRIGGERS WHERE TRIGGER_SCHEMA = 'museutrezemaio2') AS triggers,
       (SELECT COUNT(*) FROM information_schema.VIEWS    WHERE TABLE_SCHEMA   = 'museutrezemaio2') AS views;

-- Notas internas que qualquer pessoa com acesso à tabela consegue ler
SELECT COUNT(*) AS notas_internas FROM item_acervo
WHERE visibilidade_notas = 0 AND notas IS NOT NULL;


-- =====================================================================
-- 1. MELHORIA 1 — RESTRIÇÕES DE INTEGRIDADE (CHECK E PRIMARY KEY)
-- Problema: as regras do dicionário de dados (status válido, mês de 1 a
--   12, senha criptografada) só existem na aplicação; um comando SQL
--   direto grava qualquer valor. As tabelas de junção não têm chave
--   primária: o mesmo vínculo pode ser gravado duas vezes.
-- Solução: 3 restrições CHECK e chave primária nas 2 tabelas de junção.
-- =====================================================================

-- ANTES: comandos inválidos são aceitos
CALL testar('ANTES', 'M1 - Vínculo item-assunto duplicado',
  'INSERT INTO item_acervo_assunto (id_item_acervo, id_assunto) VALUES (1, 4)');
CALL testar('ANTES', 'M1 - Status inexistente (Perdido)',
  'UPDATE item_acervo SET status = ''Perdido'' WHERE id_item_acervo = 1');
CALL testar('ANTES', 'M1 - Mês 13 em uma revista',
  'UPDATE revista SET mes = 13 WHERE id_item_acervo = 501');
CALL testar('ANTES', 'M1 - Senha em texto puro (123456)',
  'INSERT INTO usuario (ativo, email, nome, senha, sobrenome, tipo) VALUES (1, ''a@museu.org'', ''Teste'', ''123456'', ''Silva'', ''ADMIN'')');
CALL testar('ANTES', 'M1 - Senha BCrypt válida (controle)',
  'INSERT INTO usuario (ativo, email, nome, senha, sobrenome, tipo) VALUES (1, ''b@museu.org'', ''Teste'', ''$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy'', ''Silva'', ''ADMIN'')');

-- IMPLEMENTAÇÃO
ALTER TABLE item_acervo_assunto     ADD PRIMARY KEY (id_item_acervo, id_assunto);
ALTER TABLE item_acervo_colaborador ADD PRIMARY KEY (id_item_acervo, id_colaborador);

ALTER TABLE item_acervo
  ADD CONSTRAINT ck_item_acervo_status
  CHECK (status IN ('Ativo', 'Inativo', 'Restauração'));

ALTER TABLE revista
  ADD CONSTRAINT ck_revista_mes
  CHECK (mes BETWEEN 1 AND 12);

-- um hash BCrypt começa com "$2" e tem 60 caracteres
ALTER TABLE usuario
  ADD CONSTRAINT ck_usuario_senha_bcrypt
  CHECK (senha LIKE '$2%' AND CHAR_LENGTH(senha) >= 60);

-- DEPOIS: os mesmos comandos inválidos são rejeitados
CALL testar('DEPOIS', 'M1 - Vínculo item-assunto duplicado',
  'INSERT INTO item_acervo_assunto (id_item_acervo, id_assunto) VALUES (1, 4)');
CALL testar('DEPOIS', 'M1 - Status inexistente (Perdido)',
  'UPDATE item_acervo SET status = ''Perdido'' WHERE id_item_acervo = 1');
CALL testar('DEPOIS', 'M1 - Mês 13 em uma revista',
  'UPDATE revista SET mes = 13 WHERE id_item_acervo = 501');
CALL testar('DEPOIS', 'M1 - Senha em texto puro (123456)',
  'INSERT INTO usuario (ativo, email, nome, senha, sobrenome, tipo) VALUES (1, ''a@museu.org'', ''Teste'', ''123456'', ''Silva'', ''ADMIN'')');
CALL testar('DEPOIS', 'M1 - Senha BCrypt válida (controle)',
  'INSERT INTO usuario (ativo, email, nome, senha, sobrenome, tipo) VALUES (1, ''b@museu.org'', ''Teste'', ''$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy'', ''Silva'', ''ADMIN'')');


-- =====================================================================
-- 2. MELHORIA 2 — TRIGGER DE HISTÓRICO
-- Problema: quando uma peça muda de status (ex.: vai para Restauração)
--   ou de sala/estante, o valor antigo é perdido.
-- Solução: tabela historico_item e um trigger que grava uma linha sempre
--   que o status ou a localização de um item mudam.
-- Detalhe: o MySQL dispara o trigger até num UPDATE que não muda nada
--   (o Hibernate faz isso a cada save); por isso o IF compara OLD e NEW.
-- =====================================================================

-- ANTES: não existe histórico
INSERT INTO resultado_testes (momento, teste, resultado)
VALUES ('ANTES', 'M2 - Mudança de status/localização fica registrada', 'NÃO (não existe histórico)');

-- IMPLEMENTAÇÃO
CREATE TABLE historico_item (
  id_historico         INT AUTO_INCREMENT PRIMARY KEY,
  id_item_acervo       INT          NOT NULL,
  status_anterior      VARCHAR(255) NOT NULL,
  status_novo          VARCHAR(255) NOT NULL,
  localizacao_anterior VARCHAR(255) NOT NULL,
  localizacao_nova     VARCHAR(255) NOT NULL,
  usuario              VARCHAR(288) NOT NULL,
  data_hora            DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (id_item_acervo) REFERENCES item_acervo (id_item_acervo)
);

DELIMITER $$
CREATE TRIGGER trg_item_acervo_historico
AFTER UPDATE ON item_acervo
FOR EACH ROW
BEGIN
  IF OLD.status <> NEW.status OR OLD.localizacao_acervo <> NEW.localizacao_acervo THEN
    INSERT INTO historico_item (id_item_acervo, status_anterior, status_novo,
                                localizacao_anterior, localizacao_nova, usuario)
    VALUES (NEW.id_item_acervo, OLD.status, NEW.status,
            OLD.localizacao_acervo, NEW.localizacao_acervo, USER());
  END IF;
END$$
DELIMITER ;

-- DEPOIS: o item 25 vai para restauração...
SELECT status, localizacao_acervo INTO @status_original, @local_original
FROM item_acervo WHERE id_item_acervo = 25;

UPDATE item_acervo
   SET status = 'Restauração', localizacao_acervo = 'Laboratório de Conservação'
 WHERE id_item_acervo = 25;

INSERT INTO resultado_testes (momento, teste, resultado)
SELECT 'DEPOIS', 'M2 - Mudança de status/localização fica registrada',
       IF(COUNT(*) = 1, 'SIM', 'NÃO')
FROM historico_item WHERE id_item_acervo = 25;

-- ...um UPDATE que não muda nada não gera registro...
UPDATE item_acervo SET status = status WHERE id_item_acervo = 25;

INSERT INTO resultado_testes (momento, teste, resultado)
SELECT 'DEPOIS', 'M2 - UPDATE sem mudança não gera registro',
       IF(COUNT(*) = 1, 'SIM', 'NÃO')
FROM historico_item WHERE id_item_acervo = 25;

-- ...e a peça volta ao lugar (também fica registrado)
UPDATE item_acervo
   SET status = @status_original, localizacao_acervo = @local_original
 WHERE id_item_acervo = 25;

SELECT * FROM historico_item;


-- =====================================================================
-- 3. MELHORIA 3 — PROCEDURE COM TRANSAÇÃO
-- Problema: cadastrar um livro grava em 3 tabelas (item_acervo, livro e
--   item_acervo_colaborador). Se o 3º passo falhar, o livro fica
--   gravado pela metade, sem autor.
-- Solução: procedure sp_cadastrar_livro com os 3 INSERTs numa transação:
--   ou grava tudo (COMMIT) ou não grava nada (ROLLBACK).
--   No MySQL não existe TRY...CATCH (SQL Server): usa-se DECLARE HANDLER.
-- =====================================================================

-- ANTES: cadastro comando a comando, sem transação
INSERT INTO item_acervo (titulo, status, idioma, tipo, numero_paginas, localizacao_acervo, visibilidade_notas)
VALUES ('TESTE sem transação', 'Ativo', 'Português', 'Livro', 120, 'Sala A - Estante 1', 0);
SET @id := LAST_INSERT_ID();
INSERT INTO livro (id_item_acervo, codigo_livro, edicao, ano_publicacao, ilustrado, ativo)
VALUES (@id, 'LIV-TESTE-1', '1ª edição', 2020, 0, 1);
CALL testar('ANTES', 'M3 - 3º passo falha (colaborador 99999 não existe)',
  CONCAT('INSERT INTO item_acervo_colaborador (id_item_acervo, id_colaborador) VALUES (', @id, ', 99999)'));

INSERT INTO resultado_testes (momento, teste, resultado)
SELECT 'ANTES', 'M3 - Falha não deixa livro pela metade',
       IF(COUNT(*) = 0, 'SIM', 'NÃO (livro ficou gravado sem autor)')
FROM item_acervo WHERE titulo = 'TESTE sem transação';

DELETE FROM livro WHERE id_item_acervo = @id;          -- limpa o teste
DELETE FROM item_acervo WHERE id_item_acervo = @id;

-- IMPLEMENTAÇÃO
DELIMITER $$
CREATE PROCEDURE sp_cadastrar_livro(
  IN  p_titulo         VARCHAR(255),
  IN  p_idioma         VARCHAR(255),
  IN  p_localizacao    VARCHAR(255),
  IN  p_numero_paginas INT,
  IN  p_codigo_livro   VARCHAR(255),
  IN  p_edicao         VARCHAR(255),
  IN  p_ano            INT,
  IN  p_id_colaborador INT,
  OUT p_id_item        INT
)
BEGIN
  -- se qualquer comando falhar: desfaz tudo e devolve o erro
  DECLARE EXIT HANDLER FOR SQLEXCEPTION
  BEGIN
    ROLLBACK;
    RESIGNAL;
  END;

  START TRANSACTION;
    INSERT INTO item_acervo (titulo, status, idioma, tipo, numero_paginas, localizacao_acervo, visibilidade_notas)
    VALUES (p_titulo, 'Ativo', p_idioma, 'Livro', p_numero_paginas, p_localizacao, 0);
    SET p_id_item = LAST_INSERT_ID();

    INSERT INTO livro (id_item_acervo, codigo_livro, edicao, ano_publicacao, ilustrado, ativo)
    VALUES (p_id_item, p_codigo_livro, p_edicao, p_ano, 0, 1);

    INSERT INTO item_acervo_colaborador (id_item_acervo, id_colaborador)
    VALUES (p_id_item, p_id_colaborador);
  COMMIT;
END$$
DELIMITER ;

-- DEPOIS: a mesma falha, agora pela procedure
CALL testar('DEPOIS', 'M3 - 3º passo falha (colaborador 99999 não existe)',
  'CALL sp_cadastrar_livro(''TESTE com transação'', ''Português'', ''Sala A - Estante 1'', 120, ''LIV-TESTE-2'', ''1ª edição'', 2020, 99999, @x)');

INSERT INTO resultado_testes (momento, teste, resultado)
SELECT 'DEPOIS', 'M3 - Falha não deixa livro pela metade',
       IF(COUNT(*) = 0, 'SIM', 'NÃO')
FROM item_acervo WHERE titulo = 'TESTE com transação';

-- cadastro válido: grava as 3 tabelas
CALL sp_cadastrar_livro('TESTE completo', 'Português', 'Sala A - Estante 1', 180, 'LIV-TESTE-3', '1ª edição', 2024, 1, @novo);

INSERT INTO resultado_testes (momento, teste, resultado)
SELECT 'DEPOIS', 'M3 - Cadastro válido grava item, livro e autor',
       IF(COUNT(*) = 1, 'SIM', 'NÃO')
FROM item_acervo i
JOIN livro l ON l.id_item_acervo = i.id_item_acervo
JOIN item_acervo_colaborador c ON c.id_item_acervo = i.id_item_acervo
WHERE i.id_item_acervo = @novo;

DELETE FROM item_acervo_colaborador WHERE id_item_acervo = @novo;   -- limpa o teste
DELETE FROM livro WHERE id_item_acervo = @novo;
DELETE FROM item_acervo WHERE id_item_acervo = @novo;


-- =====================================================================
-- 4. MELHORIA 4 — VIEW DE CATÁLOGO PÚBLICO E USUÁRIO RESTRITO
-- Problema: as notas internas (visibilidade_notas = 0) ficam na mesma
--   tabela dos dados públicos, e o banco só tem o usuário root.
-- Solução: view com só os itens Ativos, sem localização física e com as
--   notas apenas quando públicas; usuário museu_portal que só lê a view.
--   (senha de teste — troque antes de usar em um servidor real)
-- =====================================================================

-- ANTES: quem lê a tabela vê as notas internas
INSERT INTO resultado_testes (momento, teste, resultado)
SELECT 'ANTES', 'M4 - Consulta pública esconde notas internas',
       CONCAT('NÃO (', COUNT(*), ' notas internas visíveis)')
FROM item_acervo WHERE visibilidade_notas = 0 AND notas IS NOT NULL;

-- IMPLEMENTAÇÃO
CREATE OR REPLACE VIEW vw_catalogo_publico AS
SELECT i.tipo,
       COALESCE(l.codigo_livro, r.codigo_revista, j.codigo_jornal) AS codigo,
       i.titulo,
       i.subtitulo,
       i.idioma,
       COALESCE(l.ano_publicacao, r.ano, YEAR(j.data)) AS ano,
       e.nome AS editora,
       CASE WHEN i.visibilidade_notas = 1 THEN i.notas END AS notas
FROM item_acervo i
LEFT JOIN livro   l ON l.id_item_acervo = i.id_item_acervo
LEFT JOIN revista r ON r.id_item_acervo = i.id_item_acervo
LEFT JOIN jornal  j ON j.id_item_acervo = i.id_item_acervo
LEFT JOIN editora e ON e.id_editora     = i.id_editora
WHERE i.status = 'Ativo';

DROP USER IF EXISTS 'museu_portal'@'%';
CREATE USER 'museu_portal'@'%' IDENTIFIED BY 'Portal#Museu2026';
GRANT SELECT ON museutrezemaio2.vw_catalogo_publico TO 'museu_portal'@'%';

-- DEPOIS: as notas da view são só as públicas
INSERT INTO resultado_testes (momento, teste, resultado)
SELECT 'DEPOIS', 'M4 - Consulta pública esconde notas internas',
       IF((SELECT COUNT(*) FROM vw_catalogo_publico WHERE notas IS NOT NULL)
          = (SELECT COUNT(*) FROM item_acervo WHERE status = 'Ativo' AND visibilidade_notas = 1 AND notas IS NOT NULL),
          'SIM', 'NÃO');

INSERT INTO resultado_testes (momento, teste, resultado)
SELECT 'DEPOIS', 'M4 - Catálogo mostra só itens Ativos',
       CONCAT(IF(COUNT(*) = (SELECT COUNT(*) FROM item_acervo WHERE status = 'Ativo'), 'SIM', 'NÃO'),
              ' (', COUNT(*), ' de 1000 itens)')
FROM vw_catalogo_publico;

SELECT * FROM vw_catalogo_publico LIMIT 5;


-- =====================================================================
-- 5. RESULTADO FINAL: ANTES x DEPOIS
-- =====================================================================
SELECT teste,
       COALESCE(MAX(CASE WHEN momento = 'ANTES'  THEN resultado END), '—') AS antes,
       MAX(CASE WHEN momento = 'DEPOIS' THEN resultado END)               AS depois
FROM resultado_testes
GROUP BY teste
ORDER BY MIN(id);


-- =====================================================================
-- 6. TESTE DE ACESSO (fazer em OUTRA conexão, com o usuário museu_portal
--    e a senha Portal#Museu2026). Rode um comando por vez:
--
--    SELECT COUNT(*) FROM museutrezemaio2.vw_catalogo_publico;   -- OK: 849
--    SELECT * FROM museutrezemaio2.item_acervo;                  -- ERRO 1142
--    SELECT * FROM museutrezemaio2.usuario;                      -- ERRO 1142
--    UPDATE museutrezemaio2.item_acervo SET status = 'Inativo'
--     WHERE id_item_acervo = 1;                                  -- ERRO 1142
-- =====================================================================
