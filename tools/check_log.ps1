# Print CenterColumnCSS lines and script errors that point into the mod.
$log = Join-Path $env:APPDATA "YourOnlyMoveIsHUSTLE\logs\godot.log"
$lines = Get-Content $log
"log written: " + (Get-Item $log).LastWriteTime
$hits = 0
for ($i = 0; $i -lt $lines.Count; $i++) {
    $l = $lines[$i]
    $next = if ($i + 1 -lt $lines.Count) { $lines[$i + 1] } else { "" }
    if ($l -match "CenterColumnCSS" -or (($l -match "SCRIPT ERROR|ERROR:") -and ($next -match "res://CenterColumnCSS/"))) {
        $l; if ($next -match "res://CenterColumnCSS/") { $next }
        $hits++
    }
}
"matching lines: $hits"
