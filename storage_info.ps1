# Define the output file location
$outputFile = "$env:USERPROFILE\Desktop\storage_info.txt"

# Get OS installation date (only if running on the system drive)
$osInstallDate = (Get-WmiObject Win32_OperatingSystem).InstallDate
$osInstallDateFormatted = [System.Management.ManagementDateTimeConverter]::ToDateTime($osInstallDate).ToString("yyyy-MM-dd HH:mm:ss")

# Initialize storage information variable
$storageInfo = ""

# Loop through each physical disk drive
$diskDrives = Get-WmiObject Win32_DiskDrive
foreach ($drive in $diskDrives) {
    # Determine connection type (SATA, NVMe, USB)
    $connectionType = $drive.InterfaceType
    $isExternal = if ($connectionType -eq "USB") { "Yes" } else { "No" }
    
    # Determine drive type (SSD or HDD based on MediaType or Model)
    $driveType = if ($drive.Model -match "SSD" -or $drive.MediaType -match "SSD") { "SSD" } else { "HDD" }
    
    # Total capacity of the drive in GB
    $totalSizeGB = [math]::round($drive.Size / 1GB, 2)

    # Serial Number of the drive
    $serialNumber = $drive.SerialNumber

    # Partition Style (GPT or MBR)
    $partitionStyle = switch ($drive.PartitionStyle) {
        "GPT" { "GPT" }
        "MBR" { "MBR" }
        default { "Unknown" }
    }

    # Retrieve partitions and logical disks for free and used space
    foreach ($partition in $drive | Get-WmiObject -Query "ASSOCIATORS OF {Win32_DiskDrive.DeviceID='$($drive.DeviceID)'} WHERE AssocClass=Win32_DiskDriveToDiskPartition") {
        foreach ($logicalDisk in $partition | Get-WmiObject -Query "ASSOCIATORS OF {Win32_DiskPartition.DeviceID='$($partition.DeviceID)'} WHERE AssocClass=Win32_LogicalDiskToPartition") {
            $driveLetter = $logicalDisk.DeviceID
            $fileSystem = $logicalDisk.FileSystem
            $freeSpaceGB = [math]::round($logicalDisk.FreeSpace / 1GB, 2)
            $usedSpaceGB = [math]::round(($logicalDisk.Size - $logicalDisk.FreeSpace) / 1GB, 2)
            $totalCapacityGB = [math]::round($logicalDisk.Size / 1GB, 2)
            $isSystemDrive = if ($logicalDisk.DeviceID -eq (Get-WmiObject Win32_OperatingSystem).SystemDrive) { "Yes" } else { "No" }

            # Add storage information for each logical drive to the report
            $storageInfo += "Drive Letter: $driveLetter`n"
            $storageInfo += "Drive Type: $driveType`n"
            $storageInfo += "Connection Type: $connectionType`n"
            $storageInfo += "Total Capacity (GB): $totalCapacityGB`n"
            $storageInfo += "Used Space (GB): $usedSpaceGB`n"
            $storageInfo += "Free Space (GB): $freeSpaceGB`n"
            $storageInfo += "Filesystem Type: $fileSystem`n"
            $storageInfo += "Serial Number: $serialNumber`n"
            $storageInfo += "Partition Style: $partitionStyle`n"
            $storageInfo += "Is System Drive: $isSystemDrive`n"
            $storageInfo += "Is External Drive: $isExternal`n"
            
            # Add OS installation date if the drive is the system drive
            if ($isSystemDrive -eq "Yes") {
                $storageInfo += "OS Installation Date: $osInstallDateFormatted`n"
            }

            $storageInfo += "`n"  # Add a blank line between drives
        }
    }
}

# Write storage information to file
$storageInfo | Out-File -FilePath $outputFile -Encoding UTF8

# Notify the user
Write-Host "Storage information saved to $outputFile. Please send this file to support if needed."