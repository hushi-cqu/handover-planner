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
/// 按指定配置为单个文件名计算目标名（不处理冲突）：
///   规则 1：扩展名统一小写，并按扩展名分类；
///   规则 2：主名中的日期被提取出来、规范化为 YYYY-MM-DD，
///          按配置放到最前/最后（或不放进文件名），原日期片段会被移除，避免重复；
///   规则 3：主名中的空格和乱字符折叠为单个下划线，清理后为空则用 "file"，
///          再按配置的分隔符统一风格；
///   规则 4：若配置了最大长度且目标名超长，优先截断主名部分，
///          仍放不下时整体截断到最大长度。
///   默认配置下的组合格式：[日期_]分类_清理后主名[.扩展名]
pub fn plan_one_with(raw : String, cfg : PlanConfig) -> RenameItem {
  let parts = parse_name(raw)
  let cat = categorize(parts.ext)
  let (date, start, end) = find_date(parts.base)
  let base_no_date = if start >= 0 {
    remove_range(parts.base, start, end)
  } else {
    parts.base
  }
  let mut clean0 = sanitize_base(base_no_date)
  if clean0 == "" {
    clean0 = "file"
  }
  let clean = swap_separator(clean0, cfg.sep)
  let ext_part = if parts.ext == "" { "" } else { "." + parts.ext }
  let mut target = build_stem(date, cat.label(), clean, cfg) + ext_part
  if cfg.max_len > 0 && char_len(target) > cfg.max_len {
    let overhead = char_len(target) - char_len(clean)
    let allowed = cfg.max_len - overhead
    target = if allowed >= 1 {
      build_stem(date, cat.label(), truncate_chars(clean, allowed), cfg) +
      ext_part
    } else {
      truncate_chars(target, cfg.max_len)
    }
  }
  RenameItem::{
    original: raw,
    target,
    category: cat,
    date,
    changed: target != raw,
  }
}

///|
/// 为单个文件名计算目标名（使用默认配置，结果与 v1 一致）。
pub fn plan_one(raw : String) -> RenameItem {
  plan_one_with(raw, default_config())
}

///|
/// 按指定配置为一批文件名生成改名计划，并做冲突检测：
/// 若多个文件算出的目标名相同，按输入顺序为后面的追加分隔符+序号
/// （默认配置下即 _2、_3……）直到不重名。
/// 注意：冲突序号追加在截断之后，极端情况下目标名可能略超 max_len，
/// 以「目标名互不冲突」为更高优先级。
pub fn plan_renames_with(
  names : Array[String],
  cfg : PlanConfig,
) -> Array[RenameItem] {
  let used : Array[String] = []
  let items : Array[RenameItem] = []
  for raw in names {
    let item = plan_one_with(raw, cfg)
    let mut target = item.target
    let mut k = 2
    while used.contains(target) {
      let parts = parse_name(item.target)
      target = if parts.ext == "" {
        parts.base + cfg.sep + k.to_string()
      } else {
        parts.base + cfg.sep + k.to_string() + "." + parts.ext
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
/// 为一批文件名生成改名计划（使用默认配置，结果与 v1 一致）。
pub fn plan_renames(names : Array[String]) -> Array[RenameItem] {
  plan_renames_with(names, default_config())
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
