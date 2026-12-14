-- =====================================================================
-- MSU iOrg - UPDATE 001: campus photo gallery managed by the OSA.
-- Run ONCE on a database that already has msu_iorg_supabase.sql.
-- (A fresh install doesn't need this: the main script includes it.)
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
