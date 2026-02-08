-- Phase 2: Database Setup & Schema
CREATE SCHEMA IF NOT EXISTS library_schema;
SET search_path TO library_schema;

-- Phase 3: Table Design
-- Students Table
CREATE TABLE students (
    student_id VARCHAR(20) PRIMARY KEY,
    name VARCHAR(50),
    email VARCHAR(100) UNIQUE,
    gender VARCHAR(10), -- MALE/FEMALE/OTHER
    department VARCHAR(50),
    status VARCHAR(20) DEFAULT 'ACTIVE' -- ACTIVE/INACTIVE
);

-- Books Table
CREATE TABLE books (
    book_id VARCHAR(20) SERIAL PRIMARY KEY,
    title VARCHAR(255),
    author VARCHAR(100),
    category VARCHAR(50),
    price DECIMAL(10, 2),
    publish_year INT,
    total_copies INT DEFAULT 10,
    available_copies INT DEFAULT 10,
);

-- Borrow Transactions Table
CREATE TABLE borrow_transactions (
    transaction_id SERIAL PRIMARY KEY,
    student_id VARCHAR(20),
    book_id VARCHAR(20),
    borrow_date DATE DEFAULT CURRENT_DATE,
    due_date DATE,
    return_date DATE,
    fine_amount DECIMAL(10, 2) DEFAULT 0.00,
    status VARCHAR(20) DEFAULT 'BORROWED' -- BORROWED, RETURNED, OVERDUE
);

-- Audit Log Table (Phase 3 & 9)
CREATE TABLE audit_logs (
    log_id SERIAL PRIMARY KEY,
    table_name VARCHAR(50),
    action_type VARCHAR(10), -- INSERT, UPDATE, DELETE
    user_name VARCHAR(50),
    action_timestamp TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    old_data TEXT,
    new_data TEXT
);

-- Phase 4: Keys & Performance
-- Foreign Keys
ALTER TABLE borrow_transactions 
ADD CONSTRAINT fk_student FOREIGN KEY (student_id) REFERENCES students(student_id);

ALTER TABLE borrow_transactions 
ADD CONSTRAINT fk_book FOREIGN KEY (book_id) REFERENCES books(book_id);

-- Indexes
CREATE INDEX idx_student_email ON students(email);
CREATE INDEX idx_book_title ON books(title);
CREATE INDEX idx_borrow_status ON borrow_transactions(status);

-- Phase 9: Audit Trigger Function
CREATE OR REPLACE FUNCTION log_audit_trigger()
RETURNS TRIGGER AS $$
BEGIN
    IF (TG_OP = 'INSERT') THEN
        INSERT INTO audit_logs (table_name, action_type, user_name, new_data)
        VALUES (TG_TABLE_NAME, 'INSERT', current_user, row_to_json(NEW));
        RETURN NEW;
    ELSIF (TG_OP = 'UPDATE') THEN
        INSERT INTO audit_logs (table_name, action_type, user_name, old_data, new_data)
        VALUES (TG_TABLE_NAME, 'UPDATE', current_user, row_to_json(OLD), row_to_json(NEW));
        RETURN NEW;
    ELSIF (TG_OP = 'DELETE') THEN
        INSERT INTO audit_logs (table_name, action_type, user_name, old_data)
        VALUES (TG_TABLE_NAME, 'DELETE', current_user, row_to_json(OLD));
        RETURN OLD;
    END IF;
    RETURN NULL;
END;
$$ LANGUAGE plpgsql;

-- Attach Triggers to Tables
CREATE TRIGGER audit_books
AFTER INSERT OR UPDATE OR DELETE ON books
FOR EACH ROW EXECUTE FUNCTION log_audit_trigger();

CREATE TRIGGER audit_students
AFTER INSERT OR UPDATE OR DELETE ON students
FOR EACH ROW EXECUTE FUNCTION log_audit_trigger();

CREATE TRIGGER audit_transactions
AFTER INSERT OR UPDATE OR DELETE ON borrow_transactions
FOR EACH ROW EXECUTE FUNCTION log_audit_trigger();