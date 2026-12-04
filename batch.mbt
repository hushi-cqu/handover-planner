// batch.mbt — 从多行文本批量解析文件名列表，并直接生成改名计划。
// 典型输入：用户把 `ls` / `dir` 的输出或手工整理的一份清单粘贴进来，
// 一行一个文件名。解析规则保持宽容：兼容 CRLF、忽略空行、去掉行首尾空白。

///|
/// 判断字符是否属于行首尾应去掉的空白（空格、制表符、回车）。
fn is_blank(ch : Char) -> Bool {
  ch == ' ' || ch == '\t' || ch == '\r'
}

///|
/// 去掉字符串首尾的空白字符（空格、制表符、回车）。
fn trim_line(s : String) -> String {
  let chars = s.to_array()
  let n = chars.length()
  let mut start = 0
  let mut end = n
  while start < end && is_blank(chars[start]) {
    start = start + 1
  }
  while end > start && is_blank(chars[end - 1]) {
    end = end - 1
  }
  String::from_array(sub_chars(chars, start, end))
}

///|
/// 把多行文本解析为文件名列表：一行一个文件名；
/// 忽略空行与纯空白行，去掉每行首尾空白（顺带兼容 Windows 的 CRLF 换行）。
/// 文件名内部的空格会保留（如 "hello world.py"）。
pub fn parse_name_list(text : String) -> Array[String] {
  let out : Array[String] = []
  let lines = text.split("\n")
  for line in lines {
    let name = trim_line(line.to_owned())
    if name != "" {
      out.push(name)
    }
  }
  out
}

///|
/// 便捷入口：多行文本 -> 改名计划（默认配置）。
pub fn plan_from_text(text : String) -> Array[RenameItem] {
  plan_renames_with(parse_name_list(text), default_config())
}

///|
/// 便捷入口：多行文本 -> 改名计划（指定配置）。
pub fn plan_from_text_with(
  text : String,
  cfg : PlanConfig,
) -> Array[RenameItem] {
  plan_renames_with(parse_name_list(text), cfg)
}
