INSERT INTO datafiles (
    session_id,
    code_id,
    file_name,
    storage_uri,
    file_format,
    file_size
)
VALUES
    (
        1, 1,
        'session_001.csv',
        'measurement_data/session_001.csv',
        'CSV',
        187
    ),
    (
        2, 1,
        'session_002.csv',
        'measurement_data/session_002.csv',
        'CSV',
        186
    ),
    (
        3, 1,
        'session_003.csv',
        'measurement_data/session_003.csv',
        'CSV',
        186
    ),
    (
        4, 1,
        'session_004.csv',
        'measurement_data/session_004.csv',
        'CSV',
        183
    )
RETURNING
    datafile_id,
    session_id,
    code_id,
    file_name,
    storage_uri,
    file_format,
    file_size,
    uploaded_at;