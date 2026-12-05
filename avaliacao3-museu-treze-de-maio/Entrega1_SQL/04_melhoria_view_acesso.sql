-- =====================================================================
-- MELHORIA 4 — View de catálogo público e usuário com acesso restrito
-- Conteúdo da disciplina: Aula 09 — Views; Aula 11 — Gerenciamento de Acessos
-- Pré-requisitos: scripts 00 a 03 executados.
-- =====================================================================
--
-- SITUAÇÃO IDENTIFICADA
--   As notas internas das peças (visibilidade_notas = 0) ficam na mesma
--   tabela dos dados públicos: quem pode ler item_acervo lê as 499 notas
--   internas. E o banco só tem o usuário root, com acesso total.
--
-- PROPOSTA DE SOLUÇÃO
--   * View vw_catalogo_publico: só itens com status 'Ativo', com o código e
--     o ano de cada tipo, e as notas apenas quando forem públicas.
--   * Usuário museu_portal, que só pode consultar essa view.
--
-- JUSTIFICATIVA TÉCNICA
--   A view esconde linhas (itens não ativos) e colunas (notas internas e
--   localização física). Como a view executa com as permissões de quem a
--   criou, o museu_portal lê o catálogo sem ter acesso às tabelas.
--   No MySQL, CREATE USER já cria o login (no SQL Server são LOGIN e USER).
--
-- IMPACTO NA APLICAÇÃO
--   Nenhum: a view não altera tabelas. O usuário museu_portal serve para
--   uma página ou ferramenta de consulta pública.
--   A senha abaixo é só para teste: troque antes de usar em um servidor real.
-- =====================================================================

USE museutrezemaio2;
SET NAMES utf8mb4;
SET SQL_SAFE_UPDATES = 0;

SET @m := 'M4 View e acesso';

-- =====================================================================
-- PARTE A — ANTES
-- =====================================================================
SET @notas_internas := (SELECT COUNT(*) FROM item_acervo WHERE visibilidade_notas = 0 AND notas IS NOT NULL);
CALL teste_verificar(@m, 'Consulta pública não mostra notas internas', 'ANTES', 'NÃO',
  @notas_internas = 0,
  CONCAT(@notas_internas, ' notas internas legíveis por quem consulta item_acervo'));


-- =====================================================================
-- PARTE B — IMPLEMENTAÇÃO
-- =====================================================================

-- B1. View do catálogo público
CREATE OR REPLACE VIEW vw_catalogo_publico AS
SELECT
  i.tipo,
  COALESCE(l.codigo_livro, r.codigo_revista, j.codigo_jornal) AS codigo,
  i.titulo,
  i.subtitulo,
  i.idioma,
  COALESCE(l.ano_publicacao, r.ano, YEAR(j.data))             AS ano,
  e.nome                                                      AS editora,
  CASE WHEN i.visibilidade_notas = 1 THEN i.notas END          AS notas
FROM item_acervo i
LEFT JOIN livro   l ON l.id_item_acervo = i.id_item_acervo
LEFT JOIN revista r ON r.id_item_acervo = i.id_item_acervo
LEFT JOIN jornal  j ON j.id_item_acervo = i.id_item_acervo
LEFT JOIN editora e ON e.id_editora     = i.id_editora
WHERE i.status = 'Ativo';

-- B2. Usuário do portal público: só consulta a view
DROP USER IF EXISTS 'museu_portal'@'%';
CREATE USER 'museu_portal'@'%' IDENTIFIED BY 'Portal#Museu2026';
GRANT SELECT ON museutrezemaio2.vw_catalogo_publico TO 'museu_portal'@'%';


-- =====================================================================
-- PARTE C — DEPOIS
-- =====================================================================
SELECT * FROM vw_catalogo_publico LIMIT 5;

-- as notas que aparecem na view são exatamente as notas públicas dos itens ativos
SET @notas_na_view := (SELECT COUNT(*) FROM vw_catalogo_publico WHERE notas IS NOT NULL);
SET @notas_publicas := (SELECT COUNT(*) FROM item_acervo
                        WHERE status = 'Ativo' AND visibilidade_notas = 1 AND notas IS NOT NULL);
CALL teste_verificar(@m, 'Consulta pública não mostra notas internas', 'DEPOIS', 'SIM',
  @notas_na_view = @notas_publicas,
  CONCAT(@notas_na_view, ' notas no catálogo, todas públicas; nenhuma das ', @notas_internas, ' internas'));

CALL teste_verificar(@m, 'Catálogo mostra só itens com status Ativo', 'DEPOIS', 'SIM',
  (SELECT COUNT(*) FROM vw_catalogo_publico) = (SELECT COUNT(*) FROM item_acervo WHERE status = 'Ativo'),
  CONCAT((SELECT COUNT(*) FROM vw_catalogo_publico), ' de ', (SELECT COUNT(*) FROM item_acervo), ' itens no catálogo'));

-- Permissões do usuário criado
SHOW GRANTS FOR 'museu_portal'@'%';

-- O teste de acesso negado precisa de OUTRA conexão, com o usuário
-- museu_portal: ver o arquivo 04b_teste_acesso_usuario.sql.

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
