-- =====================================================================
-- MSU iOrg - Database script for Supabase (PostgreSQL 15+)   v3
--
-- HOW TO RUN: Supabase Dashboard > SQL Editor > New query >
--             paste this whole file > Run.
--
-- Architecture (v3): NO PHP. The browser talks to Supabase directly
-- with supabase-js and the PUBLISHABLE key.
--   * Logins and passwords are handled by Supabase Auth (auth.users).
--     public.users holds the profile and is linked by auth_id.
--   * Row Level Security (RLS) policies below decide what each signed-in
--     user may read and change. They are the security of the app:
--     anything a policy allows, any user can do from the browser console.
--   * Actions with several steps (approve, reject, withdraw, deactivate)
--     are SECURITY DEFINER functions called with supabase.rpc(...).
--   * Never put the SECRET key or the database password in JavaScript.
--
-- PostgreSQL features used:
--   * partial unique indexes enforce BR-07 and BR-09
--   * CHECK constraints instead of ENUMs
--   * decision functions run as one transaction (BR-06, BR-09, FR-019 - FR-021)
-- =====================================================================

-- Optional: start clean (uncomment to re-run from scratch; deletes data)
-- DROP TABLE IF EXISTS audit_log, notifications, members,
--   membership_applications, announcements, officers, org_admins,
--   organizations, users, categories, roles CASCADE;
-- DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
-- DROP FUNCTION IF EXISTS handle_new_user, app_user_id, is_osa_admin,
--   is_org_admin, set_date_updated, set_date_edited, guard_org_status,
--   approve_application, reject_application, withdraw_application,
--   set_user_status CASCADE;

-- ---------------------------------------------------------------------
-- ROLES  (Student, OSA Admin). Org Admin rights live in ORG_ADMINS.
-- ---------------------------------------------------------------------
CREATE TABLE roles (
  role_id    SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  role_name  VARCHAR(30) NOT NULL UNIQUE
);

-- ---------------------------------------------------------------------
-- CATEGORIES
-- ---------------------------------------------------------------------
CREATE TABLE categories (
  category_id    SMALLINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  category_name  VARCHAR(50) NOT NULL UNIQUE
);

-- ---------------------------------------------------------------------
-- USERS  (profile; the password lives in Supabase Auth)
-- ---------------------------------------------------------------------
CREATE TABLE users (
  user_id               INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  auth_id               UUID         NOT NULL UNIQUE REFERENCES auth.users (id) ON DELETE CASCADE,
  role_id               SMALLINT     NOT NULL REFERENCES roles (role_id),
  first_name            VARCHAR(75)  NOT NULL,
  last_name             VARCHAR(75)  NOT NULL,
  student_id            VARCHAR(20)  UNIQUE,              -- NULL for OSA staff
  college               VARCHAR(100),
  email                 VARCHAR(150) NOT NULL,            -- copied from auth.users
  status                VARCHAR(10)  NOT NULL DEFAULT 'Active'
                        CHECK (status IN ('Active','Inactive')),
  privacy_consent_at    TIMESTAMPTZ,                      -- RA 10173 consent
  date_registered       TIMESTAMPTZ  NOT NULL DEFAULT now(),
  CHECK (email ~* '^[^@\s]+@[^@\s]+\.[^@\s]+$')
);
-- Email is unique regardless of upper/lower case (BR-05)
CREATE UNIQUE INDEX uq_users_email_lower ON users (lower(email));
CREATE INDEX idx_users_role_status ON users (role_id, status);
CREATE INDEX idx_users_name ON users (lower(last_name), lower(first_name));

-- ---------------------------------------------------------------------
-- ORGANIZATIONS
-- ---------------------------------------------------------------------
CREATE TABLE organizations (
  organization_id          INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  category_id              SMALLINT     NOT NULL REFERENCES categories (category_id),
  organization_name        VARCHAR(150) NOT NULL,
  acronym                  VARCHAR(10),
  college                  VARCHAR(100) NOT NULL DEFAULT 'University-wide',
  adviser                  VARCHAR(150),
  founded_year             SMALLINT CHECK (founded_year BETWEEN 1900 AND 2100),
  meeting_schedule         VARCHAR(100),
  description              TEXT         NOT NULL,
  mission_vision           TEXT,
  logo_path                VARCHAR(255),    -- Supabase Storage path
  contact_details          VARCHAR(255),
  membership_requirements  TEXT,
  status                   VARCHAR(10)  NOT NULL DEFAULT 'Active'
                           CHECK (status IN ('Active','Inactive')),
  submission_status        VARCHAR(10)  NOT NULL DEFAULT 'Open'
                           CHECK (submission_status IN ('Open','Closed')),
  date_created             TIMESTAMPTZ  NOT NULL DEFAULT now(),
  date_updated             TIMESTAMPTZ
);
CREATE UNIQUE INDEX uq_org_name_lower ON organizations (lower(organization_name));  -- BR-15
CREATE INDEX idx_org_status_category ON organizations (status, category_id);
CREATE INDEX idx_org_college ON organizations (college);

-- ---------------------------------------------------------------------
-- ORG_ADMINS  (a Student can administer an organization)
-- ---------------------------------------------------------------------
CREATE TABLE org_admins (
  user_id          INTEGER     NOT NULL REFERENCES users (user_id),
  organization_id  INTEGER     NOT NULL REFERENCES organizations (organization_id),
  assigned_by      INTEGER     NOT NULL REFERENCES users (user_id),
  date_assigned    TIMESTAMPTZ NOT NULL DEFAULT now(),
  PRIMARY KEY (user_id, organization_id)
);
CREATE INDEX idx_org_admins_org ON org_admins (organization_id);

-- ---------------------------------------------------------------------
-- OFFICERS  (display records only)
-- ---------------------------------------------------------------------
CREATE TABLE officers (
  officer_id       INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  organization_id  INTEGER      NOT NULL REFERENCES organizations (organization_id) ON DELETE CASCADE,
  officer_name     VARCHAR(150) NOT NULL,
  position         VARCHAR(100) NOT NULL,
  display_order    SMALLINT     NOT NULL DEFAULT 0
);
CREATE INDEX idx_officers_org_order ON officers (organization_id, display_order);

-- ---------------------------------------------------------------------
-- ANNOUNCEMENTS  (announcements and events)
-- ---------------------------------------------------------------------
CREATE TABLE announcements (
  announcement_id  INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  organization_id  INTEGER      REFERENCES organizations (organization_id),   -- NULL = campus-wide (OSA)
  posted_by        INTEGER      NOT NULL REFERENCES users (user_id),
  post_type        VARCHAR(12)  NOT NULL CHECK (post_type IN ('Announcement','Event')),
  title            VARCHAR(200) NOT NULL,
  details          TEXT,
  event_date       TIMESTAMPTZ,
  venue            VARCHAR(200),
  date_posted      TIMESTAMPTZ  NOT NULL DEFAULT now(),
  date_edited      TIMESTAMPTZ,
  -- an Announcement needs details
  CONSTRAINT chk_announcement_details CHECK (post_type = 'Event' OR details IS NOT NULL),
  -- BR-12: an Event must have a date and a venue
  CONSTRAINT chk_event_fields CHECK (
    post_type = 'Announcement' OR (event_date IS NOT NULL AND venue IS NOT NULL)
  )
);
CREATE INDEX idx_ann_org_posted ON announcements (organization_id, date_posted DESC);
CREATE INDEX idx_ann_upcoming_events ON announcements (event_date) WHERE post_type = 'Event';

-- ---------------------------------------------------------------------
-- MEMBERSHIP_APPLICATIONS
-- ---------------------------------------------------------------------
CREATE TABLE membership_applications (
  application_id      INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  student_user_id     INTEGER      NOT NULL REFERENCES users (user_id),
  organization_id     INTEGER      NOT NULL REFERENCES organizations (organization_id),
  reviewed_by         INTEGER      REFERENCES users (user_id),
  year_level          VARCHAR(20)  NOT NULL,
  program             VARCHAR(100) NOT NULL,
  contact_number      VARCHAR(20)  NOT NULL,
  reason_for_joining  TEXT         NOT NULL,
  status              VARCHAR(10)  NOT NULL DEFAULT 'Pending'
                      CHECK (status IN ('Pending','Approved','Rejected','Withdrawn')),
  remark              VARCHAR(500),
  date_submitted      TIMESTAMPTZ  NOT NULL DEFAULT now(),
  date_reviewed       TIMESTAMPTZ
);
-- BR-07: only ONE Pending application per student per organization.
CREATE UNIQUE INDEX uq_one_pending_per_org
  ON membership_applications (student_user_id, organization_id)
  WHERE status = 'Pending';
CREATE INDEX idx_app_org_status ON membership_applications (organization_id, status, date_submitted);
CREATE INDEX idx_app_student ON membership_applications (student_user_id, date_submitted DESC);

-- ---------------------------------------------------------------------
-- MEMBERS
-- ---------------------------------------------------------------------
CREATE TABLE members (
  member_id        INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id          INTEGER     NOT NULL REFERENCES users (user_id),
  organization_id  INTEGER     NOT NULL REFERENCES organizations (organization_id),
  application_id   INTEGER     NOT NULL UNIQUE REFERENCES membership_applications (application_id),
  status           VARCHAR(10) NOT NULL DEFAULT 'Active'
                   CHECK (status IN ('Active','Removed','Left')),
  date_joined      TIMESTAMPTZ NOT NULL DEFAULT now(),
  date_removed     TIMESTAMPTZ
);
-- BR-09: only ONE Active membership per student per organization.
CREATE UNIQUE INDEX uq_one_active_membership
  ON members (user_id, organization_id)
  WHERE status = 'Active';
CREATE INDEX idx_members_org_status ON members (organization_id, status);

-- ---------------------------------------------------------------------
-- NOTIFICATIONS
-- ---------------------------------------------------------------------
CREATE TABLE notifications (
  notification_id  INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  user_id          INTEGER      NOT NULL REFERENCES users (user_id),
  message          VARCHAR(255) NOT NULL,
  link             VARCHAR(255),
  is_read          BOOLEAN      NOT NULL DEFAULT FALSE,
  date_created     TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX idx_notif_user_unread ON notifications (user_id, is_read, date_created DESC);

-- ---------------------------------------------------------------------
-- AUDIT_LOG  (written only by the functions below)
-- ---------------------------------------------------------------------
CREATE TABLE audit_log (
  log_id       BIGINT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  actor_id     INTEGER      NOT NULL REFERENCES users (user_id),
  action       VARCHAR(50)  NOT NULL,    -- e.g. 'USER_DEACTIVATE', 'APP_APPROVE'
  target_type  VARCHAR(30)  NOT NULL,    -- e.g. 'user', 'organization', 'application'
  target_id    INTEGER      NOT NULL,
  details      VARCHAR(500),
  created_at   TIMESTAMPTZ  NOT NULL DEFAULT now()
);
CREATE INDEX idx_audit_target ON audit_log (target_type, target_id);
CREATE INDEX idx_audit_actor ON audit_log (actor_id, created_at);

-- =====================================================================
-- HELPER FUNCTIONS used by the RLS policies
-- SECURITY DEFINER lets them read users/org_admins without being
-- blocked by RLS themselves (and avoids policy recursion).
-- =====================================================================

-- The signed-in user's users.user_id (NULL if not signed in or Inactive)
CREATE FUNCTION app_user_id() RETURNS INTEGER
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT user_id FROM users WHERE auth_id = auth.uid() AND status = 'Active'
$$;

CREATE FUNCTION is_osa_admin() RETURNS BOOLEAN
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM users u JOIN roles r ON r.role_id = u.role_id
     WHERE u.auth_id = auth.uid() AND u.status = 'Active'
       AND r.role_name = 'OSA Admin')
$$;

CREATE FUNCTION is_org_admin(p_org_id INTEGER) RETURNS BOOLEAN
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT EXISTS (
    SELECT 1 FROM org_admins oa
     WHERE oa.organization_id = p_org_id AND oa.user_id = app_user_id())
$$;

-- Fill in the poster / applicant / assigner automatically
ALTER TABLE announcements           ALTER COLUMN posted_by       SET DEFAULT app_user_id();
ALTER TABLE membership_applications ALTER COLUMN student_user_id SET DEFAULT app_user_id();
ALTER TABLE org_admins              ALTER COLUMN assigned_by     SET DEFAULT app_user_id();

-- =====================================================================
-- TRIGGERS
-- =====================================================================

-- New Supabase Auth sign-up -> create the matching profile row (Student).
-- The sign-up form passes the profile in options.data (raw_user_meta_data).
CREATE FUNCTION handle_new_user() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  m JSONB := COALESCE(NEW.raw_user_meta_data, '{}'::jsonb);
BEGIN
  INSERT INTO public.users (auth_id, role_id, first_name, last_name,
                            student_id, college, email, privacy_consent_at)
  VALUES (
    NEW.id,
    (SELECT role_id FROM roles WHERE role_name = 'Student'),
    COALESCE(NULLIF(trim(m->>'first_name'), ''), 'New'),
    COALESCE(NULLIF(trim(m->>'last_name'),  ''), 'User'),
    NULLIF(trim(m->>'student_id'), ''),
    NULLIF(trim(m->>'college'), ''),
    NEW.email,
    CASE WHEN (m->>'privacy_consent')::boolean THEN now() END
  );
  RETURN NEW;
END $$;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION handle_new_user();

-- keep organizations.date_updated current
CREATE FUNCTION set_date_updated() RETURNS trigger
LANGUAGE plpgsql SET search_path = public AS $$
BEGIN
  NEW.date_updated := now();
  RETURN NEW;
END $$;

CREATE TRIGGER trg_org_date_updated
  BEFORE UPDATE ON organizations
  FOR EACH ROW EXECUTE FUNCTION set_date_updated();

-- keep announcements.date_edited current
CREATE FUNCTION set_date_edited() RETURNS trigger
LANGUAGE plpgsql SET search_path = public AS $$
BEGIN
  NEW.date_edited := now();
  RETURN NEW;
END $$;

CREATE TRIGGER trg_ann_date_edited
  BEFORE UPDATE ON announcements
  FOR EACH ROW EXECUTE FUNCTION set_date_edited();

-- Org Admins may edit their organization's profile, but only the OSA
-- may activate/deactivate it. (Skipped for the SQL Editor, where
-- auth.uid() is NULL.)
CREATE FUNCTION guard_org_status() RETURNS trigger
LANGUAGE plpgsql SET search_path = public AS $$
BEGIN
  IF auth.uid() IS NOT NULL AND NEW.status IS DISTINCT FROM OLD.status
     AND NOT is_osa_admin() THEN
    RAISE EXCEPTION 'Only the OSA can change an organization''s status';
  END IF;
  RETURN NEW;
END $$;

CREATE TRIGGER trg_org_guard_status
  BEFORE UPDATE ON organizations
  FOR EACH ROW EXECUTE FUNCTION guard_org_status();

-- =====================================================================
-- ACTION FUNCTIONS  (call from JS:  supabase.rpc('approve_application',
--                    { p_app_id: 12, p_remark: 'Welcome!' }) )
-- Each runs as one transaction: if any step fails, nothing is saved.
-- The acting user is always the signed-in user, never a parameter.
-- =====================================================================

-- FR-019, BR-06, BR-09. Returns FALSE if the application is not Pending
-- or the caller is not an admin of that organization.
CREATE FUNCTION approve_application(p_app_id INTEGER, p_remark TEXT DEFAULT NULL)
RETURNS BOOLEAN
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_me  INTEGER := app_user_id();
  v_app membership_applications%ROWTYPE;
  v_org_name TEXT;
BEGIN
  UPDATE membership_applications a
     SET status = 'Approved', reviewed_by = v_me,
         remark = p_remark, date_reviewed = now()
   WHERE a.application_id = p_app_id
     AND a.status = 'Pending'
     AND is_org_admin(a.organization_id)
  RETURNING * INTO v_app;

  IF NOT FOUND THEN
    RETURN FALSE;
  END IF;

  INSERT INTO members (user_id, organization_id, application_id)
  VALUES (v_app.student_user_id, v_app.organization_id, v_app.application_id);

  SELECT organization_name INTO v_org_name
    FROM organizations WHERE organization_id = v_app.organization_id;

  INSERT INTO notifications (user_id, message, link)
  VALUES (v_app.student_user_id,
          'Your application to ' || v_org_name || ' was approved.',
          'applications/my-applications.html');

  INSERT INTO audit_log (actor_id, action, target_type, target_id, details)
  VALUES (v_me, 'APP_APPROVE', 'application', p_app_id, p_remark);

  RETURN TRUE;
END $$;

-- FR-020
CREATE FUNCTION reject_application(p_app_id INTEGER, p_remark TEXT DEFAULT NULL)
RETURNS BOOLEAN
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_me  INTEGER := app_user_id();
  v_app membership_applications%ROWTYPE;
  v_org_name TEXT;
BEGIN
  UPDATE membership_applications a
     SET status = 'Rejected', reviewed_by = v_me,
         remark = p_remark, date_reviewed = now()
   WHERE a.application_id = p_app_id
     AND a.status = 'Pending'
     AND is_org_admin(a.organization_id)
  RETURNING * INTO v_app;

  IF NOT FOUND THEN
    RETURN FALSE;
  END IF;

  SELECT organization_name INTO v_org_name
    FROM organizations WHERE organization_id = v_app.organization_id;

  INSERT INTO notifications (user_id, message, link)
  VALUES (v_app.student_user_id,
          'Your application to ' || v_org_name || ' was not approved.',
          'applications/my-applications.html');

  INSERT INTO audit_log (actor_id, action, target_type, target_id, details)
  VALUES (v_me, 'APP_REJECT', 'application', p_app_id, p_remark);

  RETURN TRUE;
END $$;

-- A student withdraws their own Pending application.
CREATE FUNCTION withdraw_application(p_app_id INTEGER)
RETURNS BOOLEAN
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  UPDATE membership_applications
     SET status = 'Withdrawn'
   WHERE application_id = p_app_id
     AND status = 'Pending'
     AND student_user_id = app_user_id();
  RETURN FOUND;
END $$;

-- UC14: the OSA activates/deactivates an account.
CREATE FUNCTION set_user_status(p_user_id INTEGER, p_status TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF NOT is_osa_admin() OR p_user_id = app_user_id() THEN
    RETURN FALSE;               -- not allowed, or deactivating yourself
  END IF;

  UPDATE users SET status = p_status WHERE user_id = p_user_id;
  IF NOT FOUND THEN
    RETURN FALSE;
  END IF;

  INSERT INTO audit_log (actor_id, action, target_type, target_id)
  VALUES (app_user_id(),
          CASE WHEN p_status = 'Active' THEN 'USER_ACTIVATE' ELSE 'USER_DEACTIVATE' END,
          'user', p_user_id);
  RETURN TRUE;
END $$;

-- =====================================================================
-- ROW LEVEL SECURITY POLICIES
-- anon          = not signed in (publishable key only)
-- authenticated = signed in through Supabase Auth
-- No policy = no access. Every table has RLS on.
-- =====================================================================
ALTER TABLE roles                   ENABLE ROW LEVEL SECURITY;
ALTER TABLE categories              ENABLE ROW LEVEL SECURITY;
ALTER TABLE users                   ENABLE ROW LEVEL SECURITY;
ALTER TABLE organizations           ENABLE ROW LEVEL SECURITY;
ALTER TABLE org_admins              ENABLE ROW LEVEL SECURITY;
ALTER TABLE officers                ENABLE ROW LEVEL SECURITY;
ALTER TABLE announcements           ENABLE ROW LEVEL SECURITY;
ALTER TABLE membership_applications ENABLE ROW LEVEL SECURITY;
ALTER TABLE members                 ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications           ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_log               ENABLE ROW LEVEL SECURITY;

-- ROLES, CATEGORIES: anyone can read
CREATE POLICY roles_read ON roles FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY categories_read ON categories FOR SELECT TO anon, authenticated USING (true);

-- USERS: yourself, the OSA, and org admins (for their applicants/members)
CREATE POLICY users_read ON users FOR SELECT TO authenticated USING (
  auth_id = auth.uid()
  OR is_osa_admin()
  OR EXISTS (SELECT 1 FROM membership_applications a
              WHERE a.student_user_id = users.user_id
                AND is_org_admin(a.organization_id))
);
-- Edit your own profile (only the columns granted further below)
CREATE POLICY users_update_self ON users FOR UPDATE TO authenticated
  USING (auth_id = auth.uid()) WITH CHECK (auth_id = auth.uid());

-- ORGANIZATIONS: the public directory shows Active ones (UC03)
CREATE POLICY orgs_read ON organizations FOR SELECT TO anon, authenticated USING (
  status = 'Active' OR is_osa_admin() OR is_org_admin(organization_id)
);
CREATE POLICY orgs_insert ON organizations FOR INSERT TO authenticated
  WITH CHECK (is_osa_admin());
CREATE POLICY orgs_update ON organizations FOR UPDATE TO authenticated
  USING (is_osa_admin() OR is_org_admin(organization_id))
  WITH CHECK (is_osa_admin() OR is_org_admin(organization_id));

-- ORG_ADMINS: signed-in users can see who manages what; only the OSA assigns
CREATE POLICY org_admins_read ON org_admins FOR SELECT TO authenticated USING (true);
CREATE POLICY org_admins_insert ON org_admins FOR INSERT TO authenticated
  WITH CHECK (is_osa_admin() AND assigned_by = app_user_id());
CREATE POLICY org_admins_delete ON org_admins FOR DELETE TO authenticated
  USING (is_osa_admin());

-- OFFICERS: public; managed by the org's admins or the OSA
CREATE POLICY officers_read ON officers FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY officers_write ON officers FOR ALL TO authenticated
  USING (is_osa_admin() OR is_org_admin(organization_id))
  WITH CHECK (is_osa_admin() OR is_org_admin(organization_id));

-- ANNOUNCEMENTS: public if the organization is visible (or campus-wide)
CREATE POLICY ann_read ON announcements FOR SELECT TO anon, authenticated USING (
  organization_id IS NULL
  OR EXISTS (SELECT 1 FROM organizations o
              WHERE o.organization_id = announcements.organization_id)
);
CREATE POLICY ann_insert ON announcements FOR INSERT TO authenticated WITH CHECK (
  posted_by = app_user_id()
  AND ( (organization_id IS NULL AND is_osa_admin())
        OR is_org_admin(organization_id) )
);
CREATE POLICY ann_update ON announcements FOR UPDATE TO authenticated
  USING (  (organization_id IS NULL AND is_osa_admin()) OR is_org_admin(organization_id))
  WITH CHECK ((organization_id IS NULL AND is_osa_admin()) OR is_org_admin(organization_id));
CREATE POLICY ann_delete ON announcements FOR DELETE TO authenticated
  USING (  (organization_id IS NULL AND is_osa_admin()) OR is_org_admin(organization_id));

-- MEMBERSHIP_APPLICATIONS: the applicant, the org's admins, the OSA.
-- Students apply with insert; status changes go through the functions.
CREATE POLICY apps_read ON membership_applications FOR SELECT TO authenticated USING (
  student_user_id = app_user_id()
  OR is_org_admin(organization_id)
  OR is_osa_admin()
);
CREATE POLICY apps_insert ON membership_applications FOR INSERT TO authenticated WITH CHECK (
  student_user_id = app_user_id()
  AND status = 'Pending'
  AND reviewed_by IS NULL AND remark IS NULL AND date_reviewed IS NULL
  AND EXISTS (SELECT 1 FROM organizations o
               WHERE o.organization_id = membership_applications.organization_id
                 AND o.status = 'Active' AND o.submission_status = 'Open')
);

-- MEMBERS: the member, the org's admins, the OSA. Org admins can remove.
CREATE POLICY members_read ON members FOR SELECT TO authenticated USING (
  user_id = app_user_id() OR is_org_admin(organization_id) OR is_osa_admin()
);
CREATE POLICY members_update ON members FOR UPDATE TO authenticated
  USING (is_org_admin(organization_id)) WITH CHECK (is_org_admin(organization_id));

-- NOTIFICATIONS: your own; you can only mark them read
CREATE POLICY notif_read ON notifications FOR SELECT TO authenticated
  USING (user_id = app_user_id());
CREATE POLICY notif_update ON notifications FOR UPDATE TO authenticated
  USING (user_id = app_user_id()) WITH CHECK (user_id = app_user_id());

-- AUDIT_LOG: the OSA only
CREATE POLICY audit_read ON audit_log FOR SELECT TO authenticated USING (is_osa_admin());

-- =====================================================================
-- PRIVILEGES  (RLS decides which ROWS; these decide which ACTIONS/COLUMNS)
-- =====================================================================
-- Start from nothing (Supabase grants everything by default), then allow
-- exactly what the app needs.
REVOKE ALL ON ALL TABLES IN SCHEMA public FROM anon, authenticated;
GRANT USAGE ON SCHEMA public TO anon, authenticated;

-- Not signed in: the public directory only
GRANT SELECT ON roles, categories, organizations, officers, announcements TO anon;

-- Signed in
GRANT SELECT ON ALL TABLES IN SCHEMA public TO authenticated;
GRANT INSERT, UPDATE ON organizations TO authenticated;
GRANT INSERT, DELETE ON org_admins TO authenticated;
GRANT INSERT, UPDATE, DELETE ON officers, announcements TO authenticated;
GRANT INSERT ON membership_applications TO authenticated;
-- Column limits: users may not change their own role, status, email or auth link
GRANT UPDATE (first_name, last_name, student_id, college) ON users TO authenticated;
GRANT UPDATE (status, date_removed) ON members TO authenticated;
GRANT UPDATE (is_read) ON notifications TO authenticated;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO authenticated;

-- Functions: lock everything down, then allow what the browser needs
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION app_user_id(), is_osa_admin(), is_org_admin(INTEGER)
  TO anon, authenticated;
GRANT EXECUTE ON FUNCTION approve_application(INTEGER, TEXT),
                          reject_application(INTEGER, TEXT),
                          withdraw_application(INTEGER),
                          set_user_status(INTEGER, TEXT)
  TO authenticated;

-- =====================================================================
-- SEED DATA
-- =====================================================================
INSERT INTO roles (role_name) VALUES ('Student'), ('OSA Admin');

INSERT INTO categories (category_name)
VALUES ('Academic'), ('Cultural'), ('Religious'), ('Sports'), ('Service');

-- =====================================================================
-- FIRST OSA ADMIN  (run separately, AFTER this script)
--   1. Dashboard > Authentication > Users > Add user > Create new user.
--      Enter the OSA email and a password, tick "Auto Confirm User".
--      The trigger above creates the profile as a Student.
--   2. Promote it in the SQL Editor (change the email):
--
-- UPDATE users
--    SET role_id = (SELECT role_id FROM roles WHERE role_name = 'OSA Admin'),
--        first_name = 'OSA', last_name = 'Administrator'
--  WHERE lower(email) = lower('osa.admin@example.edu.ph');
-- =====================================================================
