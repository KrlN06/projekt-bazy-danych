INSERT INTO datasets (
    datafile_id,
    sig_name_id,
    session_id
)
VALUES
    -- Session 1
    (1, 1, 1),
    (1, 2, 1),

    -- Session 2
    (2, 3, 2),
    (2, 4, 2),

    -- Session 3
    (3, 5, 3),
    (3, 6, 3),

    -- Session 4
    (4, 7, 4),
    (4, 8, 4)
RETURNING
    dataset_id,
    datafile_id,
    sig_name_id,
    session_id;