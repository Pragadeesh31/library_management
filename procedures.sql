SET search_path TO library_schema;

-- Phase 7: Function to Calculate Fines
CREATE OR REPLACE FUNCTION calculate_fine(p_due_date DATE, p_return_date DATE)
RETURNS DECIMAL AS $$
DECLARE
    days_late INT;
    fine_per_day DECIMAL := 2.00; -- $2.00 per day late
BEGIN
    IF p_return_date > p_due_date THEN
        days_late := p_return_date - p_due_date;
        RETURN days_late * fine_per_day;
    ELSE
        RETURN 0.00;
    END IF;
END;
$$ LANGUAGE plpgsql;

-- Phase 6: Borrow Book Procedure
CREATE OR REPLACE PROCEDURE borrow_book(p_student_id VARCHAR, p_book_id VARCHAR)
LANGUAGE plpgsql AS $$
DECLARE
    v_available INT;
BEGIN
    -- Check availability
    SELECT available_copies INTO v_available FROM books WHERE book_id = p_book_id;
    
    IF v_available > 0 THEN
        -- Insert Transaction (Due date is 14 days from now)
        INSERT INTO borrow_transactions (student_id, book_id, borrow_date, due_date, status)
        VALUES (p_student_id, p_book_id, CURRENT_DATE, CURRENT_DATE + 14, 'BORROWED');
        
        -- Decrease Inventory
        UPDATE books SET available_copies = available_copies - 1 WHERE book_id = p_book_id;
    ELSE
        RAISE EXCEPTION 'Book not available';
    END IF;
END;
$$;

-- Phase 6 & 7: Return Book Procedure (Auto-calculates fine)
CREATE OR REPLACE PROCEDURE return_book(p_transaction_id INT)
LANGUAGE plpgsql AS $$
DECLARE
    v_due_date DATE;
    v_book_id VARCHAR;
    v_fine DECIMAL;
BEGIN
    -- Get transaction details
    SELECT due_date, book_id INTO v_due_date, v_book_id 
    FROM borrow_transactions WHERE transaction_id = p_transaction_id;

    -- Calculate Fine
    v_fine := calculate_fine(v_due_date, CURRENT_DATE);

    -- Update Transaction
    UPDATE borrow_transactions 
    SET return_date = CURRENT_DATE, 
        status = 'RETURNED', 
        fine_amount = v_fine
    WHERE transaction_id = p_transaction_id;

    -- Increase Inventory
    UPDATE books SET available_copies = available_copies + 1 WHERE book_id = v_book_id;
END;
$$;