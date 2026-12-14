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
--   is_org_admin, set_date_updated, set_date_edited, guard_org_update,
--   approve_application, reject_application, withdraw_application,
--   set_user_status, set_user_role, leave_org, remove_member,
--   assign_org_admin, remove_org_admin, org_member_counts,
--   notify_new_application, notify_new_post CASCADE;
-- DROP POLICY IF EXISTS logos_read ON storage.objects;
-- DROP POLICY IF EXISTS logos_insert ON storage.objects;
-- DROP POLICY IF EXISTS logos_update ON storage.objects;
-- DROP POLICY IF EXISTS logos_delete ON storage.objects;
--   (and the photos_* policies, see reset.sql)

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
  application_id   INTEGER     UNIQUE REFERENCES membership_applications (application_id),  -- NULL = added by the OSA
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
-- may change its name, acronym, category, college, founding year or
-- status (BR-11, BR-15). (Skipped for the SQL Editor, where auth.uid()
-- is NULL.)
CREATE FUNCTION guard_org_update() RETURNS trigger
LANGUAGE plpgsql SET search_path = public AS $$
BEGIN
  IF auth.uid() IS NOT NULL AND NOT is_osa_admin() AND (
       NEW.status            IS DISTINCT FROM OLD.status
    OR NEW.organization_name IS DISTINCT FROM OLD.organization_name
    OR NEW.acronym           IS DISTINCT FROM OLD.acronym
    OR NEW.category_id       IS DISTINCT FROM OLD.category_id
    OR NEW.college           IS DISTINCT FROM OLD.college
    OR NEW.founded_year      IS DISTINCT FROM OLD.founded_year) THEN
    RAISE EXCEPTION 'Only the OSA can change this part of an organization';
  END IF;
  RETURN NEW;
END $$;

CREATE TRIGGER trg_org_guard_update
  BEFORE UPDATE ON organizations
  FOR EACH ROW EXECUTE FUNCTION guard_org_update();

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

  IF NOT EXISTS (SELECT 1 FROM members
                  WHERE user_id = v_app.student_user_id
                    AND organization_id = v_app.organization_id
                    AND status = 'Active') THEN
    INSERT INTO members (user_id, organization_id, application_id)
    VALUES (v_app.student_user_id, v_app.organization_id, v_app.application_id);
  END IF;

  SELECT organization_name INTO v_org_name
    FROM organizations WHERE organization_id = v_app.organization_id;

  INSERT INTO notifications (user_id, message, link)
  VALUES (v_app.student_user_id,
          'Your application to ' || v_org_name || ' was approved.',
          'myapps');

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
          'myapps');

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
     SET status = 'Withdrawn', date_reviewed = now()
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

-- UC14, FR-030, BR-13: the OSA changes an account's role.
-- p_role is 'Student' or 'OSA Admin'. The last active OSA Admin can't
-- be demoted. A new OSA Admin stops being an Org Admin (BR-04).
CREATE FUNCTION set_user_role(p_user_id INTEGER, p_role TEXT)
RETURNS BOOLEAN
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_role_id SMALLINT;
  v_osa_id  SMALLINT := (SELECT role_id FROM roles WHERE role_name = 'OSA Admin');
BEGIN
  SELECT role_id INTO v_role_id FROM roles WHERE role_name = p_role;
  IF NOT is_osa_admin() OR v_role_id IS NULL THEN
    RETURN FALSE;
  END IF;
  IF v_role_id <> v_osa_id
     AND EXISTS (SELECT 1 FROM users WHERE user_id = p_user_id AND role_id = v_osa_id)
     AND (SELECT count(*) FROM users WHERE role_id = v_osa_id AND status = 'Active') <= 1 THEN
    RETURN FALSE;               -- last active OSA Admin
  END IF;

  UPDATE users SET role_id = v_role_id WHERE user_id = p_user_id;
  IF NOT FOUND THEN
    RETURN FALSE;
  END IF;
  IF v_role_id = v_osa_id THEN
    DELETE FROM org_admins WHERE user_id = p_user_id;
  END IF;

  INSERT INTO notifications (user_id, message, link)
  VALUES (p_user_id, 'Your account role was changed to ' || p_role || '.', 'dash');
  INSERT INTO audit_log (actor_id, action, target_type, target_id, details)
  VALUES (app_user_id(), 'USER_ROLE', 'user', p_user_id, p_role);
  RETURN TRUE;
END $$;

-- A student leaves an organization. Org Admins can't leave their own.
CREATE FUNCTION leave_org(p_member_id INTEGER)
RETURNS BOOLEAN
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  UPDATE members
     SET status = 'Left', date_removed = now()
   WHERE member_id = p_member_id
     AND status = 'Active'
     AND user_id = app_user_id()
     AND NOT is_org_admin(organization_id);
  RETURN FOUND;
END $$;

-- FR-022, BR-10: an Org Admin removes a member (the record is kept).
CREATE FUNCTION remove_member(p_member_id INTEGER)
RETURNS BOOLEAN
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_m members%ROWTYPE;
BEGIN
  UPDATE members m
     SET status = 'Removed', date_removed = now()
   WHERE m.member_id = p_member_id
     AND m.status = 'Active'
     AND is_org_admin(m.organization_id)
     AND NOT EXISTS (SELECT 1 FROM org_admins oa
                      WHERE oa.user_id = m.user_id
                        AND oa.organization_id = m.organization_id)
  RETURNING * INTO v_m;
  IF NOT FOUND THEN
    RETURN FALSE;
  END IF;

  INSERT INTO notifications (user_id, message)
  SELECT v_m.user_id, 'You were removed from ' || organization_name || '.'
    FROM organizations WHERE organization_id = v_m.organization_id;
  INSERT INTO audit_log (actor_id, action, target_type, target_id)
  VALUES (app_user_id(), 'MEMBER_REMOVE', 'member', p_member_id);
  RETURN TRUE;
END $$;

-- FR-027: the OSA makes a Student an Org Admin of an organization.
-- They become a member if they aren't one, and p_position (optional)
-- adds them to the officers shown on the profile.
CREATE FUNCTION assign_org_admin(p_user_id INTEGER, p_org_id INTEGER, p_position TEXT DEFAULT NULL)
RETURNS BOOLEAN
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_name TEXT;
  v_org  TEXT;
BEGIN
  IF NOT is_osa_admin() THEN
    RETURN FALSE;
  END IF;
  SELECT u.first_name || ' ' || u.last_name INTO v_name
    FROM users u JOIN roles r ON r.role_id = u.role_id
   WHERE u.user_id = p_user_id AND u.status = 'Active' AND r.role_name = 'Student';
  SELECT organization_name INTO v_org
    FROM organizations WHERE organization_id = p_org_id AND status = 'Active';
  IF v_name IS NULL OR v_org IS NULL
     OR EXISTS (SELECT 1 FROM org_admins WHERE user_id = p_user_id AND organization_id = p_org_id) THEN
    RETURN FALSE;
  END IF;

  INSERT INTO org_admins (user_id, organization_id, assigned_by)
  VALUES (p_user_id, p_org_id, app_user_id());

  IF NOT EXISTS (SELECT 1 FROM members WHERE user_id = p_user_id
                    AND organization_id = p_org_id AND status = 'Active') THEN
    INSERT INTO members (user_id, organization_id) VALUES (p_user_id, p_org_id);
  END IF;

  IF NULLIF(trim(p_position), '') IS NOT NULL THEN
    INSERT INTO officers (organization_id, officer_name, position, display_order)
    SELECT p_org_id, v_name, trim(p_position), COALESCE(max(display_order) + 1, 0)
      FROM officers WHERE organization_id = p_org_id;
  END IF;

  INSERT INTO notifications (user_id, message, link)
  VALUES (p_user_id, 'You are now an Org Admin of ' || v_org || '.', 'dash');
  INSERT INTO audit_log (actor_id, action, target_type, target_id, details)
  VALUES (app_user_id(), 'ORGADMIN_ASSIGN', 'user', p_user_id, v_org);
  RETURN TRUE;
END $$;

CREATE FUNCTION remove_org_admin(p_user_id INTEGER, p_org_id INTEGER)
RETURNS BOOLEAN
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  IF NOT is_osa_admin() THEN
    RETURN FALSE;
  END IF;
  DELETE FROM org_admins WHERE user_id = p_user_id AND organization_id = p_org_id;
  IF NOT FOUND THEN
    RETURN FALSE;
  END IF;

  INSERT INTO notifications (user_id, message)
  SELECT p_user_id, 'You are no longer an Org Admin of ' || organization_name || '.'
    FROM organizations WHERE organization_id = p_org_id;
  INSERT INTO audit_log (actor_id, action, target_type, target_id)
  VALUES (app_user_id(), 'ORGADMIN_REMOVE', 'user', p_user_id);
  RETURN TRUE;
END $$;

-- Member counts for the public directory (counts only, no names).
CREATE FUNCTION org_member_counts()
RETURNS TABLE (organization_id INTEGER, members BIGINT)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $$
  SELECT m.organization_id, count(*) FROM members m
   WHERE m.status = 'Active' GROUP BY m.organization_id
$$;

-- FR-013: tell the organization's admins about a new application.
CREATE FUNCTION notify_new_application() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
BEGIN
  INSERT INTO notifications (user_id, message, link)
  SELECT oa.user_id,
         u.first_name || ' ' || u.last_name || ' applied to join ' || o.organization_name,
         'apps'
    FROM org_admins oa
    JOIN organizations o ON o.organization_id = oa.organization_id
    JOIN users u ON u.user_id = NEW.student_user_id
   WHERE oa.organization_id = NEW.organization_id;
  RETURN NEW;
END $$;

CREATE TRIGGER trg_app_notify
  AFTER INSERT ON membership_applications
  FOR EACH ROW EXECUTE FUNCTION notify_new_application();

-- FR-031: tell members about a new post (everyone, if campus-wide).
CREATE FUNCTION notify_new_post() RETURNS trigger
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $$
DECLARE
  v_msg TEXT := CASE WHEN NEW.post_type = 'Event' THEN 'New event' ELSE 'New announcement' END
             || COALESCE(' from ' || (SELECT organization_name FROM organizations
                                       WHERE organization_id = NEW.organization_id), '')
             || ': ' || NEW.title;
BEGIN
  INSERT INTO notifications (user_id, message, link)
  SELECT DISTINCT x.user_id, left(v_msg, 255), 'anns'
    FROM (SELECT user_id FROM members
           WHERE NEW.organization_id IS NOT NULL
             AND organization_id = NEW.organization_id AND status = 'Active'
          UNION
          SELECT user_id FROM users
           WHERE NEW.organization_id IS NULL AND status = 'Active') x
   WHERE x.user_id <> NEW.posted_by;
  RETURN NEW;
END $$;

CREATE TRIGGER trg_post_notify
  AFTER INSERT ON announcements
  FOR EACH ROW EXECUTE FUNCTION notify_new_post();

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

-- USERS: yourself, the OSA, and org admins (for their applicants,
-- members and fellow admins)
CREATE POLICY users_read ON users FOR SELECT TO authenticated USING (
  auth_id = auth.uid()
  OR is_osa_admin()
  OR EXISTS (SELECT 1 FROM membership_applications a
              WHERE a.student_user_id = users.user_id
                AND is_org_admin(a.organization_id))
  OR EXISTS (SELECT 1 FROM members m
              WHERE m.user_id = users.user_id
                AND is_org_admin(m.organization_id))
  OR EXISTS (SELECT 1 FROM org_admins oa
              WHERE oa.user_id = users.user_id
                AND is_org_admin(oa.organization_id))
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
  AND NOT is_osa_admin()
  AND NOT EXISTS (SELECT 1 FROM members m
                   WHERE m.user_id = app_user_id()
                     AND m.organization_id = membership_applications.organization_id
                     AND m.status = 'Active')
  AND EXISTS (SELECT 1 FROM organizations o
               WHERE o.organization_id = membership_applications.organization_id
                 AND o.status = 'Active' AND o.submission_status = 'Open')
);

-- MEMBERS: the member, the org's admins, the OSA.
-- Leaving and removing go through leave_org() / remove_member().
CREATE POLICY members_read ON members FOR SELECT TO authenticated USING (
  user_id = app_user_id() OR is_org_admin(organization_id) OR is_osa_admin()
);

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
GRANT UPDATE (is_read) ON notifications TO authenticated;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO authenticated;

-- Functions: lock everything down, then allow what the browser needs
REVOKE EXECUTE ON ALL FUNCTIONS IN SCHEMA public FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION app_user_id(), is_osa_admin(), is_org_admin(INTEGER),
                          org_member_counts()
  TO anon, authenticated;
GRANT EXECUTE ON FUNCTION approve_application(INTEGER, TEXT),
                          reject_application(INTEGER, TEXT),
                          withdraw_application(INTEGER),
                          set_user_status(INTEGER, TEXT),
                          set_user_role(INTEGER, TEXT),
                          leave_org(INTEGER),
                          remove_member(INTEGER),
                          assign_org_admin(INTEGER, INTEGER, TEXT),
                          remove_org_admin(INTEGER, INTEGER)
  TO authenticated;

-- =====================================================================
-- LOGO STORAGE  (Supabase Storage bucket "org-logos", public to read)
-- Files go in a folder named after the organization id: "<id>/<file>".
-- Only that organization's admins or the OSA can upload or delete.
-- =====================================================================
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('org-logos', 'org-logos', true, 2097152,
        ARRAY['image/png', 'image/jpeg', 'image/webp'])
ON CONFLICT (id) DO NOTHING;

CREATE POLICY logos_read ON storage.objects FOR SELECT TO anon, authenticated
  USING (bucket_id = 'org-logos');
CREATE POLICY logos_insert ON storage.objects FOR INSERT TO authenticated WITH CHECK (
  bucket_id = 'org-logos'
  AND (storage.foldername(name))[1] ~ '^[0-9]+$'
  AND (is_osa_admin() OR is_org_admin(((storage.foldername(name))[1])::INTEGER))
);
CREATE POLICY logos_update ON storage.objects FOR UPDATE TO authenticated USING (
  bucket_id = 'org-logos'
  AND (storage.foldername(name))[1] ~ '^[0-9]+$'
  AND (is_osa_admin() OR is_org_admin(((storage.foldername(name))[1])::INTEGER))
);
CREATE POLICY logos_delete ON storage.objects FOR DELETE TO authenticated USING (
  bucket_id = 'org-logos'
  AND (storage.foldername(name))[1] ~ '^[0-9]+$'
  AND (is_osa_admin() OR is_org_admin(((storage.foldername(name))[1])::INTEGER))
);

-- =====================================================================
-- CAMPUS PHOTOS  (gallery on the Campus page; managed by the OSA)
-- Images live in the public Storage bucket "campus-photos".
-- =====================================================================
CREATE TABLE campus_photos (
  photo_id      INTEGER GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
  title         VARCHAR(150) NOT NULL,
  caption       VARCHAR(300),
  image_url     VARCHAR(500) NOT NULL,
  storage_path  VARCHAR(255),
  uploaded_by   INTEGER      NOT NULL DEFAULT app_user_id() REFERENCES users (user_id),
  date_added    TIMESTAMPTZ  NOT NULL DEFAULT now()
);
ALTER TABLE campus_photos ENABLE ROW LEVEL SECURITY;
CREATE POLICY photos_read ON campus_photos FOR SELECT TO anon, authenticated USING (true);
CREATE POLICY photos_write ON campus_photos FOR ALL TO authenticated
  USING (is_osa_admin()) WITH CHECK (is_osa_admin());
GRANT SELECT ON campus_photos TO anon, authenticated;
GRANT INSERT, UPDATE, DELETE ON campus_photos TO authenticated;
GRANT USAGE ON ALL SEQUENCES IN SCHEMA public TO authenticated;

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES ('campus-photos', 'campus-photos', true, 5242880,
        ARRAY['image/png', 'image/jpeg', 'image/webp'])
ON CONFLICT (id) DO NOTHING;

CREATE POLICY photos_files_read ON storage.objects FOR SELECT TO anon, authenticated
  USING (bucket_id = 'campus-photos');
CREATE POLICY photos_files_insert ON storage.objects FOR INSERT TO authenticated
  WITH CHECK (bucket_id = 'campus-photos' AND is_osa_admin());
CREATE POLICY photos_files_update ON storage.objects FOR UPDATE TO authenticated
  USING (bucket_id = 'campus-photos' AND is_osa_admin());
CREATE POLICY photos_files_delete ON storage.objects FOR DELETE TO authenticated
  USING (bucket_id = 'campus-photos' AND is_osa_admin());

-- =====================================================================
-- SEED DATA
-- =====================================================================
INSERT INTO roles (role_name) VALUES ('Student'), ('OSA Admin');

INSERT INTO categories (category_name)
VALUES ('Academic'), ('Cultural'), ('Religious'), ('Sports'), ('Service');

-- Sample organizations (from the UI prototype), so the directory isn't empty.
INSERT INTO organizations (category_id, organization_name, acronym, college,
                           description, founded_year, meeting_schedule,
                           mission_vision, membership_requirements, submission_status)
SELECT c.category_id, v.name, v.ac, v.col, v.descr, v.founded, v.meets,
       'To help members grow as students and leaders, and to serve the MSU-Main community.',
       E'Currently enrolled MSU-Main student\nCopy of Certificate of Registration (COR)\nAttend the new members orientation',
       v.sub
  FROM (VALUES
    ('Computer Science Society', 'CSS', 'Academic', 'University-wide', 'A community of MSU-Main students passionate about programming, technology and innovation. Runs coding bootcamps, hackathons and peer tutoring.', 2009, 'Fridays, 4:00 PM', 'Open'),
    ('Cultural Arts Guild', 'CAG', 'Cultural', 'University-wide', 'Promotes Maranao and Mindanaoan arts, dance and music through performances, workshops and an annual Cultural Night.', 1998, 'Wednesdays, 5:00 PM', 'Open'),
    ('Varsity Athletes Club', 'VAC', 'Sports', 'University-wide', 'Brings together student athletes for training, intramurals, tournaments and sportsmanship.', 2005, 'Daily training, 6:00 AM', 'Closed'),
    ('Muslim Students Association', 'MSA', 'Religious', 'University-wide', 'Fosters faith, fellowship and community service among Muslim students through weekly halaqah and outreach.', 1985, 'Thursdays, after Asr', 'Open'),
    ('Young Agriculturists Society', 'YAS', 'Academic', 'College of Agriculture', 'Hands-on farming projects, crop and livestock seminars, and outreach with farming communities around Lake Lanao.', 2011, 'Tuesdays, 3:00 PM', 'Open'),
    ('Accountancy and Business Students Association', 'ABSA', 'Academic', 'College of Business Administration and Accountancy', 'Board exam review sessions, business plan competitions and financial literacy drives.', 2003, 'Mondays, 4:30 PM', 'Open'),
    ('Future Educators Guild', 'FEG', 'Academic', 'College of Education', 'Teaching practice workshops, tutorial programs and reading campaigns for nearby schools.', 2007, 'Wednesdays, 3:00 PM', 'Open'),
    ('Engineering Students Council', 'ESC', 'Academic', 'College of Engineering', 'Design challenges, technical seminars and the annual Engineering Week.', 2000, 'Thursdays, 4:00 PM', 'Open'),
    ('Aquatic Sciences Society', 'AQSS', 'Academic', 'College of Fisheries and Aquatic Sciences', 'Lake and shoreline clean-ups, field research trips and aquaculture talks.', 2013, 'Saturdays, 8:00 AM', 'Open'),
    ('Hospitality and Tourism Circle', 'HTC', 'Academic', 'College of Hospitality and Tourism Management', 'Culinary showcases, event management practice and local tourism promotion.', 2015, 'Tuesdays, 4:00 PM', 'Open'),
    ('Law Students Debate Society', 'LSDS', 'Academic', 'College of Law', 'Moot court practice, debate tournaments and free legal awareness forums.', 2010, 'Saturdays, 1:00 PM', 'Open'),
    ('Math and Science Circle', 'MSC', 'Academic', 'College of Natural Sciences and Mathematics', 'Math olympiad training, science fairs and peer tutoring.', 2006, 'Fridays, 2:00 PM', 'Open'),
    ('Social Sciences Forum', 'SSF', 'Service', 'College of Social Sciences and Humanities', 'Discussions on peace, culture and governance, plus community immersion programs.', 2012, 'Mondays, 3:00 PM', 'Open'),
    ('Arabic and Islamic Studies Circle', 'AISC', 'Religious', 'King Faisal Center for Islamic, Arabic and Asian Studies', 'Arabic language study groups, Quran reading sessions and interfaith dialogue.', 2004, 'Sundays, 9:00 AM', 'Open')
  ) AS v(name, ac, cat, col, descr, founded, meets, sub)
  JOIN categories c ON c.category_name = v.cat;

-- =====================================================================
-- FIRST OSA ADMIN  (run separately, AFTER this script)
--   1. Open the app and register an account with the OSA email.
--   2. Promote it in the SQL Editor (change the email):
--
-- UPDATE users
--    SET role_id = (SELECT role_id FROM roles WHERE role_name = 'OSA Admin'),
--        first_name = 'OSA', last_name = 'Administrator'
--  WHERE lower(email) = lower('osa.admin@example.edu.ph');
-- =====================================================================
