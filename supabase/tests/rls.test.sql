-- Policies de RLS lidas pelos papéis do Supabase (anon e authenticated).
--
-- O Supabase concede SELECT a esses papéis por padrão; os stubs não. Cada teste
-- concede dentro da própria transação, que é desfeita no fim.

\set ON_ERROR_STOP 1
SET client_min_messages = notice;

-- ─── Visitante lê o catálogo sem recursão na policy de user_profiles ─────────
BEGIN;
GRANT SELECT ON products, user_profiles TO anon;
SET LOCAL ROLE anon;
DO $$
BEGIN
  ASSERT (SELECT count(*) FROM products) > 0,
    'o visitante deveria ver os produtos ativos';
  RAISE NOTICE 'ok  visitante lê produtos sem recursão na policy de user_profiles';
END $$;
ROLLBACK;

-- ─── Admin enxerga todos os perfis; cliente só o próprio ─────────────────────
BEGIN;
INSERT INTO auth.users (id, email) VALUES
  ('00000000-0000-0000-0000-00000000a001', 'admin@example.test'),
  ('00000000-0000-0000-0000-00000000c001', 'cliente@example.test');
INSERT INTO user_profiles (id, role) VALUES
  ('00000000-0000-0000-0000-00000000a001', 'admin'),
  ('00000000-0000-0000-0000-00000000c001', 'customer')
ON CONFLICT (id) DO UPDATE SET role = excluded.role;
GRANT SELECT ON user_profiles TO authenticated;
SET LOCAL ROLE authenticated;

SELECT set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000a001', true);
DO $$
BEGIN
  ASSERT (SELECT count(*) FROM user_profiles) >= 2,
    'o admin deveria ver todos os perfis';
  RAISE NOTICE 'ok  admin lê todos os perfis';
END $$;

SELECT set_config('request.jwt.claim.sub', '00000000-0000-0000-0000-00000000c001', true);
DO $$
BEGIN
  ASSERT (SELECT count(*) FROM user_profiles) = 1,
    'o cliente deveria ver só o próprio perfil';
  RAISE NOTICE 'ok  cliente lê só o próprio perfil';
END $$;
ROLLBACK;
