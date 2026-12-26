-- LR9, query 1: новые заявки, сначала самые недавно созданные.
SELECT number, title, status, created_at
FROM repair_requests
WHERE status = 'New'
ORDER BY created_at DESC;
