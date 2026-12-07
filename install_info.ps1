# Get installed software information
$softwareList = Get-WmiObject -Class Win32_Product | Select-Object Name, Version, InstallDate, Vendor

# Log software information
$output = "Installed Software:`n"
$output += ($softwareList | Format-Table -AutoSize | Out-String)
$output | Out-File -FilePath "$env:USERPROFILE\Desktop\InstalledSoftware.txt"
Write-Host "Installed software information saved to Desktop."