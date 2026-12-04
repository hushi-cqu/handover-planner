// template.mbt — 可配置的命名模板：组件分隔符、日期位置、目标名最大长度。
// 配置是不可变值：所有 with_* 方法都返回新配置，不修改原配置。

///|
/// 日期在新文件名中的位置：最前、最后、或不放入文件名（日期仍会记录在计划条目里）。
#derive(Eq, Debug)
pub(all) enum DatePosition {
  DateFirst
  DateLast
  NoDate
}

///|
/// 全部日期位置选项（供界面展示或文档枚举）。
pub fn all_date_positions() -> Array[DatePosition] {
  [DateFirst, DateLast, NoDate]
}

///|
/// 改名计划配置：
///   sep      —— 各组件（日期/分类/主名/冲突序号）之间的分隔符；
///   date_pos —— 日期位置；
///   max_len  —— 目标名最大长度（按字符计），0 表示不限制；
///               超长时优先截断主名，仍放不下则整体截断。
#derive(Eq, Debug)
pub struct PlanConfig {
  sep : String
  date_pos : DatePosition
  max_len : Int32
}

///|
/// 默认配置：下划线分隔、日期在最前、不限制长度。与 v1 的输出格式完全一致。
pub fn default_config() -> PlanConfig {
  PlanConfig::{ sep: "_", date_pos: DateFirst, max_len: 0, }
}

///|
/// 在默认配置基础上换一个分隔符（如 "-" 或 "."）。
pub fn config_with_separator(sep : String) -> PlanConfig {
  PlanConfig::{ sep, date_pos: DateFirst, max_len: 0, }
}

///|
/// 在默认配置基础上换日期位置。
pub fn config_with_date_position(date_pos : DatePosition) -> PlanConfig {
  PlanConfig::{ sep: "_", date_pos, max_len: 0, }
}

///|
/// 基于已有配置改分隔符，返回新配置。
pub fn PlanConfig::with_separator(
  self : PlanConfig,
  sep : String,
) -> PlanConfig {
  PlanConfig::{ sep, date_pos: self.date_pos, max_len: self.max_len, }
}

///|
/// 基于已有配置改日期位置，返回新配置。
pub fn PlanConfig::with_date_position(
  self : PlanConfig,
  date_pos : DatePosition,
) -> PlanConfig {
  PlanConfig::{ sep: self.sep, date_pos, max_len: self.max_len, }
}

///|
/// 基于已有配置改最大长度，返回新配置。
pub fn PlanConfig::with_max_length(
  self : PlanConfig,
  max_len : Int32,
) -> PlanConfig {
  PlanConfig::{ sep: self.sep, date_pos: self.date_pos, max_len, }
}

///|
/// 把清理后主名中的 '_' 换成模板分隔符，使主名内部与组件之间风格一致。
fn swap_separator(s : String, sep : String) -> String {
  if sep == "_" {
    s
  } else {
    let mut out = ""
    for ch in s {
      if ch == '_' {
        out = out + sep
      } else {
        out = out + String::from_array([ch])
      }
    }
    out
  }
}

///|
/// 字符串的字符数（区别于字节数，中文按 1 个字符计）。
fn char_len(s : String) -> Int32 {
  s.to_array().length()
}

///|
/// 按字符数把字符串截断到至多 n 个字符；n <= 0 或本身不超长时原样返回。
fn truncate_chars(s : String, n : Int32) -> String {
  if n <= 0 {
    return s
  }
  let chars = s.to_array()
  if chars.length() <= n {
    s
  } else {
    String::from_array(sub_chars(chars, 0, n))
  }
}

///|
/// 按配置拼装目标名的主干部分：[日期] 分隔 分类 分隔 主名（顺序由 date_pos 决定）。
fn build_stem(
  date : String,
  label : String,
  clean : String,
  cfg : PlanConfig,
) -> String {
  match cfg.date_pos {
    DateFirst =>
      if date != "" {
        date + cfg.sep + label + cfg.sep + clean
      } else {
        label + cfg.sep + clean
      }
    DateLast =>
      if date != "" {
        label + cfg.sep + clean + cfg.sep + date
      } else {
        label + cfg.sep + clean
      }
    NoDate => label + cfg.sep + clean
  }
}
