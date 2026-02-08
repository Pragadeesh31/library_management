import pandas as pd
from sqlalchemy import create_engine
from sqlalchemy import text
import os
from dotenv import load_dotenv

# Load environment variables from .env file
load_dotenv()

# Database Connection Config

DB_CONN_STR = f"postgresql://{os.getenv('DB_USER')}:{os.getenv('DB_PASSWORD')}@{os.getenv('DB_HOST')}:{os.getenv('DB_PORT')}/{os.getenv('DB_NAME')}"

def load_data():
    try:
        # Create SQL Alchemy Engine
        engine = create_engine(DB_CONN_STR)
        
        # Read CSVs
        print("Reading CSV files...")
        df_students = pd.read_csv('STUD_DATA.csv')
        df_books = pd.read_csv('BooksData1.csv')

        # Connect to DB
        with engine.connect() as connection:
            # Set the schema for this session
            connection.execute(text("SET search_path TO library_schema;"))
            
            # Phase 5: Load Data
            print("Importing Students...")
            df_students.to_sql('students', con=engine, schema='library_schema', 
                               if_exists='append', index=False)
            
            print("Importing Books...")
            df_books.to_sql('books', con=engine, schema='library_schema', 
                            if_exists='append', index=False)
            
            print("Data loaded successfully.")

    except Exception as e:
        print(f"Error loading data: {e}")

if __name__ == "__main__":
    load_data()