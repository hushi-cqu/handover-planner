// planner.mbt — 改名计划生成、冲突检测与预览渲染（均为纯函数）。

///|
/// 一条改名计划：原名、目标名、分类、提取到的日期（无则为 ""）、是否会变化。
#derive(Eq, Debug)
pub struct RenameItem {
  original : String
  target : String
  category : Category
  date : String
  changed : Bool
}

///|
/// 为单个文件名计算目标名（不处理冲突）：
///   规则 1：扩展名统一小写，并按扩展名分类；
///   规则 2：主名中的日期被提取出来、规范化为 YYYY-MM-DD 并移到最前面，
///          主名里原日期片段会被移除，避免重复；
///   规则 3：主名中的空格和乱字符折叠为单个下划线，清理后为空则用 "file"；
///   组合格式：[日期_]分类_清理后主名[.扩展名]
pub fn plan_one(raw : String) -> RenameItem {
  let parts = parse_name(raw)
  let cat = categorize(parts.ext)
  let (date, start, end) = find_date(parts.base)
  let base_no_date = if start >= 0 {
    remove_range(parts.base, start, end)
  } else {
    parts.base
  }
  let mut clean = sanitize_base(base_no_date)
  if clean == "" {
    clean = "file"
  }
  let mut stem = ""
  if date != "" {
    stem = stem + date + "_"
  }
  stem = stem + cat.label() + "_" + clean
  let target = if parts.ext == "" { stem } else { stem + "." + parts.ext }
  RenameItem::{
    original: raw,
    target,
    category: cat,
    date,
    changed: target != raw,
  }
}

///|
/// 为一批文件名生成改名计划，并做冲突检测：
/// 若多个文件算出的目标名相同，按输入顺序为后面的追加 _2、_3…… 直到不重名。
pub fn plan_renames(names : Array[String]) -> Array[RenameItem] {
  let used : Array[String] = []
  let items : Array[RenameItem] = []
  for raw in names {
    let item = plan_one(raw)
    let mut target = item.target
    let mut k = 2
    while used.contains(target) {
      let parts = parse_name(item.target)
      target = if parts.ext == "" {
        parts.base + "_" + k.to_string()
      } else {
        parts.base + "_" + k.to_string() + "." + parts.ext
      }
      k = k + 1
    }
    used.push(target)
    items.push(RenameItem::{
      original: item.original,
      target,
      category: item.category,
      date: item.date,
      changed: target != item.original,
    })
  }
  items
}

///|
/// 把改名计划渲染成文本对照表（原名 -> 新名），末尾带统计行。
/// 渲染结果明确标注「仅预览」，因为本工具从不直接修改文件。
pub fn render_plan(items : Array[RenameItem]) -> String {
  let mut out = "改名预览（仅预览，不会修改任何文件）\n"
  let mut changed_count = 0
  for item in items {
    if item.changed {
      changed_count = changed_count + 1
    }
    out = out + item.original + "  ->  " + item.target + "\n"
  }
  out = out +
    "共 " +
    items.length().to_string() +
    " 个文件，其中 " +
    changed_count.to_string() +
    " 个将被改名。\n"
  out
}
