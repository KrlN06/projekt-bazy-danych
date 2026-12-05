-- ==================================================
-- SESSION LIST
-- ==================================================

CREATE OR REPLACE VIEW public.session_list AS
SELECT
    se.session_id,
    se.status,
    o.name AS object_name,
    st.name AS stand_name,
    TO_CHAR(se.started_at, 'YYYY-MM-DD HH24:MI:SS') AS started_at,
    TO_CHAR(se.finished_at, 'YYYY-MM-DD HH24:MI:SS') AS finished_at
FROM public.measurement_sessions AS se
JOIN public.objects AS o
    ON se.object_id = o.object_id
JOIN public.measurement_stands AS st
    ON se.measurement_stand_id = st.measurement_stand_id
WHERE se.is_deleted = FALSE
  AND st.is_deleted = FALSE
  AND o.is_deleted = FALSE;


-- ==================================================
-- V01 - OBJECTS SUMMARY
-- ==================================================

CREATE OR REPLACE VIEW public.v_objects_summary AS
SELECT
    o.object_id,
    o.name AS object_name,
    o.description,
    COUNT(*) FILTER (WHERE se.status = 'active') AS active_sessions,
    COUNT(*) FILTER (WHERE se.status = 'scheduled') AS scheduled_sessions,
    COUNT(*) FILTER (WHERE se.status = 'suspended') AS suspended_sessions,
    COUNT(*) FILTER (WHERE se.status = 'finished') AS finished_sessions,
    COUNT(*) FILTER (WHERE se.status = 'aborted') AS aborted_sessions,
    COUNT(DISTINCT st.measurement_stand_id) AS measurement_stands_count
FROM public.objects AS o
LEFT JOIN public.measurement_sessions AS se
    ON o.object_id = se.object_id
   AND se.is_deleted = FALSE
LEFT JOIN public.measurement_stands AS st
    ON se.measurement_stand_id = st.measurement_stand_id
WHERE o.is_deleted = FALSE
GROUP BY o.object_id, o.name, o.description;


-- ==================================================
-- V02 - OBJECT MEASUREMENT SESSIONS
-- ==================================================

CREATE OR REPLACE VIEW public.v_object_measurement_sessions AS
SELECT
    se.object_id,
    se.session_id,
    st.name AS measurement_stand,
    se.status,
    se.created_at,
    se.started_at,
    se.finished_at,
    se.description,
    designer.username AS designed_by,
    creator.username AS created_by,
    auditor.username AS audited_by
FROM public.measurement_sessions AS se
JOIN public.measurement_stands AS st
    ON se.measurement_stand_id = st.measurement_stand_id
JOIN public.participants AS designer
    ON se.designed_by = designer.participant_id
JOIN public.participants AS creator
    ON se.created_by = creator.participant_id
LEFT JOIN public.participants AS auditor
    ON se.audited_by = auditor.participant_id
WHERE se.is_deleted = FALSE;


-- ==================================================
-- V03 - SESSION MEASUREMENT STAND
-- ==================================================

CREATE OR REPLACE VIEW public.v_session_measurement_stand AS
SELECT
    se.session_id,
    st.measurement_stand_id,
    st.name AS measurement_stand_name,
    st.description
FROM public.measurement_sessions AS se
JOIN public.measurement_stands AS st
    ON se.measurement_stand_id = st.measurement_stand_id
WHERE se.is_deleted = FALSE
  AND st.is_deleted = FALSE;


-- ==================================================
-- V04 - SESSION SIGNALS AND DATAFILES
-- ==================================================

CREATE OR REPLACE VIEW public.v_session_signals_datafiles AS
SELECT
    se.session_id,
    sn.sig_name_id,
    sn.name AS signal_name,
    sn.unit,
    sn.description AS signal_description,
    df.datafile_id,
    df.file_name,
    df.file_format,
    df.storage_uri,
    df.file_size,
    df.uploaded_at,
    dc.code AS datafile_code
FROM public.measurement_sessions AS se
JOIN public.signals_names AS sn
    ON se.session_id = sn.session_id
LEFT JOIN public.datasets AS ds
    ON sn.sig_name_id = ds.sig_name_id
   AND sn.session_id = ds.session_id
LEFT JOIN public.datafiles AS df
    ON ds.datafile_id = df.datafile_id
   AND ds.session_id = df.session_id
LEFT JOIN public.datafile_codes AS dc
    ON df.code_id = dc.code_id
WHERE se.is_deleted = FALSE
  AND sn.is_deleted = FALSE;


-- ==================================================
-- V05 - PARTICIPANTS SUMMARY
-- ==================================================

CREATE OR REPLACE VIEW public.v_participants_summary AS
SELECT
    p.participant_id,
    p.username,
    p.email,
    COALESCE(
        ARRAY_AGG(r.name::TEXT ORDER BY r.name) FILTER (WHERE r.role_id IS NOT NULL),
        ARRAY[]::TEXT[]
    ) AS roles
FROM public.participants AS p
LEFT JOIN public.participant_roles AS pr
    ON p.participant_id = pr.participant_id
LEFT JOIN public.roles AS r
    ON pr.role_id = r.role_id
   AND r.is_deleted = FALSE
WHERE p.is_deleted = FALSE
GROUP BY p.participant_id, p.username, p.email;


-- ==================================================
-- V06 - OBJECT PARTICIPANTS
-- ==================================================

CREATE OR REPLACE VIEW public.v_object_participants AS
SELECT
    o.object_id,
    o.name AS object_name,
    p.participant_id,
    p.username,
    p.email,
    op.joined_at,
    p.roles
FROM public.object_participants AS op
JOIN public.objects AS o
    ON op.object_id = o.object_id
JOIN public.v_participants_summary AS p
    ON op.participant_id = p.participant_id
WHERE op.is_deleted = FALSE
  AND o.is_deleted = FALSE;
