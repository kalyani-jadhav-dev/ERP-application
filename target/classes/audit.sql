-- =====================================================================
-- AUDIT LOGGING (PostgreSQL triggers)
-- Safe to run many times (idempotent). The app also runs this file
-- automatically at startup (see DB.ensureSchema), so running it by hand is optional.
--
-- What it does:
--   * every INSERT / UPDATE / DELETE on the main tables is written to audit_log
--   * UPDATE rows store ONLY the columns that changed (old value -> new value)
--   * the user's password hash is never stored (a password change shows as [changed])
--   * the app tells the trigger WHO made the change via  set_config('app.user_id', ...)
--   * audit_log is append-only: UPDATE / DELETE / TRUNCATE on it are blocked
-- =====================================================================

CREATE TABLE IF NOT EXISTS audit_log(
  id          BIGSERIAL PRIMARY KEY,
  changed_at  TIMESTAMPTZ NOT NULL DEFAULT now(),
  actor_id    INT,                      -- no FOREIGN KEY on purpose: log must survive user deletion
  actor_name  VARCHAR(100),             -- snapshot of the name/role at the time of the change
  actor_role  VARCHAR(10),
  ip_address  VARCHAR(64),
  table_name  VARCHAR(50) NOT NULL,     -- users, exams, attendance ... or 'auth' for login events
  action      VARCHAR(15) NOT NULL,     -- INSERT | UPDATE | DELETE | LOGIN | LOGIN_FAILED | LOGOUT
  row_id      VARCHAR(30),
  old_data    JSONB,
  new_data    JSONB
);
CREATE INDEX IF NOT EXISTS idx_audit_changed_at ON audit_log(changed_at DESC);
CREATE INDEX IF NOT EXISTS idx_audit_table_action ON audit_log(table_name, action);

-- Generic trigger function: works for every table that has an "id" column.
CREATE OR REPLACE FUNCTION audit_row_change() RETURNS trigger AS $$
DECLARE
  v_old JSONB;  v_new JSONB;  v_oldchg JSONB;  v_newchg JSONB;
  v_actor INT;  v_name TEXT;  v_role TEXT;  v_id TEXT;
BEGIN
  v_actor := NULLIF(current_setting('app.user_id', true), '')::int;
  IF v_actor IS NOT NULL THEN
    SELECT name, role INTO v_name, v_role FROM users WHERE id = v_actor;
  END IF;

  IF TG_OP = 'INSERT' THEN
    v_id  := to_jsonb(NEW)->>'id';
    v_new := to_jsonb(NEW) - 'password';
  ELSIF TG_OP = 'DELETE' THEN
    v_id  := to_jsonb(OLD)->>'id';
    v_old := to_jsonb(OLD) - 'password';
  ELSE  -- UPDATE
    v_id  := to_jsonb(NEW)->>'id';
    v_old := to_jsonb(OLD);
    v_new := to_jsonb(NEW);
    IF v_old->'password' IS DISTINCT FROM v_new->'password' THEN      -- never store hashes
      v_old := jsonb_set(v_old, '{password}', '"[hidden]"');
      v_new := jsonb_set(v_new, '{password}', '"[changed]"');
    ELSE
      v_old := v_old - 'password';
      v_new := v_new - 'password';
    END IF;
    -- keep only the columns that really changed
    SELECT jsonb_object_agg(n.key, v_old->n.key), jsonb_object_agg(n.key, n.value)
      INTO v_oldchg, v_newchg
      FROM jsonb_each(v_new) n
     WHERE v_old->n.key IS DISTINCT FROM n.value;
    IF v_newchg IS NULL THEN RETURN NULL; END IF;                     -- nothing changed: no log row
    v_old := v_oldchg;  v_new := v_newchg;
  END IF;

  INSERT INTO audit_log(actor_id, actor_name, actor_role, ip_address, table_name, action, row_id, old_data, new_data)
  VALUES (v_actor, v_name, v_role, NULLIF(current_setting('app.ip', true), ''),
          TG_TABLE_NAME, TG_OP, v_id, v_old, v_new);
  RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Makes audit_log append-only.
CREATE OR REPLACE FUNCTION audit_log_protect() RETURNS trigger AS $$
BEGIN
  RAISE EXCEPTION 'audit_log is append-only (% is not allowed)', TG_OP;
END;
$$ LANGUAGE plpgsql;

-- Attach the triggers (only where they do not exist yet).
DO $$
DECLARE t TEXT;
BEGIN
  FOREACH t IN ARRAY ARRAY['users','subjects','attendance','quizzes','questions','results','exams','exam_forms'] LOOP
    IF to_regclass(t) IS NOT NULL
       AND NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgrelid = to_regclass(t) AND tgname = 'trg_audit') THEN
      EXECUTE format('CREATE TRIGGER trg_audit AFTER INSERT OR UPDATE OR DELETE ON %I '
                     'FOR EACH ROW EXECUTE PROCEDURE audit_row_change()', t);
    END IF;
  END LOOP;

  IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgrelid = 'audit_log'::regclass AND tgname = 'trg_audit_protect_row') THEN
    CREATE TRIGGER trg_audit_protect_row BEFORE UPDATE OR DELETE ON audit_log
      FOR EACH ROW EXECUTE PROCEDURE audit_log_protect();
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_trigger WHERE tgrelid = 'audit_log'::regclass AND tgname = 'trg_audit_protect_truncate') THEN
    CREATE TRIGGER trg_audit_protect_truncate BEFORE TRUNCATE ON audit_log
      FOR EACH STATEMENT EXECUTE PROCEDURE audit_log_protect();
  END IF;
END $$;
