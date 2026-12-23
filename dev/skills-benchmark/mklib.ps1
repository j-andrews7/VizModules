param($Dst)
$src = "$env:LOCALAPPDATA\R\win-library\4.6"
Get-ChildItem $src -Directory | Where-Object { $_.Name -notin 'VizModules','sciVizModules' -and $_.Name -notlike '00LOCK*' } | ForEach-Object {
  $p = Join-Path $Dst $_.Name; if (-not (Test-Path $p)) { cmd /c mklink /J "$p" "$($_.FullName)" | Out-Null } }
(Get-ChildItem $Dst).Count
