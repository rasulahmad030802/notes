# Get CPU and memory usage
$cpuUsage = (Get-Counter '\Processor(_Total)\% Processor Time').CounterSamples.CookedValue
$memoryUsage = (Get-Counter '\Memory\% Committed Bytes In Use').CounterSamples.CookedValue

# Disk usage
$diskInfo = Get-WmiObject Win32_LogicalDisk | Where-Object { $_.DriveType -eq 3 } | Select-Object DeviceID, Size, FreeSpace

# Log CPU, memory, and disk info
$output = "CPU Usage: $cpuUsage%`nMemory Usage: $memoryUsage%`n"
$output += "Disk Usage:`n"
foreach ($disk in $diskInfo) {
    $freeSpaceGB = [math]::round($disk.FreeSpace / 1GB, 2)
    $totalSizeGB = [math]::round($disk.Size / 1GB, 2)
    $output += "$($disk.DeviceID): $freeSpaceGB GB free out of $totalSizeGB GB`n"
}

$output | Out-File -FilePath "$env:USERPROFILE\Desktop\SystemHealth.txt"
Write-Host "System health information saved to Desktop."