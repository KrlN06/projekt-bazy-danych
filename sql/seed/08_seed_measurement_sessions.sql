INSERT INTO measurement_sessions (
    object_id,
    measurement_stand_id,
    designed_by,
    created_by,
    audited_by,
    started_at,
    finished_at,
    status,
    description
)

VALUES
    (
        1, 1, 2, 1, 1,
        '2026-11-20 09:00:00',
        '2026-11-20 11:00:00',
        'finished',
        'Completed measurement session for test object 01.'
    ),
    (
        1, 2, 2, 1, NULL,
        '2026-11-28 09:00:00',
        NULL,
        'active',
        'Active measurement session for test object 01.'
    ),
    (
        2, 1, 2, 1, NULL,
        NULL,
        NULL,
        'scheduled',
        'Scheduled measurement session for test object 02.'
    ),
    (
        2, 2, 1, 1, 2,
        '2026-11-27 10:00:00',
        '2026-11-27 10:15:00',
        'aborted',
        'Aborted measurement session for test object 02.'
    )
RETURNING
    session_id,
    object_id,
    measurement_stand_id,
    designed_by,
    created_by,
    audited_by,
    started_at,
    finished_at,
    status,
    description;