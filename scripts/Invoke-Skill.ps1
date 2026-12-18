<#
.SYNOPSIS
PowerShell runner for standalone skill repository aia-competitor-price-stock-monitor.
#>
[CmdletBinding()]
param(
    [ValidateSet('Info', 'Checklist', 'Template', 'Validate', 'InstallLocal')]
    [string]$Mode = 'Info',
    [string]$Path = '',
    [string]$TargetDir = '.agents/skills/aia-competitor-price-stock-monitor'
)

$ErrorActionPreference = 'Stop'
$SkillId = '464'
$SkillSlug = 'aia-competitor-price-stock-monitor'
$RepoUrl = 'https://github.com/vbc-official/aia-competitor-price-stock-monitor.git'

$RequiredInputs = @(
    @{ Field = 'Danh sách SKU trọng tâm & URL đối thủ'; Detail = 'Bảng ánh xạ mã SKU nội bộ với đường dẫn trang sản phẩm công khai của 3-5 đối thủ chính.' },
    @{ Field = 'Quy cách quy đổi đơn vị (Unit Normalization)'; Detail = 'Dung tích/trọng lượng/số lượng mỗi đơn vị bán để tính giá quy đổi chuẩn (ví dụ giá trên 100ml hoặc 1 cái).' },
    @{ Field = 'Tần suất quét & Ngưỡng cảnh báo'; Detail = 'Lịch chạy (1-2 lần/ngày) và mức chênh lệch giá kích hoạt cảnh báo (ví dụ đối thủ rẻ hơn > 5% hoặc chuyển trạng thái Hết hàng).' },
    @{ Field = 'Kênh nhận báo cáo & Kho lưu lịch sử'; Detail = 'Google Sheets/Database lưu chuỗi thời gian và kênh Slack/Telegram/Email nhận alert.' }
)
$Checklist = @(
    'Bảng ánh xạ SKU nội bộ - URL đối thủ kèm hệ số quy đổi đơn vị chuẩn.',
    'Module thu thập giá & trạng thái tồn kho có Sanity Check chống lỗi parse.',
    'Kho lưu lịch sử biến động giá theo ngày (Time-series) và tính Price Index.',
    'Hệ thống cảnh báo tự động khi đối thủ phá giá hoặc hết hàng SKU trọng tâm.'
)

switch ($Mode) {
    'Info' {
        [PSCustomObject]@{
            Id = $SkillId
            Slug = $SkillSlug
            Title = 'Giám sát biến động giá bán và tình trạng tồn kho đối thủ công khai'
            Category = 'AI Agent, Tự động hóa & BI Dữ liệu'
            RequiredInputs = $RequiredInputs.Count
            ChecklistItems = $Checklist.Count
            CloneCommand = "git clone $RepoUrl $TargetDir"
        } | Format-List
    }
    'Checklist' {
        for ($i = 0; $i -lt $Checklist.Count; $i++) {
            Write-Output ("{0}. [ ] {1}" -f ($i + 1), $Checklist[$i])
        }
    }
    'Template' {
        $outPath = if ($Path) { $Path } else { "$SkillSlug-input.json" }
        $tpl = [ordered]@{}
        foreach ($item in $RequiredInputs) { $tpl[$item.Field] = '' }
        $tpl | ConvertTo-Json -Depth 4 | Set-Content -Path $outPath -Encoding UTF8
        Write-Output "Created template at $outPath"
    }
    'Validate' {
        if (-not $Path -or -not (Test-Path $Path)) { throw "Provide an existing JSON file via -Path." }
        $payload = Get-Content -Path $Path -Raw -Encoding UTF8 | ConvertFrom-Json
        $missing = @()
        $present = @()
        foreach ($item in $RequiredInputs) {
            $f = $item.Field
            $val = $payload.$f
            if ($null -eq $val -or [string]::IsNullOrWhiteSpace([string]$val)) { $missing += $f } else { $present += $f }
        }
        [PSCustomObject]@{ Skill = $SkillSlug; Ready = ($missing.Count -eq 0); Present = $present; Missing = $missing } | ConvertTo-Json -Depth 4
        if ($missing.Count -gt 0) { exit 2 }
    }
    'InstallLocal' {
        git clone $RepoUrl $TargetDir
    }
}
