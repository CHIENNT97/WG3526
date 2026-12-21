param(
    [string]$Router = "root@192.168.1.1"
)

$ErrorActionPreference = "Stop"
$BaseDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$SshOpts = @("-o", "BatchMode=yes", "-o", "StrictHostKeyChecking=no", "-o", "UserKnownHostsFile=NUL")

function Upload-LFFile {
    param([string]$LocalPath, [string]$RemotePath, [string]$Mode = "644")
    $text = [System.IO.File]::ReadAllText($LocalPath, [System.Text.Encoding]::UTF8)
    $text = $text.Replace("`r`n", "`n").Replace("`r", "`n")
    $remoteDir = ($RemotePath -replace '/[^/]+$', '')
    Write-Host "Uploading $LocalPath -> $RemotePath (mode $Mode)..."
    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = "ssh"
    $psi.Arguments = ($SshOpts + @($Router, "mkdir -p '$remoteDir' && cat > '$RemotePath' && chmod $Mode '$RemotePath'")) -join " "
    $psi.RedirectStandardInput = $true
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.UseShellExecute = $false
    $proc = [System.Diagnostics.Process]::Start($psi)
    $utf8NoBom = New-Object System.Text.UTF8Encoding($false)
    $bytes = $utf8NoBom.GetBytes($text)
    $proc.StandardInput.BaseStream.Write($bytes, 0, $bytes.Length)
    $proc.StandardInput.Close()
    $stderr = $proc.StandardError.ReadToEnd()
    $proc.WaitForExit()
    if ($proc.ExitCode -ne 0) {
        throw "Upload failed for $RemotePath (exit $($proc.ExitCode)): $stderr"
    }
}

Write-Host "Backing up original /www/index.html if not already backed up..."
& ssh @SshOpts $Router "[ -f /www/index.html.luci.bak ] || cp /www/index.html /www/index.html.luci.bak"
if ($LASTEXITCODE -ne 0) {
    throw "Backup failed (exit $LASTEXITCODE)"
}

Upload-LFFile -LocalPath "$BaseDir\www\lib\wwan_auth.lua" -RemotePath "/usr/lib/lua/wwan_auth.lua" -Mode "644"
Upload-LFFile -LocalPath "$BaseDir\www\cgi-bin\wwan-auth" -RemotePath "/www/cgi-bin/wwan-auth" -Mode "755"
Upload-LFFile -LocalPath "$BaseDir\www\cgi-bin\wwan-status" -RemotePath "/www/cgi-bin/wwan-status" -Mode "755"
Upload-LFFile -LocalPath "$BaseDir\www\cgi-bin\wwan-ec20-action" -RemotePath "/www/cgi-bin/wwan-ec20-action" -Mode "755"
Upload-LFFile -LocalPath "$BaseDir\www\cgi-bin\wwan-l860-action" -RemotePath "/www/cgi-bin/wwan-l860-action" -Mode "755"
Upload-LFFile -LocalPath "$BaseDir\www\cgi-bin\wwan-dw5829-action" -RemotePath "/www/cgi-bin/wwan-dw5829-action" -Mode "755"
Upload-LFFile -LocalPath "$BaseDir\www\cgi-bin\wwan-sms" -RemotePath "/www/cgi-bin/wwan-sms" -Mode "755"
Upload-LFFile -LocalPath "$BaseDir\www\cgi-bin\wwan-wifi" -RemotePath "/www/cgi-bin/wwan-wifi" -Mode "755"
Upload-LFFile -LocalPath "$BaseDir\www\cgi-bin\wwan-ttl" -RemotePath "/www/cgi-bin/wwan-ttl" -Mode "755"
Upload-LFFile -LocalPath "$BaseDir\www\cgi-bin\wwan-clients" -RemotePath "/www/cgi-bin/wwan-clients" -Mode "755"
Upload-LFFile -LocalPath "$BaseDir\www\sbin\wwan-watchdog" -RemotePath "/usr/sbin/wwan-watchdog" -Mode "755"
Upload-LFFile -LocalPath "$BaseDir\www\init.d\wwan-watchdog" -RemotePath "/etc/init.d/wwan-watchdog" -Mode "755"
Upload-LFFile -LocalPath "$BaseDir\www\cgi-bin\wwan-watchdog" -RemotePath "/www/cgi-bin/wwan-watchdog" -Mode "755"
Upload-LFFile -LocalPath "$BaseDir\www\wwan\index.html" -RemotePath "/www/index.html" -Mode "644"
Upload-LFFile -LocalPath "$BaseDir\www\wwan\index.html" -RemotePath "/www/wwan/index.html" -Mode "644"

Write-Host "Ensuring Ping Watchdog default config (ENABLED=1) and starting service..."
& ssh @SshOpts $Router "[ -f /etc/wwan-watchdog.conf ] || printf 'ENABLED=1\nHOST1=8.8.8.8\nHOST2=1.1.1.1\nINTERVAL=60\nFAILS=2\nCOOLDOWN=180\nACTION=smart_escalate\n' > /etc/wwan-watchdog.conf; if grep -q '^ENABLED=1' /etc/wwan-watchdog.conf; then /etc/init.d/wwan-watchdog enable && /etc/init.d/wwan-watchdog restart; fi"
if ($LASTEXITCODE -ne 0) {
    throw "Failed to enable/start wwan-watchdog (exit $LASTEXITCODE)"
}

Write-Host "Deploy complete! Open http://192.168.1.1/ (LuCI at http://192.168.1.1/cgi-bin/luci/)"
