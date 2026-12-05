-- =====================================================================
-- MELHORIA 4 (complemento) — Teste com o usuário museu_portal
--
-- NÃO execute como root. No Workbench, crie uma conexão nova com o
-- usuário museu_portal (senha de teste: Portal#Museu2026) e execute um
-- comando por vez (Ctrl+Enter): os marcados "ESPERADO: ERRO 1142"
-- falham de propósito.
-- =====================================================================

USE museutrezemaio2;

SELECT CURRENT_USER() AS conectado_como;

-- ESPERADO: OK — o catálogo público
SELECT COUNT(*) AS itens_no_catalogo FROM vw_catalogo_publico;

-- ESPERADO: ERRO 1142 — sem acesso à tabela com notas internas
SELECT titulo, notas, localizacao_acervo FROM item_acervo LIMIT 3;

-- ESPERADO: ERRO 1142 — sem acesso às senhas
SELECT email, senha FROM usuario;

-- ESPERADO: ERRO 1142 — não pode alterar dados
UPDATE item_acervo SET status = 'Inativo' WHERE id_item_acervo = 1;
