test_that("the model includes every ROS table and only direct code lists", {
  metadata_directory <- withr::local_tempdir()
  metadata <- fixture_ros_metadata()
  db.atlas::write_metadata(metadata, metadata_directory)

  model <- ros_db_metadata_create(input_directory = metadata_directory)
  expect_identical(attr(model, "version"), "4.0.0")
  expected <- c(
    "ros_meta.observer", "ros_common.observation_dataset", "ros_ll.fishing_event",
    "ros_ll.gear_note", "ros_ps.fishing_event", "refs_admin.countries"
  )
  expect_setequal(db.atlas::model_tables(model)$table_id, expected)
  for (rows in list(db.atlas::model_columns(model), model$primary_keys)) {
    expect_setequal(paste(rows$schema, rows$table, sep = "."), expected)
  }

  # Exclude countries -> regions and the reverse link from observer_register.
  edges <- c(
    "ros_meta.observer -> refs_admin.countries",
    "ros_common.observation_dataset -> ros_meta.observer",
    "ros_ll.fishing_event -> ros_common.observation_dataset",
    "ros_ps.fishing_event -> ros_common.observation_dataset"
  )
  dependencies <- db.atlas::model_dependencies(model)
  usages <- db.atlas::model_usages(model)
  expect_setequal(paste(dependencies$table_id, dependencies$target_table_id, sep = " -> "), edges)
  expect_setequal(paste(usages$usage_table_id, usages$table_id, sep = " -> "), edges)
  saved <- db.atlas::read_metadata(metadata_directory)
  expect_equal(as.data.frame(saved$tables_description), metadata$tables_description)
})

test_that("reference schemas disappear when no ROS foreign key targets them", {
  metadata_directory <- withr::local_tempdir()
  metadata <- fixture_ros_metadata()
  keys <- metadata$tables_foreign_keys
  metadata$tables_foreign_keys <- keys[keys$target_table != "countries", ]
  db.atlas::write_metadata(metadata, metadata_directory)

  model <- ros_db_metadata_create(input_directory = metadata_directory)
  expect_setequal(db.atlas::model_schemas(model)$schema,
    c("ros_meta", "ros_common", "ros_ll", "ros_ps"))
  expect_equal(nrow(db.atlas::model_tables(model)), 5L)
})

test_that("unsupported ROS versions are rejected before reading metadata", {
  missing_snapshot <- file.path(withr::local_tempdir(), "missing")
  expect_error(ros_db_metadata_create(version = "4.1.0", input_directory = missing_snapshot),
    "supports only ROS 4[.]0[.]0")
})
