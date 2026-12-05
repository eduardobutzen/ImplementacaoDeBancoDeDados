-- =====================================================================
-- MELHORIA 1 — Restrições de integridade (CHECK e PRIMARY KEY)
-- Conteúdo da disciplina: Aula 08 — Restrições de Integridade
-- Pré-requisito: script 00 executado.
-- =====================================================================
--
-- SITUAÇÃO IDENTIFICADA
--   * Não existe nenhuma restrição CHECK. Regras como "status só pode ser
--     Ativo, Inativo ou Restauração" e "mês vai de 1 a 12" são verificadas
--     apenas pela aplicação; um comando SQL direto grava qualquer valor.
--   * O dicionário de dados diz que a senha é sempre criptografada (BCrypt),
--     mas o banco aceita gravar '123456'.
--   * As tabelas de junção item_acervo_assunto e item_acervo_colaborador
--     não têm chave primária: o mesmo vínculo pode ser gravado duas vezes.
--
-- PROPOSTA DE SOLUÇÃO
--   * 3 restrições CHECK: status do item, mês da revista e formato da senha.
--   * Chave primária composta nas 2 tabelas de junção.
--
-- JUSTIFICATIVA TÉCNICA
--   Com a regra no banco, ela vale para qualquer programa ou pessoa que
--   grave dados, não só para a aplicação. Ao criar a CHECK, o MySQL testa
--   todas as linhas já existentes: se o ALTER TABLE funciona, os dados
--   atuais estão corretos. (CHECK é aplicada a partir do MySQL 8.0.16.)
--
-- IMPACTO NA APLICAÇÃO
--   Nenhum: as regras são as mesmas que a aplicação já valida. O caso de
--   controle abaixo mostra que um valor válido continua sendo aceito.
-- =====================================================================

USE museutrezemaio2;
SET NAMES utf8mb4;
SET SQL_SAFE_UPDATES = 0;

SET @m := 'M1 Integridade';
-- hash BCrypt de exemplo (60 caracteres), usado no caso de controle
SET @hash := '$2a$10$N9qo8uLOickgx2ZMRZoMyeIjZAgcfl7p92ldGxad68LJZdL17lhWy';

-- =====================================================================
-- PARTE A — ANTES: comandos inválidos são aceitos
-- =====================================================================
CALL teste_tentar(@m, 'Vínculo item-assunto duplicado', 'ANTES', 'ACEITO',
  'INSERT INTO item_acervo_assunto (id_item_acervo, id_assunto) VALUES (1, 4)');
CALL teste_tentar(@m, 'Status inexistente (''Perdido'')', 'ANTES', 'ACEITO',
  'UPDATE item_acervo SET status = ''Perdido'' WHERE id_item_acervo = 1');
CALL teste_tentar(@m, 'Mês 13 em uma revista', 'ANTES', 'ACEITO',
  'UPDATE revista SET mes = 13 WHERE id_item_acervo = 501');
CALL teste_tentar(@m, 'Senha gravada em texto puro (''123456'')', 'ANTES', 'ACEITO',
  'INSERT INTO usuario (ativo, email, nome, senha, sobrenome, tipo) VALUES (1, ''teste1@museu.org'', ''Teste'', ''123456'', ''Silva'', ''ADMIN'')');
CALL teste_tentar(@m, 'Controle: usuário com senha BCrypt', 'ANTES', 'ACEITO',
  CONCAT('INSERT INTO usuario (ativo, email, nome, senha, sobrenome, tipo) VALUES (1, ''teste2@museu.org'', ''Teste'', ''', @hash, ''', ''Silva'', ''ADMIN'')'));


-- =====================================================================
-- PARTE B — IMPLEMENTAÇÃO
-- =====================================================================

-- B1. Chave primária composta: o par (item, assunto) e o par
--     (item, colaborador) passam a ser únicos.
--     No banco fornecido não há vínculos repetidos, então o comando funciona.
ALTER TABLE item_acervo_assunto     ADD PRIMARY KEY (id_item_acervo, id_assunto);
ALTER TABLE item_acervo_colaborador ADD PRIMARY KEY (id_item_acervo, id_colaborador);

-- B2. Status do item: só os três valores do dicionário de dados
ALTER TABLE item_acervo
  ADD CONSTRAINT ck_item_acervo_status
  CHECK (status IN ('Ativo', 'Inativo', 'Restauração'));

-- B3. Mês da revista: de 1 a 12
ALTER TABLE revista
  ADD CONSTRAINT ck_revista_mes
  CHECK (mes BETWEEN 1 AND 12);

-- B4. Senha: um hash BCrypt começa com "$2" e tem 60 caracteres
--     (o Spring Security pode gravar o prefixo {bcrypt} antes do hash)
ALTER TABLE usuario
  ADD CONSTRAINT ck_usuario_senha_bcrypt
  CHECK ((senha LIKE '$2%' OR senha LIKE '{bcrypt}$2%') AND CHAR_LENGTH(senha) >= 60);


-- =====================================================================
-- PARTE C — DEPOIS: os mesmos comandos inválidos são rejeitados
-- =====================================================================
CALL teste_tentar(@m, 'Vínculo item-assunto duplicado', 'DEPOIS', 'REJEITADO',
  'INSERT INTO item_acervo_assunto (id_item_acervo, id_assunto) VALUES (1, 4)');
CALL teste_tentar(@m, 'Status inexistente (''Perdido'')', 'DEPOIS', 'REJEITADO',
  'UPDATE item_acervo SET status = ''Perdido'' WHERE id_item_acervo = 1');
CALL teste_tentar(@m, 'Mês 13 em uma revista', 'DEPOIS', 'REJEITADO',
  'UPDATE revista SET mes = 13 WHERE id_item_acervo = 501');
CALL teste_tentar(@m, 'Senha gravada em texto puro (''123456'')', 'DEPOIS', 'REJEITADO',
  'INSERT INTO usuario (ativo, email, nome, senha, sobrenome, tipo) VALUES (1, ''teste1@museu.org'', ''Teste'', ''123456'', ''Silva'', ''ADMIN'')');
CALL teste_tentar(@m, 'Controle: usuário com senha BCrypt', 'DEPOIS', 'ACEITO',
  CONCAT('INSERT INTO usuario (ativo, email, nome, senha, sobrenome, tipo) VALUES (1, ''teste2@museu.org'', ''Teste'', ''', @hash, ''', ''Silva'', ''ADMIN'')'));

-- Resultado ANTES x DEPOIS
SELECT caso,
       MAX(CASE WHEN fase = 'ANTES'  THEN resultado END) AS antes,
       MAX(CASE WHEN fase = 'DEPOIS' THEN resultado END) AS depois,
       IF(SUM(situacao = 'DIVERGENTE') = 0, 'PASSOU', 'FALHOU') AS teste,
       MAX(CASE WHEN fase = 'DEPOIS' THEN mensagem END) AS mensagem_do_mysql
FROM teste_resultado
WHERE melhoria = @m
GROUP BY caso
ORDER BY MIN(id);
