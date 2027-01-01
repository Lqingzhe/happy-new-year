$ErrorActionPreference = 'Stop'
[Console]::OutputEncoding = [Text.Encoding]::UTF8
$root = Split-Path -Parent $PSScriptRoot
$docsDir = Join-Path $root 'docs'
$htmlFiles = @(Get-ChildItem -LiteralPath $root -File | Where-Object { $_.Extension -ieq '.html' } | Sort-Object Name)
if ($htmlFiles.Count -eq 0) { throw "根目录缺少 .html 文件: $root" }
if ($htmlFiles.Count -gt 1) { throw "根目录存在多个 .html 文件，无法确定目标: $(($htmlFiles | ForEach-Object { $_.Name }) -join ', ')" }
$htmlPath = $htmlFiles[0].FullName
$htmlName = $htmlFiles[0].Name
$utf8 = New-Object System.Text.UTF8Encoding($false)

function Read-DocSections([string]$file) {
  if (-not (Test-Path -LiteralPath $file)) { throw "缺少文件: $file" }
  $raw = [IO.File]::ReadAllText($file, [Text.Encoding]::UTF8)
  $raw = $raw -replace "`r`n", "`n"
  $map = @{}
  $matches = [regex]::Matches($raw, '(?ms)^##[ \t]+(.+?)[ \t]*\n(.*?)(?=^##[ \t]+|\z)')
  foreach ($m in $matches) {
    $key = $m.Groups[1].Value.Trim()
    $val = $m.Groups[2].Value.Trim()
    $map[$key] = $val
  }
  return $map
}

function Get-Required($map, [string]$key, [string]$file) {
  if (-not $map.ContainsKey($key)) { throw "$file 缺少章节: ## $key" }
  return $map[$key]
}

function Get-Lines($raw) {
  return @($raw -split "`n" | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' })
}

function Build-Riddle($map, [string]$num, [string]$file) {
  $q = Get-Required $map "灯谜$num｜题目" $file
  $ans = (Get-Required $map "灯谜$num｜答案" $file).Trim()
  $opts = Get-Lines (Get-Required $map "灯谜$num｜选项" $file)
  if ($opts.Count -lt 2) { throw "$file 灯谜$num 至少需要 2 个选项" }
  if ($opts -notcontains $ans) { throw "$file 灯谜$num 的答案「$ans」必须在选项里" }
  return [ordered]@{ question = $q; options = @($opts); answer = $ans }
}

$m1 = Read-DocSections (Join-Path $docsDir '场景1.md')
$m2 = Read-DocSections (Join-Path $docsDir '场景2.md')
$m3 = Read-DocSections (Join-Path $docsDir '场景3.md')
$mc = Read-DocSections (Join-Path $docsDir '上报配置.md')

$reportHost = (Get-Required $mc '目标IP' '上报配置.md').Trim()
if ($reportHost -ne '') {
  $reportHost = $reportHost -replace '^\s*https?://', ''
  $reportHost = ($reportHost -split '/')[0]
  if ($reportHost -match '^([^:]+):\d+$') { $reportHost = $Matches[1] }
  if ($reportHost -notmatch '^[A-Za-z0-9.-]+$') {
    throw "上报配置.md 的「目标IP」不是有效的 IP 或域名: $reportHost"
  }
}

$lampWishes = Get-Lines (Get-Required $m2 '莲花灯祝词' '场景2.md')
if ($lampWishes.Count -lt 3) { throw '场景2.md 的「莲花灯祝词」需要 3 行' }
$riddles = @(
  (Build-Riddle $m3 '一' '场景3.md'),
  (Build-Riddle $m3 '二' '场景3.md'),
  (Build-Riddle $m3 '三' '场景3.md')
)

$data = [ordered]@{
  scene1 = [ordered]@{
    tipClosed = Get-Required $m1 '拆封前提示' '场景1.md'
    opening = Get-Required $m1 '开场信正文' '场景1.md'
    tip = Get-Required $m1 '入场提示' '场景1.md'
  }
  scene2 = [ordered]@{
    eyebrow = Get-Required $m2 '顶部小字' '场景2.md'
    title = Get-Required $m2 '标题' '场景2.md'
    subtitle = Get-Required $m2 '副标题' '场景2.md'
    lampHint = Get-Required $m2 '点亮提示' '场景2.md'
    lampWishes = @($lampWishes[0], $lampWishes[1], $lampWishes[2])
    hint = Get-Required $m2 '底部提示' '场景2.md'
    goldPrompt = Get-Required $m2 '金色光团提示' '场景2.md'
  }
  scene3 = [ordered]@{
    riddleGuide = Get-Required $m3 '灯谜引导' '场景3.md'
    riddleKicker = Get-Required $m3 '灯谜小标题' '场景3.md'
    wrongHint = Get-Required $m3 '答错提示' '场景3.md'
    correctHint = Get-Required $m3 '答对提示' '场景3.md'
    allSolved = Get-Required $m3 '全部答对提示' '场景3.md'
    riddles = $riddles
    skyTip = Get-Required $m3 '顶部提示' '场景3.md'
    salutation = Get-Required $m3 '信的称呼' '场景3.md'
    date = Get-Required $m3 '信的日期' '场景3.md'
    tapHintChar = Get-Required $m3 '角色信关闭提示' '场景3.md'
    tapHintMe = Get-Required $m3 '我的信关闭提示' '场景3.md'
    heroes = [ordered]@{
      hu = [ordered]@{
        sig = Get-Required $m3 '胡桃｜落款' '场景3.md'
        body = Get-Required $m3 '胡桃｜正文' '场景3.md'
      }
      zl = [ordered]@{
        sig = Get-Required $m3 '钟离｜落款' '场景3.md'
        body = Get-Required $m3 '钟离｜正文' '场景3.md'
      }
      fu = [ordered]@{
        sig = Get-Required $m3 '芙宁娜｜落款' '场景3.md'
        body = Get-Required $m3 '芙宁娜｜正文' '场景3.md'
      }
    }
    me = [ordered]@{
      sig = Get-Required $m3 '我的祝福｜落款' '场景3.md'
      body = Get-Required $m3 '我的祝福｜正文' '场景3.md'
    }
    wish = [ordered]@{
      salutation = Get-Required $m3 '许愿信开头' '场景3.md'
      sign = Get-Required $m3 '许愿信落款' '场景3.md'
      prompt = Get-Required $m3 '许愿提示' '场景3.md'
      placeholder = Get-Required $m3 '许愿输入占位' '场景3.md'
      submit = Get-Required $m3 '许愿提交按钮' '场景3.md'
      skip = Get-Required $m3 '许愿跳过按钮' '场景3.md'
    }
    end = [ordered]@{
      year = Get-Required $m3 '结尾年份' '场景3.md'
      title = Get-Required $m3 '结尾大字' '场景3.md'
      blessing = Get-Required $m3 '结尾祝语' '场景3.md'
      sign = Get-Required $m3 '结尾落款' '场景3.md'
    }
  }
}

$json = $data | ConvertTo-Json -Depth 10
$json = $json -replace '<', '\u003c'

$html = [IO.File]::ReadAllText($htmlPath, [Text.Encoding]::UTF8)
$openTag = '<script id="scene-texts" type="application/json">'
$closeTag = '</script>'
$i = $html.IndexOf($openTag)
if ($i -lt 0) { throw "$htmlName 缺少 scene-texts 数据块" }
$j = $html.IndexOf($closeTag, $i + $openTag.Length)
if ($j -lt 0) { throw 'scene-texts 数据块没有闭合' }
$newHtml = $html.Substring(0, $i + $openTag.Length) + "`n" + $json + "`n" + $html.Substring($j)
if ($newHtml -notmatch "(?m)^\s*var REPORT_HOST = '[^']*';") { throw "$htmlName 缺少 REPORT_HOST 配置行" }
if ($newHtml -notmatch "(?m)^\s*var REPORT_PORT = \d+;") { throw "$htmlName 缺少 REPORT_PORT 配置行" }
$newHtml = [regex]::Replace($newHtml, "(?m)^\s*var REPORT_HOST = '[^']*';", "  var REPORT_HOST = '$reportHost';")
$newHtml = [regex]::Replace($newHtml, "(?m)^\s*var REPORT_PORT = \d+;", "  var REPORT_PORT = 8080;")
[IO.File]::WriteAllText($htmlPath, $newHtml, $utf8)
if ($reportHost -ne '') {
  Write-Host "Synced docs -> $htmlName (report host: $reportHost`:8080)"
} else {
  Write-Host "Synced docs -> $htmlName (report host: auto same-origin)"
}
