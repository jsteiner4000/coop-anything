# Symbol: zwei Figuren auf grünem Grund, selbst gezeichnet
param([string]$Out)
Add-Type -AssemblyName System.Drawing
$pngs = foreach ($n in 16, 32, 48, 256) {
  $b = New-Object Drawing.Bitmap $n, $n; $g = [Drawing.Graphics]::FromImage($b); $g.SmoothingMode = 'AntiAlias'; $g.ScaleTransform($n / 256, $n / 256)
  $r = New-Object Drawing.Drawing2D.GraphicsPath; foreach ($c in @(0, 0, 180), @(156, 0, 270), @(156, 156, 0), @(0, 156, 90)) { $r.AddArc($c[0], $c[1], 99, 99, $c[2], 90) }; $r.CloseFigure()
  $g.FillPath((New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(94, 128, 52))), $r)
  foreach ($f in @(148, 34, 175), @(66, 0, 255)) {
    $w = New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb($f[2], 255, 255, 255)); $x = $f[0] - 26; $y = 64 + $f[1] * 0.0
    $g.FillEllipse($w, $x + 14, $y, 60, 60); $g.FillPie($w, $x - 8, $y + 70, 104, 130, 180, 180)
  }
  $m = New-Object IO.MemoryStream; $b.Save($m, 'Png'); , @($n, $m.ToArray())
}
$o = New-Object IO.MemoryStream; $w = New-Object IO.BinaryWriter $o
$w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]4); $at = 6 + 16 * 4
foreach ($p in $pngs) { $w.Write([byte]($p[0] % 256)); $w.Write([byte]($p[0] % 256)); $w.Write([uint16]0); $w.Write([uint16]1); $w.Write([uint16]32); $w.Write([uint32]$p[1].Length); $w.Write([uint32]$at); $at += $p[1].Length }
foreach ($p in $pngs) { $w.Write([byte[]]$p[1]) }
[IO.File]::WriteAllBytes($Out, $o.ToArray())
