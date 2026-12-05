-- =====================================================================
-- MELHORIA 2 — Trigger de histórico de status e localização
-- Conteúdo da disciplina: Aula 07 — Triggers
-- Pré-requisitos: scripts 00 e 01 executados.
-- =====================================================================
--
-- SITUAÇÃO IDENTIFICADA
--   Quando o status de uma peça muda (ex.: vai para Restauração) ou ela
--   troca de sala/estante, o valor antigo é sobrescrito. Não há como saber
--   onde a peça estava antes, quando mudou nem quem alterou.
--
-- PROPOSTA DE SOLUÇÃO
--   Tabela historico_item e um trigger AFTER UPDATE em item_acervo que
--   grava uma linha sempre que o status ou a localização mudam.
--
-- JUSTIFICATIVA TÉCNICA
--   O trigger é disparado pelo próprio banco: o histórico é gravado mesmo
--   que a alteração venha da aplicação, de um script ou do Workbench.
--   Detalhe do MySQL: o trigger dispara mesmo quando o UPDATE regrava os
--   mesmos valores (o Hibernate faz isso a cada save). Por isso o IF
--   compara o valor antigo (OLD) com o novo (NEW) antes de gravar.
--
-- IMPACTO NA APLICAÇÃO
--   Nenhum: a aplicação não precisa mudar. Cada alteração real de status
--   ou localização gera uma inserção a mais (custo muito pequeno).
-- =====================================================================

USE museutrezemaio2;
SET NAMES utf8mb4;
SET SQL_SAFE_UPDATES = 0;

SET @m := 'M2 Trigger de histórico';

-- =====================================================================
-- PARTE A — ANTES: alterar uma peça não deixa rastro
-- =====================================================================
CALL teste_verificar(@m, 'Mudança de status e localização fica registrada', 'ANTES', 'NÃO',
  (SELECT COUNT(*) FROM information_schema.TABLES
   WHERE TABLE_SCHEMA = 'museutrezemaio2' AND TABLE_NAME = 'historico_item') > 0,
  'Não existe histórico: o valor antigo é perdido');


-- =====================================================================
-- PARTE B — IMPLEMENTAÇÃO
-- =====================================================================
CREATE TABLE IF NOT EXISTS historico_item (
  id_historico         INT AUTO_INCREMENT PRIMARY KEY,
  id_item_acervo       INT          NOT NULL,
  status_anterior      VARCHAR(255) NOT NULL,
  status_novo          VARCHAR(255) NOT NULL,
  localizacao_anterior VARCHAR(255) NOT NULL,
  localizacao_nova     VARCHAR(255) NOT NULL,
  usuario              VARCHAR(288) NOT NULL,                       -- conta que fez a alteração
  data_hora            DATETIME     NOT NULL DEFAULT CURRENT_TIMESTAMP,
  FOREIGN KEY (id_item_acervo) REFERENCES item_acervo (id_item_acervo)
);

DROP TRIGGER IF EXISTS trg_item_acervo_historico;

DELIMITER $$

CREATE TRIGGER trg_item_acervo_historico
AFTER UPDATE ON item_acervo
FOR EACH ROW
BEGIN
  -- só grava se o status ou a localização realmente mudaram
  IF OLD.status <> NEW.status OR OLD.localizacao_acervo <> NEW.localizacao_acervo THEN
    INSERT INTO historico_item (id_item_acervo, status_anterior, status_novo,
                                localizacao_anterior, localizacao_nova, usuario)
    VALUES (NEW.id_item_acervo, OLD.status, NEW.status,
            OLD.localizacao_acervo, NEW.localizacao_acervo, USER());
  END IF;
END$$

DELIMITER ;


-- =====================================================================
-- PARTE C — DEPOIS
-- =====================================================================

-- guarda os valores originais do item 25 para restaurar no final
SELECT status, localizacao_acervo INTO @status_original, @local_original
FROM item_acervo WHERE id_item_acervo = 25;

-- C1. A peça vai para restauração
UPDATE item_acervo
   SET status = 'Restauração', localizacao_acervo = 'Laboratório de Conservação'
 WHERE id_item_acervo = 25;

SET @qtd_apos_mudanca := (SELECT COUNT(*) FROM historico_item WHERE id_item_acervo = 25);

-- C2. UPDATE que regrava os mesmos valores (como o Hibernate faz)
UPDATE item_acervo SET status = status WHERE id_item_acervo = 25;

SET @qtd_apos_regravacao := (SELECT COUNT(*) FROM historico_item WHERE id_item_acervo = 25);

-- C3. A peça volta ao estado original (também fica registrado)
UPDATE item_acervo
   SET status = @status_original, localizacao_acervo = @local_original
 WHERE id_item_acervo = 25;

-- histórico do item 25
SELECT * FROM historico_item WHERE id_item_acervo = 25 ORDER BY id_historico;

CALL teste_verificar(@m, 'Mudança de status e localização fica registrada', 'DEPOIS', 'SIM',
  @qtd_apos_mudanca = 1,
  'Valor antigo, valor novo, usuário e data/hora gravados em historico_item');
CALL teste_verificar(@m, 'UPDATE que não muda nada não gera registro', 'DEPOIS', 'SIM',
  @qtd_apos_regravacao = @qtd_apos_mudanca,
  'O IF compara OLD e NEW antes de gravar');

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
