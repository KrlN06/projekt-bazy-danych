INSERT INTO signals_names (
    session_id,
    name,
    unit,
    description
)
VALUES
    (1, 'temperature', '°C', 'Measured temperature.'),
    (1, 'pressure', 'bar', 'Measured pressure.'),

    (2, 'temperature', '°C', 'Measured temperature.'),
    (2, 'voltage', 'V', 'Measured voltage.'),

    (3, 'temperature', '°C', 'Measured temperature.'),
    (3, 'current', 'A', 'Measured electric current.'),

    (4, 'pressure', 'bar', 'Measured pressure.'),
    (4, 'voltage', 'V', 'Measured voltage.')
RETURNING
    sig_name_id,
    session_id,
    name,
    unit,
    description,
    is_deleted;