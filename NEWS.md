# ros.db.atlas 0.2.0

* [dependencies] Require `db.tools` 0.2.0.
* [dependencies] Require `db.atlas` 0.4.0.
* [feature] Generate one HTML report for all ROS tables and their directly referenced code lists, with optional graphs by gear.
* [feature] Choose where to store metadata and reports with `input_directory` and `output_directory`.
* [feature] Enter the PostgreSQL password once per R session.
* [fix] Update links to the official IOTC code lists.
* [docs] Add guides for documenting the ROS database and generating HTML reports.

# ros.db.atlas 0.1.0

- Extract schema metadata and descriptions from the IOTC ROS 4.0.0 database into editable CSVs.
- Preview and apply edited descriptions in PostgreSQL, and save the SQL for reuse.
- Generate offline HTML reports and dependency graphs for ALL, LL, PS, PL, and GN.
- Link reference tables to the official IOTC code lists.
