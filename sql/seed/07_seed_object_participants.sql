INSERT INTO object_participants (object_id, participant_id)
VALUES
    (1, 1),
    (2, 1),
    (1, 2),
    (2, 2),
    (1, 3)
RETURNING
    object_participant_id,
    object_id,
    participant_id,
    joined_at,
    is_deleted;