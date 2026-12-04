// Whitebox tests for the rename planner core logic.
// Run with `moon test`.

///|
test "parse_name splits base and lowercases ext" {
  let p = parse_name("photo.JPG")
  assert_eq(p.base, "photo")
  assert_eq(p.ext, "jpg")
}

///|
test "parse_name uses the last dot" {
  let p = parse_name("archive.tar.gz")
  assert_eq(p.base, "archive.tar")
  assert_eq(p.ext, "gz")
}

///|
test "parse_name handles names without extension" {
  let p = parse_name("README")
  assert_eq(p.base, "README")
  assert_eq(p.ext, "")
}

///|
test "parse_name treats dotfiles as base-only" {
  let p = parse_name(".gitignore")
  assert_eq(p.base, ".gitignore")
  assert_eq(p.ext, "")
}

///|
test "categorize covers each category" {
  assert_true(categorize("jpg") is Image)
  assert_true(categorize("pdf") is Document)
  assert_true(categorize("mp3") is Audio)
  assert_true(categorize("mp4") is Video)
  assert_true(categorize("zip") is Archive)
  assert_true(categorize("mbt") is Code)
  assert_true(categorize("xyz") is Other)
  assert_true(categorize("") is Other)
}

///|
test "find_date parses compact YYYYMMDD" {
  let (d, start, end) = find_date("20240315 trip")
  assert_eq(d, "2024-03-15")
  assert_eq(start, 0)
  assert_eq(end, 8)
}

///|
test "find_date parses separated dates" {
  let (d, start, end) = find_date("report 2024-03-15 final")
  assert_eq(d, "2024-03-15")
  assert_eq(start, 7)
  assert_eq(end, 17)
  let (d2, _, _) = find_date("backup_2024_01_01")
  assert_eq(d2, "2024-01-01")
}

///|
test "find_date rejects invalid or missing dates" {
  let (d, start, _) = find_date("party 20241340") // month 13 is invalid
  assert_eq(d, "")
  assert_eq(start, -1)
  let (d2, _, _) = find_date("no date here")
  assert_eq(d2, "")
}

///|
test "sanitize_base folds spaces and messy chars" {
  assert_eq(sanitize_base("hello world (final)"), "hello_world_final")
  assert_eq(sanitize_base("a##b@@c"), "a_b_c")
  assert_eq(sanitize_base("  spaced  out  "), "spaced_out")
  assert_eq(sanitize_base("!!!"), "")
  assert_eq(sanitize_base("旅行 照片"), "旅行_照片")
}

///|
test "plan_one applies date prefix, category and cleanup" {
  let item = plan_one("IMG 20240315 (1).JPG")
  assert_eq(item.target, "2024-03-15_image_IMG_1.jpg")
  assert_eq(item.date, "2024-03-15")
  assert_true(item.category is Image)
  assert_true(item.changed)
}

///|
test "plan_one without date or extension" {
  let item = plan_one("hello world.py")
  assert_eq(item.target, "code_hello_world.py")
  let item2 = plan_one(".gitignore")
  assert_eq(item2.target, "other_gitignore")
}

///|
test "plan_renames resolves conflicts with sequence numbers" {
  let items = plan_renames(["backup 20240101.zip", "backup_2024_01_01.zip"])
  assert_eq(items.length(), 2)
  assert_eq(items[0].target, "2024-01-01_archive_backup.zip")
  assert_eq(items[1].target, "2024-01-01_archive_backup_2.zip")
}

///|
test "plan_renames keeps every target unique" {
  let items = plan_renames(["a b.txt", "a  b.txt", "a_b.txt"])
  assert_eq(items[0].target, "document_a_b.txt")
  assert_eq(items[1].target, "document_a_b_2.txt")
  assert_eq(items[2].target, "document_a_b_3.txt")
}

///|
test "render_plan shows mapping and summary" {
  let items = plan_renames(["notes.txt"])
  let text = render_plan(items)
  assert_true(text.contains("notes.txt  ->  document_notes.txt"))
  assert_true(text.contains("共 1 个文件，其中 1 个将被改名。"))
}
