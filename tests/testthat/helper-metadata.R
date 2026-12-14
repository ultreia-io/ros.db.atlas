fixture_ros_metadata <- function() {
  schemas <- c("ros_meta", "ros_common", "ros_ll", "ros_ps", "refs_admin")
  tables <- data.frame(
    schema = c(schemas[c(1, 2, 3, 3, 4)], rep("refs_admin", 5L)),
    table = c("observer", "observation_dataset", "fishing_event", "gear_note", "fishing_event",
      "countries", "regions", "observer_register", "register_notes", "unused_codes"),
    description = c("Registered observers", rep(NA_character_, 9L))
  )
  links <- data.frame(
    source = c(1, 2, 3, 5, 6, 8, 9),
    target = c(6, 1, 2, 2, 7, 1, 8),
    column = c("country_id", "observer_id", "dataset_id", "dataset_id",
      "region_id", "observer_id", "register_id")
  )
  foreign_keys <- data.frame(
    schema = tables$schema[links$source],
    table = tables$table[links$source],
    foreign_key = paste0(links$column, "_fk"),
    target_schema = tables$schema[links$target],
    target_table = tables$table[links$target]
  )
  foreign_keys$columns <- as.list(links$column)
  foreign_keys$target_columns <- rep(list("id"), nrow(links))

  list(
    schemas_description = data.frame(schema = schemas, description = NA_character_),
    tables_description = tables,
    tables_columns = data.frame(
      schema = c(tables$schema, foreign_keys$schema),
      table = c(tables$table, foreign_keys$table),
      column = c(rep("id", nrow(tables)), links$column),
      type = "integer", mandatory = "YES", description = NA_character_
    ),
    tables_foreign_keys = foreign_keys,
    tables_primary_keys = data.frame(schema = tables$schema, table = tables$table,
      primary_key_columns = I(rep(list("id"), nrow(tables))))
  )
}
