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
