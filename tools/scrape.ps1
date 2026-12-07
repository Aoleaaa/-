# 星布谷地菜谱抓取脚本
# 由 GitHub Actions 每天调用；本地也能直接跑
# 原则：只在抓到"数据里没有的新菜"时才追加，抓不到就什么都不做，绝不破坏现有数据

$ErrorActionPreference = 'Continue'
$root = Split-Path -Parent $PSScriptRoot
if (-not $root) { $root = (Get-Location).Path }
$dataPath = Join-Path $root 'data.json'
if (-not (Test-Path $dataPath)) { $dataPath = Join-Path (Get-Location).Path 'data.json' }

Write-Host "data.json: $dataPath"
$parsed = Get-Content $dataPath -Raw -Encoding UTF8 | ConvertFrom-Json
$existing = @($parsed)
if ($existing.Count -eq 1 -and $existing[0] -is [System.Array]) { $existing = @($existing[0]) }
Write-Host ("现有条目: " + $existing.Count)
if ($existing.Count -lt 20) {
    Write-Host "data.json 解析结果异常，为免破坏数据，本次不写入，直接退出"
    exit 1
}

$known = @{}
foreach ($d in $existing) { $known[$d.t] = $true }

$ua = 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0 Safari/537.36'
$added = New-Object System.Collections.ArrayList

function Get-Plain([string]$url) {
    try {
        $r = Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 30 -Headers @{ 'User-Agent' = $ua }
        $t = $r.Content
        $t = [regex]::Replace($t, '(?s)<script.*?</script>', ' ')
        $t = [regex]::Replace($t, '(?s)<style.*?</style>', ' ')
        $t = [regex]::Replace($t, '<[^>]+>', "`n")
        $t = [System.Net.WebUtility]::HtmlDecode($t)
        $t = [regex]::Replace($t, '[ \t]+', ' ')
        $t = [regex]::Replace($t, '(\r?\n\s*){2,}', "`n")
        return $t
    } catch {
        Write-Host ("  抓取失败 " + $url + " : " + $_.Exception.Message)
        return $null
    }
}

function Add-Dish([string]$name, $mats, [string]$tool, [string]$cat) {
    $name = $name.Trim()
    if ($name.Length -lt 2 -or $name.Length -gt 20) { return }
    if ($known.ContainsKey($name)) { return }
    if ($mats.Count -lt 2) { return }
    $known[$name] = $true
    [void]$added.Add([pscustomobject]@{
        n = ''
        t = $name
        c = $cat
        m = @($mats)
        w = $tool
        e = '自动抓取，待核实'
    })
    Write-Host ("  + [" + $cat + "] " + $name + " = " + ($mats -join ' + ') + " / " + $tool)
}

# ---------- 1. 简单菜（游戏宝文字版） ----------
Write-Host "== 简单菜 =="
$txt = Get-Plain 'https://m.youxibao.com/gonglue/42152.html'
if ($txt) {
    foreach ($m in [regex]::Matches($txt, '([\u4e00-\u9fa5A-Za-z0-9（）()·]{2,16})：([^\n]{2,40})')) {
        $name = $m.Groups[1].Value
        $val = $m.Groups[2].Value.Trim()
        if ($val -notmatch '\+' -or $val -match '厨具') { continue }
        $mats = @($val -split '\+' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        Add-Dish $name $mats '煮锅' '简单菜'
    }
}

# ---------- 2/3/4. 九游的招牌 / 宴客 / 秘制 ----------
$sources = @(
    @{ u = 'https://www.9game.cn/xingbugudi/12125393.html'; cat = '招牌菜' },
    @{ u = 'https://www.9game.cn/xingbugudi/12114760.html'; cat = '宴客菜' },
    @{ u = 'https://www.9game.cn/xingbugudi/12168561.html'; cat = '秘制菜' }
)
foreach ($s in $sources) {
    Write-Host ("== " + $s.cat + " ==")
    $txt = Get-Plain $s.u
    if (-not $txt) { continue }
    foreach ($m in [regex]::Matches($txt, '编号\s*[-－]?\s*([A-Za-z0-9]{1,6})\s*[-－]\s*([^\n，,]{2,20})\s*\n+\s*([^\n]{2,80}?)[，,]?\s*厨具[：:]\s*([^\n，,]{1,6})')) {
        $name = $m.Groups[2].Value.Trim()
        $matText = $m.Groups[3].Value.Trim()
        $tool = $m.Groups[4].Value.Trim()
        $mats = @($matText -split '\+' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
        if ($mats.Count -lt 2) { continue }
        if ($tool -notmatch '煮锅|烤箱|榨汁机') { continue }
        Add-Dish $name $mats $tool $s.cat
    }
}

Write-Host ("新增: " + $added.Count)
if ($added.Count -gt 0) {
    $all = @($existing) + @($added)
    $json = $all | ConvertTo-Json -Depth 5
    $utf8 = New-Object System.Text.UTF8Encoding($false)
    [System.IO.File]::WriteAllText($dataPath, $json, $utf8)
    Write-Host ("已写入，总计 " + $all.Count)
} else {
    Write-Host "没有新菜，data.json 保持不动"
}


