# Terminology

## Database metadata

| Term                  | Meaning                                                                         |
|-----------------------|---------------------------------------------------------------------------------|
| Schema                | A named namespace for database tables and other objects.                        |
| Metadata              | Descriptions of schemas, tables, columns and constraints.                       |
| ROS model version | The database structure supported by the package, currently 4.0.0. |
| Database comment | A description stored in PostgreSQL for a schema, table or column. |
| Metadata snapshot | The five CSV files used to generate documentation offline, stored in `models/4.0.0/` by default. |
| Gear schema | Tables for one fishing gear, such as longline (`ros_ll`) or purse seine (`ros_ps`). |
| Shared schemas | `ros_meta` and `ros_common` hold information used across fishing gears. |
| Reference schema | A schema containing shared reference data such as species or ports. |

## Keys and relationships

| Term          | Meaning                                                                      |
|---------------|------------------------------------------------------------------------------|
| Primary key   | One or more columns that uniquely identify a row.                            |
| Foreign key   | One or more columns that reference a key in a target table.                  |
| Dependency    | A foreign key relationship from its source table to the target table.        |
| Usage         | The same relationship viewed from the target table.                          |

## Documentation

| Term | Meaning |
| --- | --- |
| Atlas report | The HTML page describing all ROS tables and the code lists they reference directly. |
| Dependency graph | An interactive view of tables and their foreign keys. Each gear graph includes related tables in the shared schemas. |
| Code list | A set of reference codes and their meanings, published by the IOTC. |
