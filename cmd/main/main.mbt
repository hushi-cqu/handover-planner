///|
/// 批量文件改名规划器 —— 演示入口。
/// 使用内置示例文件名生成改名预览对照表，只打印、不修改任何文件。
/// Run with `moon run cmd/main` from the project root.
fn main {
  let samples : Array[String] = [
    "IMG 20240315 (1).JPG", "2024-03-15 会议纪要.docx", "report final v2.PDF",
    "song##live@concert.mp3", "backup 20240101.zip", "backup_2024_01_01.zip", "hello world.py",
    "notes.txt", ".gitignore", "data.tar.gz",
  ]
  let plan = @lib.plan_renames(samples)
  println(@lib.render_plan(plan))
}
