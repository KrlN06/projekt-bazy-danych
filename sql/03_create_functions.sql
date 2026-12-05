-- ==================================================
-- SESSION STATUS
-- ==================================================
CREATE OR REPLACE FUNCTION public.get_session_status(p_session_id INTEGER)
RETURNS VARCHAR
LANGUAGE SQL
STABLE
AS $$
    SELECT se.status
    FROM public.measurement_sessions AS se
    WHERE se.session_id = p_session_id;
$$;

-- ==================================================
-- SESSION DETAILS
-- ==================================================
DO $update_session_details$
BEGIN
    IF EXISTS (
        SELECT 1
        FROM pg_catalog.pg_proc AS p
        WHERE p.oid = to_regprocedure('public.get_session_details(integer)')
          AND NOT ('signals' = ANY (p.proargnames))
    ) THEN
        DROP FUNCTION public.get_session_details(INTEGER) RESTRICT;
    END IF;

    CREATE OR REPLACE FUNCTION public.get_session_details(p_session_id INTEGER)
    RETURNS TABLE (
        session_id INTEGER,
        status VARCHAR,
        object_name VARCHAR,
        stand_name VARCHAR,
        designer VARCHAR,
        creator VARCHAR,
        auditor VARCHAR,
        created_at TIMESTAMP,
        started_at TIMESTAMP,
        finished_at TIMESTAMP,
        description TEXT,
        is_deleted BOOLEAN,
        signals JSONB
    )
    LANGUAGE SQL
    STABLE
    AS $$
        SELECT
            se.session_id,
            se.status,
            o.name,
            st.name,
            designer.username,
            creator.username,
            auditor.username,
            se.created_at,
            se.started_at,
            se.finished_at,
            se.description,
            se.is_deleted,
            COALESCE(
                (
                    SELECT JSONB_AGG(
                        JSONB_BUILD_OBJECT('signal_name', sn.name, 'unit', sn.unit)
                        ORDER BY sn.sig_name_id
                    )
                    FROM public.signals_names AS sn
                    WHERE sn.session_id = se.session_id
                      AND sn.is_deleted = FALSE
                      AND se.is_deleted = FALSE
                ),
                '[]'::JSONB
            )
        FROM public.measurement_sessions AS se
        JOIN public.objects AS o ON se.object_id = o.object_id
        JOIN public.measurement_stands AS st
            ON se.measurement_stand_id = st.measurement_stand_id
        JOIN public.participants AS designer ON se.designed_by = designer.participant_id
        JOIN public.participants AS creator ON se.created_by = creator.participant_id
        LEFT JOIN public.participants AS auditor ON se.audited_by = auditor.participant_id
        WHERE se.session_id = p_session_id;
    $$;

    DROP FUNCTION IF EXISTS public.get_session_stand_name(INTEGER) RESTRICT;
    DROP FUNCTION IF EXISTS public.get_session_signals(INTEGER) RESTRICT;
END;
$update_session_details$;

-- ==================================================
-- SESSION FILES BY SIGNAL
-- ==================================================
CREATE OR REPLACE FUNCTION public.get_session_files(
    p_session_id INTEGER,
    p_signal_name VARCHAR
)
RETURNS TABLE (
    datafile_id INTEGER,
    file_name VARCHAR,
    file_format VARCHAR,
    storage_uri TEXT
)
LANGUAGE SQL
STABLE
AS $$
    SELECT df.datafile_id, df.file_name, df.file_format, df.storage_uri
    FROM public.datafiles AS df
    JOIN public.measurement_sessions AS se ON df.session_id = se.session_id
    WHERE df.session_id = p_session_id
      AND se.is_deleted = FALSE
      AND (
          p_signal_name IS NULL
          OR EXISTS (
              SELECT 1
              FROM public.datasets AS ds
              JOIN public.signals_names AS sn
                  ON ds.sig_name_id = sn.sig_name_id AND ds.session_id = sn.session_id
              WHERE ds.datafile_id = df.datafile_id
                AND ds.session_id = df.session_id
                AND sn.name = p_signal_name
                AND sn.is_deleted = FALSE
          )
      )
    ORDER BY df.datafile_id;
$$;

-- ==================================================
-- SESSION FILES
-- ==================================================
CREATE OR REPLACE FUNCTION public.get_session_files(p_session_id INTEGER)
RETURNS TABLE (
    datafile_id INTEGER,
    file_name VARCHAR,
    file_format VARCHAR,
    storage_uri TEXT
)
LANGUAGE SQL
STABLE
AS $$
    SELECT files.datafile_id, files.file_name, files.file_format, files.storage_uri
    FROM public.get_session_files(p_session_id, NULL::VARCHAR) AS files
    ORDER BY files.datafile_id;
$$;

-- ==================================================
-- SESSION TIMES
-- ==================================================
CREATE OR REPLACE FUNCTION public.get_session_times(p_session_id INTEGER)
RETURNS TABLE (
    start_time TEXT,
    finish_time TEXT,
    duration INTERVAL
)
LANGUAGE SQL
STABLE
AS $$
    SELECT
        TO_CHAR(se.started_at, 'HH24:MI:SS'),
        TO_CHAR(se.finished_at, 'HH24:MI:SS'),
        se.finished_at - se.started_at
    FROM public.measurement_sessions AS se
    WHERE se.session_id = p_session_id;
$$;

-- ==================================================
-- STAND SESSIONS
-- ==================================================
CREATE OR REPLACE FUNCTION public.get_stand_sessions(p_stand_id INTEGER)
RETURNS TABLE (
    session_id INTEGER,
    status VARCHAR,
    designer VARCHAR,
    creator VARCHAR,
    auditor VARCHAR
)
LANGUAGE SQL
STABLE
AS $$
    SELECT se.session_id, se.status, designer.username, creator.username, auditor.username
    FROM public.measurement_sessions AS se
    JOIN public.participants AS designer ON se.designed_by = designer.participant_id
    JOIN public.participants AS creator ON se.created_by = creator.participant_id
    LEFT JOIN public.participants AS auditor ON se.audited_by = auditor.participant_id
    WHERE se.measurement_stand_id = p_stand_id
      AND se.is_deleted = FALSE
    ORDER BY se.session_id;
$$;

-- ==================================================
-- ACTIVE SESSION COUNT
-- ==================================================
CREATE OR REPLACE FUNCTION public.count_active_sessions(p_stand_id INTEGER)
RETURNS BIGINT
LANGUAGE SQL
STABLE
AS $$
    SELECT COUNT(*)
    FROM public.measurement_sessions AS se
    WHERE se.measurement_stand_id = p_stand_id
      AND se.status = 'active'
      AND se.is_deleted = FALSE;
$$;

-- ==================================================
-- PARTICIPANT ASSIGNMENTS
-- ==================================================
CREATE OR REPLACE FUNCTION public.get_participant_assignments(p_participant_id INTEGER)
RETURNS TABLE (
    participant_id INTEGER,
    username VARCHAR,
    roles TEXT[],
    assigned_objects JSONB
)
LANGUAGE SQL
STABLE
AS $$
    SELECT
        p.participant_id,
        p.username,
        COALESCE(
            (
                SELECT ARRAY_AGG(r.name::TEXT ORDER BY r.name)
                FROM public.participant_roles AS pr
                JOIN public.roles AS r ON pr.role_id = r.role_id
                WHERE pr.participant_id = p.participant_id
                  AND r.is_deleted = FALSE
            ),
            ARRAY[]::TEXT[]
        ),
        COALESCE(
            (
                SELECT JSONB_AGG(
                    JSONB_BUILD_OBJECT(
                        'object_id', o.object_id,
                        'object_name', o.name,
                        'joined_at', op.joined_at
                    )
                    ORDER BY o.object_id
                )
                FROM public.object_participants AS op
                JOIN public.objects AS o ON op.object_id = o.object_id
                WHERE op.participant_id = p.participant_id
                  AND op.is_deleted = FALSE
                  AND o.is_deleted = FALSE
            ),
            '[]'::JSONB
        )
    FROM public.participants AS p
    WHERE p.participant_id = p_participant_id
      AND p.is_deleted = FALSE;
$$;

-- ==================================================
-- PARTICIPANT SESSIONS
-- ==================================================
CREATE OR REPLACE FUNCTION public.get_participant_sessions(
    p_participant_id INTEGER,
    p_status VARCHAR DEFAULT NULL
)
RETURNS TABLE (
    session_id INTEGER,
    object_id INTEGER,
    object_name VARCHAR,
    stand_name VARCHAR,
    status VARCHAR,
    started_at TIMESTAMP,
    finished_at TIMESTAMP,
    files_count BIGINT,
    designed_by_participant BOOLEAN,
    created_by_participant BOOLEAN,
    audited_by_participant BOOLEAN
)
LANGUAGE SQL
STABLE
AS $$
    SELECT
        se.session_id,
        o.object_id,
        o.name,
        st.name,
        se.status,
        se.started_at,
        se.finished_at,
        (SELECT COUNT(*) FROM public.datafiles AS df WHERE df.session_id = se.session_id),
        se.designed_by = p.participant_id,
        se.created_by = p.participant_id,
        COALESCE(se.audited_by = p.participant_id, FALSE)
    FROM public.object_participants AS op
    JOIN public.participants AS p ON op.participant_id = p.participant_id
    JOIN public.objects AS o ON op.object_id = o.object_id
    JOIN public.measurement_sessions AS se ON o.object_id = se.object_id
    JOIN public.measurement_stands AS st
        ON se.measurement_stand_id = st.measurement_stand_id
    WHERE p.participant_id = p_participant_id
      AND p.is_deleted = FALSE
      AND op.is_deleted = FALSE
      AND o.is_deleted = FALSE
      AND se.is_deleted = FALSE
      AND (p_status IS NULL OR se.status = p_status)
    ORDER BY COALESCE(se.finished_at, se.started_at, se.created_at) DESC, se.session_id DESC;
$$;

-- ==================================================
-- MEASUREMENT DATA ISSUES
-- ==================================================
CREATE OR REPLACE FUNCTION public.get_measurement_data_issues(p_object_id INTEGER DEFAULT NULL)
RETURNS TABLE (
    object_id INTEGER,
    session_id INTEGER,
    status VARCHAR,
    issue_code TEXT,
    item_id INTEGER,
    item_name TEXT
)
LANGUAGE SQL
STABLE
AS $$
    WITH visible_sessions AS (
        SELECT se.object_id, se.session_id, se.status
        FROM public.measurement_sessions AS se
        JOIN public.objects AS o ON se.object_id = o.object_id
        WHERE se.is_deleted = FALSE
          AND o.is_deleted = FALSE
          AND (p_object_id IS NULL OR se.object_id = p_object_id)
    ),
    issues AS (
        SELECT
            se.object_id, se.session_id, se.status,
            'finished_without_files'::TEXT AS issue_code,
            NULL::INTEGER AS item_id, NULL::TEXT AS item_name
        FROM visible_sessions AS se
        WHERE se.status = 'finished'
          AND NOT EXISTS (
              SELECT 1 FROM public.datafiles AS df WHERE df.session_id = se.session_id
          )

        UNION ALL

        SELECT
            se.object_id, se.session_id, se.status,
            'finished_signal_without_file', sn.sig_name_id, sn.name::TEXT
        FROM visible_sessions AS se
        JOIN public.signals_names AS sn ON se.session_id = sn.session_id
        WHERE se.status = 'finished'
          AND sn.is_deleted = FALSE
          AND NOT EXISTS (
              SELECT 1
              FROM public.datasets AS ds
              WHERE ds.sig_name_id = sn.sig_name_id AND ds.session_id = sn.session_id
          )

        UNION ALL

        SELECT
            se.object_id, se.session_id, se.status,
            'finished_file_without_signal', df.datafile_id, df.file_name::TEXT
        FROM visible_sessions AS se
        JOIN public.datafiles AS df ON se.session_id = df.session_id
        WHERE se.status = 'finished'
          AND NOT EXISTS (
              SELECT 1
              FROM public.datasets AS ds
              JOIN public.signals_names AS sn
                  ON ds.sig_name_id = sn.sig_name_id AND ds.session_id = sn.session_id
              WHERE ds.datafile_id = df.datafile_id
                AND ds.session_id = df.session_id
                AND sn.is_deleted = FALSE
          )

        UNION ALL

        SELECT
            se.object_id, se.session_id, se.status,
            'scheduled_with_files', NULL::INTEGER, NULL::TEXT
        FROM visible_sessions AS se
        WHERE se.status = 'scheduled'
          AND EXISTS (
              SELECT 1 FROM public.datafiles AS df WHERE df.session_id = se.session_id
          )
    )
    SELECT i.object_id, i.session_id, i.status, i.issue_code, i.item_id, i.item_name
    FROM issues AS i
    ORDER BY i.object_id, i.session_id, i.issue_code, i.item_id;
$$;
