# Define the output file location
$outputFile = "$env:USERPROFILE\Desktop\system_info.txt"

# Get CPU Name and Processor ID
$cpu = Get-WmiObject Win32_Processor
$cpuName = $cpu.Name
$cpuID = $cpu.ProcessorId

# Get Serial Number
$bios = Get-WmiObject Win32_BIOS
$serialNumber = $bios.SerialNumber

# Get RAM Info (total memory in GB)
$ram = Get-WmiObject Win32_PhysicalMemory | Measure-Object -Property Capacity -Sum
$ramGB = [math]::round($ram.Sum / 1GB, 2)

# Get Storage Info (total storage capacity in GB)
$storage = Get-WmiObject Win32_DiskDrive | Measure-Object -Property Size -Sum
$storageGB = [math]::round($storage.Sum / 1GB, 2)

# Get Monitor Information (make, model, serial number)
$monitors = Get-WmiObject WmiMonitorID -Namespace root\wmi
$monitorInfo = ""
foreach ($monitor in $monitors) {
    $make = [System.Text.Encoding]::ASCII.GetString($monitor.ManufacturerName)
    $model = [System.Text.Encoding]::ASCII.GetString($monitor.ProductCodeID)
    $serial = [System.Text.Encoding]::ASCII.GetString($monitor.SerialNumberID)
    $monitorInfo += "Monitor Make: $make`nMonitor Model: $model`nMonitor Serial: $serial`n`n"
}

# Get Keyboard Information
$keyboard = Get-WmiObject Win32_Keyboard
$keyboardInfo = ""
foreach ($kb in $keyboard) {
    $keyboardInfo += "Keyboard Description: $($kb.Description)`n"
    $keyboardInfo += "Keyboard DeviceID: $($kb.DeviceID)`n`n"
}

# Get Mouse Information
$mouse = Get-WmiObject Win32_PointingDevice
$mouseInfo = ""
foreach ($m in $mouse) {
    $mouseInfo += "Mouse Description: $($m.Description)`n"
    $mouseInfo += "Mouse DeviceID: $($m.DeviceID)`n`n"
}

# Get User Account Information
$username = $env:UserName
$domain = $env:UserDomain

# Get Host Name and IP Address
$hostname = $env:COMPUTERNAME
$ipAddress = (Test-Connection -ComputerName (hostname) -Count 1).IPV4Address.IPAddressToString

# Write system information to file
$systemInfo = @"
System Information:
====================
CPU Name: $cpuName
CPU Serial Number: $cpuID
System Serial Number: $serialNumber
RAM (GB): $ramGB
Storage (GB): $storageGB

Monitor Information:
=====================
$monitorInfo

Keyboard Information:
======================
$keyboardInfo

Mouse Information:
===================
$mouseInfo

User Account Information:
=========================
Username: $username
Domain: $domain

Network Information:
====================
Host Name: $hostname
IP Address: $ipAddress
"@

# Save the system info to the text file
$systemInfo | Out-File -FilePath $outputFile -Encoding UTF8

# Notify the user
Write-Host "System information saved to $outputFile. Please send this file to support."