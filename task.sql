
-- Question 1
SELECT e1.id, e1.first_name, e1.last_name, e1.email
FROM employee e1
JOIN employee e2
    ON e1.fk_manager_id = e2.id
WHERE LEFT(TRIM(e2.first_name), 1) ~* '^[aeiou]'
  AND RIGHT(TRIM(e2.last_name), 1) ~* '[b-df-hj-np-tv-z]$';



--   Question 2
UPDATE employee 
SET email = CONCAT(SPLIT_PART(email, '@', 1), '@toddleapp.com')
WHERE SPLIT_PART(email, '@', 2) LIKE '%.com';


-- Question 3
SELECT p.id, p.name, COUNT(e.id) AS count 
FROM project p 
LEFT JOIN map_project_employee m
ON p.id = m.fk_project_id
LEFT JOIN employee e
ON m.fk_employee_id = e.id
AND e.id NOT IN (
    SELECT DISTINCT fk_manager_id
    FROM employee
    WHERE fk_manager_id IS NOT NULL
)
GROUP BY p.id, p.name;


-- Question 4
SELECT e.id, 
CONCAT(e.first_name, ' ', e.last_name) AS name,
JSON_AGG(
    JSON_BUILD_OBJECT(
        'id', p.id,
        'taks_name', pt.task_name,
        'duration', pt.end_date-pt.start_date
    )
) AS tasks
FROM employee e
INNER JOIN project_task pt
ON e.id = pt.fk_employee_id
INNER JOIN (
    SELECT fk_employee_id, MAX(end_date-start_date) AS max_duration
    FROM project_task
    GROUP BY fk_employee_id
) AS max_tasks
ON pt.fk_employee_id = max_tasks.fk_employee_id
AND (pt.end_date-pt.start_date) = max_tasks.max_duration
GROUP BY e.id, e.first_name, e.last_name;


-- Question 5
SELECT p.id, p.name, 
JSON_AGG(
    JSON_BUILD_OBJECT(
        'id', pt.id,
        'name', pt.task_name,
        'status', pt.status
    )
) FILTER (WHERE pt.id IS NOT NULL) -- to avoid null tasks
AS pending_task
FROM project p
LEFT JOIN project_task pt
ON p.id = pt.fk_project_id
AND pt.end_date < DATE '2022-07-23'
GROUP BY p.id, p.name;


-- Question 6
SELECT p.id, p.name as project_name, 
COUNT(pt.id) AS total_tasks,
COUNT(pt.id) FILTER (
        WHERE pt.status = 'COMPLETED'
    ) AS completed_count,
COUNT(pt.id) FILTER (
        WHERE pt.status = 'IN_PROGRESS'
    ) AS in_progress_count,
COUNT(pt.id) FILTER(
    WHERE pt.status = 'UNDER_REVIEW'
) AS under_review_count,
COUNT(pt.id) FILTER (
        WHERE pt.status = 'TODO'
    ) AS todo_count -- not in the distinct values tho
FROM project p
LEFT JOIN project_task pt ON p.id = pt.fk_project_id
WHERE pt.id IS NOT NULL
GROUP BY p.id, p.name


-- Question 7
SELECT e.id, e.first_name,
JSON_AGG(
    JSON_BUILD_OBJECT(
        'id', pt.id,
        'name', pt.task_name,
        'status', pt.status
    )
) AS tasks
FROM employee e
LEFT JOIN project_task pt
ON e.id = pt.fk_employee_id
WHERE NOT EXISTS (
    SELECT 1
    from map_project_employee m
    where m.fk_project_id = pt.fk_project_id
    AND m.fk_employee_id = pt.fk_employee_id
) and pt.id is not NULL
GROUP BY e.id, e.first_name;



-- Question 8
WITH project_counts AS (
    SELECT p.status AS status,
COUNT(p.id) AS project_count
FROM project p
GROUP BY p.status;
),
task_counts AS (
    SELECT pt.status AS status,
COUNT(pt.id) AS task_count
FROM project_task pt
GROUP BY pt.status
)
SELECT
COALESCE(pc.status, tc.status) AS status,
COALESCE(pc.project_count, 0) AS project_count,
COALESCE(tc.task_count, 0) AS task_count
FROM project_counts pc
FULL OUTER JOIN task_counts tc 
ON pc.status = tc.status



-- Question 9
SELECT p.id, p.name, p.status, p.deadline,
p.fk_manager_id, p.created_at
FROM project p
INNER JOIN project_task pt ON p.id = pt.fk_project_id
WHERE pt.end_date > p.deadline;


-- Question 10
SELECT e.id, e.email, e.fk_manager_id, e.created_at, e.created_by
FROM employee e
WHERE EXISTS(
    SELECT 1
    FROM map_project_employee m
    WHERE m.fk_employee_id = e.id --atleast one project assigned
)
AND NOT EXISTS (
    SELECT 1
    FROM map_project_employee m
    JOIN project p ON m.fk_project_id = p.id
    WHERE m.fk_employee_id = e.id
    AND (
        p.status <> 'COMPLETED'
        OR p.deadline >= CURRENT_DATE
    )
) 



-- Question 11
SELECT JSON_AGG(
    JSON_BUILD_OBJECT(
        'project_name', p.name,
        'tasks', (
            SELECT JSON_AGG(pt.task_name)
            FROM project_task pt
            WHERE pt.fk_project_id = p.id
        ),
        'employees', (
            SELECT JSON_AGG(DISTINCT(e.email)) 
            FROM project_task pt
            JOIN employee e ON pt.fk_employee_id = e.id
            WHERE pt.fk_project_id = p.id
        )
    )
) AS project_details
FROM project p;



-- Question 12
SELECT p.id, e.id, 
COUNT(pt.id) AS total_tasks,
COUNT(pt.id) FILTER(
    WHERE pt.status = 'COMPLETED'
)
AS completed_count,
COUNT(pt.id) FILTER(
    WHERE pt.status = 'IN_PROGRESS'
)
AS in_progress_count,
COUNT(pt.id) FILTER(
    WHERE pt.status = 'UNDER_REVIEW'
)
AS under_review_count
FROM project p
LEFT JOIN map_project_employee m ON p.id = m.fk_project_id
LEFT JOIN employee e ON m.fk_employee_id = e.id
LEFT JOIN project_task pt ON p.id = pt.fk_project_id
AND e.id = pt.fk_employee_id
WHERE e.id IS NOT NULL
GROUP BY p.id, e.id
ORDER BY p.id, e.id;


-- Question 13 a
SELECT p.id,
ARRAY_AGG(pt.id) FILTER(
    WHERE pt.end_date - pt.start_date <= 7
) AS week_long_tasks,
ARRAY_AGG(pt.id) FILTER(
    WHERE pt.end_date - pt.start_date >= 7
    AND pt.end_date - pt.start_date <= 30
) AS month_long_tasks
FROM project p
JOIN project_task pt 
ON p.id = pt.fk_project_id
GROUP By p.id;


-- Question 13 b
SELECT p.id,
COALESCE(SUM(pt.story_points) FILTER(
    WHERE pt.end_date - pt.start_date <= 7
), 0) AS week_long_story_points,
COALESCE(SUM(pt.story_points) FILTER(
    WHERE pt.end_date - pt.start_date >= 7
    AND pt.end_date - pt.start_date <= 30
), 0) AS month_long_story_points
FROM project p
JOIN project_task pt 
ON p.id = pt.fk_project_id
GROUP By p.id;



-- Question 14
WITH RECURSIVE subordinates AS (
    SELECT id, fk_manager_id
    FROM employee
    WHERE fk_manager_id = 1
    UNION ALL
    SELECT e.id, e.fk_manager_id
    FROM employee e
    JOIN subordinates s ON e.fk_manager_id = s.id
)
SELECT * from subordinates;


-- Question 15
WITH input_data AS (
    SELECT *
    FROM jsonb_array_elements(
        '[
            {"id":"50","managerId":"6","firstName":"Danny","lastName":"Boyle"},
            {"id":"49","email":"yourmail12@europa.eu"}
        ]'::jsonb
    ) AS x(data). -- x table name, data column name for the row separated
)
UPDATE employee
SET first_name = CASE
    WHEN data ? 'firstName'
    THEN data->>'firstName'
    ELSE first_name
    END,

    last_name = CASE
    WHEN data ? 'lastName'
    THEN data->>'lastName'
    ELSE last_name
    END,

    email = CASE
    WHEN data ? 'email'
    THEN data->>'email'
    ELSE email
    END,

    fk_manager_id = CASE
    WHEN data ? 'managerId'
    THEN (data->>'managerId')::int
    ELSE fk_manager_id
    END
FROM input_data
WHERE employee.id = (input_data.data->>'id')::int;


