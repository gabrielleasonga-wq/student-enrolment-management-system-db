# Packaging and consistency review

**Project authors:** Gabriel Asonga (202453083002) and Derrick Kwakye (202453083003).

## Static checks performed
- Main SQL text contains 40 CREATE TABLE statements.
- Main SQL text contains 17 CREATE VIEW statements.
- Main SQL text contains 40 CREATE PROCEDURE statements.
- Main SQL text contains 10 CREATE FUNCTION statements.
- Main SQL text contains 34 CREATE TRIGGER statements.
- Main SQL text contains 5 CREATE EVENT statements.
- Main SQL text contains 55 FOREIGN KEY clauses.
- One canonical ER diagram is retained in docs/ER_Diagram.png, derived from the team's uploaded MySQL Workbench export.
- The report's embedded diagram media was replaced with the same PNG file.
- Both project authors and student IDs are included in the report and README.

## Important limitations
- This was a static file/package review; the SQL was not executed against a live MySQL server.
- Supplied test logs were not independently rerun during this review. The team should rerun tests and save fresh evidence.
- Review the report visually in Word/LibreOffice after opening it, especially page breaks and the diagram scale.
- The main SQL script may drop and recreate the target database; back up existing data before running it.
