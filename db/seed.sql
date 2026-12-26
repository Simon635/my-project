INSERT INTO roles (code, name) VALUES
('Teacher', 'Преподаватель'),
('Dispatcher', 'Диспетчер'),
('Technician', 'Техник');

INSERT INTO statuses (code, name) VALUES
('New', 'Новая'),
('InProgress', 'В работе'),
('Closed', 'Закрыта'),
('Cancelled', 'Отменена');

INSERT INTO classrooms (id, name) VALUES
(205, 'Аудитория 205'),
(210, 'Аудитория 210'),
(215, 'Аудитория 215');

INSERT INTO users (id, login, name, role, password_hash) VALUES
(5, 'teacher', 'Преподаватель', 'Teacher', ''),
(6, 'dispatcher', 'Диспетчер', 'Dispatcher', ''),
(7, 'technician', 'Техник', 'Technician', '');

INSERT INTO repair_requests
    (id, number, title, description, status, classroom_id, created_by_user_id, assignee_user_id)
VALUES
(1, 'REQ-2026-001', 'Не работает проектор',
 'Проектор включается, но не выводит изображение.', 'New', 205, 5, NULL),
(2, 'REQ-2026-002', 'Проблема со звуком',
 'Во время занятия отсутствует звук в колонках.', 'InProgress', 210, 6, 7),
(3, 'REQ-2026-003', 'Неисправен экран',
 'Экран не реагирует на прикосновения.', 'Closed', 215, 5, 7);

SELECT setval(pg_get_serial_sequence('classrooms', 'id'),
              GREATEST((SELECT MAX(id) FROM classrooms), 1));
SELECT setval(pg_get_serial_sequence('users', 'id'),
              GREATEST((SELECT MAX(id) FROM users), 1));
SELECT setval(pg_get_serial_sequence('repair_requests', 'id'),
              GREATEST((SELECT MAX(id) FROM repair_requests), 1));
