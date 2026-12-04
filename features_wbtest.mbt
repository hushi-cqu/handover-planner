// Whitebox tests for v2 features: strict date validation, wider extension
// coverage, hidden-file handling, configurable templates, batch text parsing.
// Run with `moon test`.

///|
test "find_date validates days per month and leap years" {
  let (d1, _, _) = find_date("party 20240230") // Feb 30 never exists
  assert_eq(d1, "")
  let (d2, _, _) = find_date("leap 20240229") // 2024 is a leap year
  assert_eq(d2, "2024-02-29")
  let (d3, _, _) = find_date("noleap 20230229") // 2023 is not a leap year
  assert_eq(d3, "")
  let (d4, _, _) = find_date("apr 20240431") // April has 30 days
  assert_eq(d4, "")
  let (d5, _, _) = find_date("ok 20241231")
  assert_eq(d5, "2024-12-31")
}

///|
test "categorize covers extended extension set" {
  assert_true(categorize("heic") is Image)
  assert_true(categorize("tiff") is Image)
  assert_true(categorize("epub") is Document)
  assert_true(categorize("aac") is Audio)
  assert_true(categorize("opus") is Audio)
  assert_true(categorize("m4v") is Video)
  assert_true(categorize("xz") is Archive)
  assert_true(categorize("tgz") is Archive)
  assert_true(categorize("cpp") is Code)
  assert_true(categorize("yaml") is Code)
  assert_true(categorize("swift") is Code)
}

///|
test "parse_name handles dot-only prefixes and trailing dots" {
  let p1 = parse_name("..config")
  assert_eq(p1.base, "..config")
  assert_eq(p1.ext, "")
  let p2 = parse_name(".tar.gz")
  assert_eq(p2.base, ".tar")
  assert_eq(p2.ext, "gz")
  let p3 = parse_name("file.")
  assert_eq(p3.base, "file")
  assert_eq(p3.ext, "")
  let p4 = parse_name("")
  assert_eq(p4.base, "")
  assert_eq(p4.ext, "")
}

///|
test "is_hidden_name detects dotfiles" {
  assert_true(is_hidden_name(".gitignore"))
  assert_true(is_hidden_name("..config"))
  assert_true(is_hidden_name(".env"))
  assert_true(!is_hidden_name("notes.txt"))
  assert_true(!is_hidden_name(""))
}

///|
test "plan_one handles hidden, multi-dot and empty names" {
  assert_eq(plan_one("..config").target, "other_config")
  assert_eq(plan_one(".env").target, "other_env")
  assert_eq(plan_one("").target, "other_file")
  assert_eq(
    plan_one("my.report.final.v2.docx").target,
    "document_my_report_final_v2.docx",
  )
  assert_eq(plan_one("photo.HEIC").target, "image_photo.heic")
}

///|
test "default config reproduces v1 output exactly" {
  let a = plan_one_with("IMG 20240315 (1).JPG", default_config())
  let b = plan_one("IMG 20240315 (1).JPG")
  assert_eq(a.target, b.target)
  assert_eq(a.target, "2024-03-15_image_IMG_1.jpg")
  let items = plan_renames_with(
    ["backup 20240101.zip", "backup_2024_01_01.zip"],
    default_config(),
  )
  assert_eq(items[1].target, "2024-01-01_archive_backup_2.zip")
}

///|
test "template separator variant uses dashes everywhere" {
  let item = plan_one_with(
    "IMG 20240315 (1).JPG",
    config_with_separator("-"),
  )
  assert_eq(item.target, "2024-03-15-image-IMG-1.jpg")
  let items = plan_renames_with(
    ["backup 20240101.zip", "backup_2024_01_01.zip"],
    config_with_separator("-"),
  )
  assert_eq(items[0].target, "2024-01-01-archive-backup.zip")
  assert_eq(items[1].target, "2024-01-01-archive-backup-2.zip")
}

///|
test "template date position variants" {
  let last = plan_one_with(
    "IMG 20240315 (1).JPG",
    config_with_date_position(DateLast),
  )
  assert_eq(last.target, "image_IMG_1_2024-03-15.jpg")
  assert_eq(last.date, "2024-03-15") // date is still recorded in the item
  let none = plan_one_with(
    "IMG 20240315 (1).JPG",
    config_with_date_position(NoDate),
  )
  assert_eq(none.target, "image_IMG_1.jpg")
  let chained = plan_one_with(
    "IMG 20240315 (1).JPG",
    default_config().with_separator("-").with_date_position(DateLast),
  )
  assert_eq(chained.target, "image-IMG-1-2024-03-15.jpg")
}

///|
test "template max_len truncates base first, then whole name" {
  let cfg = default_config().with_max_length(20)
  let item = plan_one_with("a very long file name for testing.txt", cfg)
  assert_eq(item.target, "document_a_very_.txt")
  assert_eq(item.target.to_array().length(), 20)
  let tiny = plan_one_with(
    "a very long file name for testing.txt",
    default_config().with_max_length(5),
  )
  assert_eq(tiny.target, "docum")
  let unlimited = plan_one_with(
    "a very long file name for testing.txt",
    default_config(),
  )
  assert_eq(unlimited.target, "document_a_very_long_file_name_for_testing.txt")
}

///|
test "parse_name_list reads one name per line" {
  let names = parse_name_list("a.txt\nb c.mp3\n\n  d.zip  \n")
  assert_eq(names.length(), 3)
  assert_eq(names[0], "a.txt")
  assert_eq(names[1], "b c.mp3") // inner spaces are kept
  assert_eq(names[2], "d.zip") // surrounding blanks are trimmed
}

///|
test "parse_name_list tolerates CRLF and empty input" {
  let names = parse_name_list("x.txt\r\ny.txt\r\n")
  assert_eq(names.length(), 2)
  assert_eq(names[0], "x.txt")
  assert_eq(names[1], "y.txt")
  assert_eq(parse_name_list("").length(), 0)
  assert_eq(parse_name_list("\n  \n\t\n").length(), 0)
}

///|
test "plan_from_text plans a pasted listing end to end" {
  let items = plan_from_text("IMG 20240315 (1).JPG\nnotes.txt\nbackup 20240101.zip\nbackup_2024_01_01.zip")
  assert_eq(items.length(), 4)
  assert_eq(items[0].target, "2024-03-15_image_IMG_1.jpg")
  assert_eq(items[1].target, "document_notes.txt")
  assert_eq(items[2].target, "2024-01-01_archive_backup.zip")
  assert_eq(items[3].target, "2024-01-01_archive_backup_2.zip")
  let dashed = plan_from_text_with("notes.txt", config_with_separator("-"))
  assert_eq(dashed[0].target, "document-notes.txt")
}
