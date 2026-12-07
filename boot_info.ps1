# Get last boot time
$bootTime = (Get-CimInstance -ClassName Win32_OperatingSystem).LastBootUpTime
$bootTimeFormatted = [System.Management.ManagementDateTimeConverter]::ToDateTime($bootTime).ToString("yyyy-MM-dd HH:mm:ss")

# Get startup programs
$startupApps = Get-CimInstance -ClassName Win32_StartupCommand | Select-Object Name, Command, User, Location

# Log boot and startup program details
$output = "System Boot and Startup Information:`n"
$output += "Last Boot Time: $bootTimeFormatted`n`nStartup Programs:`n"
$output += ($startupApps | Format-Table -AutoSize | Out-String)

$output | Out-File -FilePath "$env:USERPROFILE\Desktop\StartupInfo.txt"
Write-Host "Startup information saved to Desktop."