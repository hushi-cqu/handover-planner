///|
/// 批量文件改名规划器 —— 演示入口。
/// 五段演示：默认模板改名预览、从多行文本批量解析、可配置模板变体、
/// 多机位素材交接清单、交接清单加目标预检。
/// 全部只打印预览、不修改任何文件。
/// Run with `moon run cmd/main` from the project root.
fn main {
  let samples : Array[String] = [
    "IMG 20240315 (1).JPG", "2024-03-15 会议纪要.docx", "report final v2.PDF",
    "song##live@concert.mp3", "backup 20240101.zip", "backup_2024_01_01.zip", "hello world.py",
    "notes.txt", ".gitignore", "data.tar.gz",
  ]
  println(@lib.render_plan(@lib.plan_renames(samples)))
  let listing = "IMG 20240315 (1).JPG\nnotes.txt\nbackup 20240101.zip\nbackup_2024_01_01.zip"
  println("== 从多行文本批量解析（粘贴清单，一行一个） ==")
  println(@lib.render_plan(@lib.plan_from_text(listing)))
  println("== 模板变体：短横线分隔 + 日期在最后 ==")
  let cfg = @lib.default_config()
    .with_separator("-")
    .with_date_position(@lib.DatePosition::DateLast)
  let few : Array[String] = [
    "IMG 20240315 (1).JPG", "report final v2.PDF", "backup 20240101.zip",
  ]
  println(@lib.render_plan(@lib.plan_renames_with(few, cfg)))
  println(
    "== 多机位素材交接清单（模拟晚会数据，未提供目标清单） ==",
  )
  let handover_samples : Array[@lib.HandoverEntry] = [
    @lib.handover_entry("A机/卡01", "C001.mp4"),
    @lib.handover_entry("B机/卡01", "C001.mp4"),
    @lib.handover_entry("A机/卡01", "C002.mp4"),
  ]
  println(@lib.render_handover(@lib.plan_handover(handover_samples)))
  println(
    "== 交接清单 + 目标预检（目标位置已有 B 机的建议名） ==",
  )
  println(
    @lib.render_handover(
      @lib.plan_handover(
        handover_samples,
        target_names=Some(["B机_卡01_C001.mp4"]),
      ),
    ),
  )
}
