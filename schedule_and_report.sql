SET search_path TO library_schema;

-- Phase 8: Daily Update Job (Run manually or schedule)
-- Updates status to OVERDUE if due date has passed
UPDATE borrow_transactions
SET status = 'OVERDUE'
WHERE due_date < CURRENT_DATE 
AND status = 'BORROWED';

-- Phase 10: Student Activity Check (Monthly Job)
-- Mark students INACTIVE if no borrowing in last 6 months
UPDATE students
SET status = 'INACTIVE'
WHERE student_id NOT IN (
    SELECT DISTINCT student_id 
    FROM borrow_transactions 
    WHERE borrow_date >= CURRENT_DATE - INTERVAL '6 months'
);

-- Phase 11: Reports
-- 1. List Overdue Books
SELECT b.title, s.first_name, t.due_date 
FROM borrow_transactions t
JOIN books b ON t.book_id = b.book_id
JOIN students s ON t.student_id = s.student_id
WHERE t.status = 'OVERDUE';

-- 2. Students with Highest Fines
SELECT s.first_name, s.last_name, SUM(t.fine_amount) as total_fine
FROM borrow_transactions t
JOIN students s ON t.student_id = s.student_id
GROUP BY s.student_id
ORDER BY total_fine DESC
LIMIT 10;

-- 3. Most Borrowed Books
SELECT b.title, COUNT(t.transaction_id) as borrow_count
FROM borrow_transactions t
JOIN books b ON t.book_id = b.book_id
GROUP BY b.title
ORDER BY borrow_count DESC
LIMIT 5;

-- 4. Active vs Inactive Students
SELECT status, COUNT(*) FROM students GROUP BY status;