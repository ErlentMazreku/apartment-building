# Apartment Building Management System

Apartment Building Management System is a database-driven management solution designed for building administrators to track apartments, residents, monthly fees, payments, and maintenance repair requests. It centralizes occupancy records, monthly billing balances, and repair tickets in one structured SQL Server database so administrators can monitor overdue fees and open maintenance requests reliably instead of relying on spreadsheets or scattered notes.

## How to Run the SQL Scripts

1. Open **SQL Server Management Studio (SSMS)** and connect to your SQL Server instance.
2. Open and execute `db/01_schema.sql` to create `ApartmentBuildingDB`, all tables, and constraints.
3. Open and execute `db/02_seed.sql` to populate realistic sample data and edge cases.
4. Open and execute `db/03_logic.sql` to create views, stored procedures, run the report queries, and test the `EXEC` statements.