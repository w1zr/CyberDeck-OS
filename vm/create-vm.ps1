# Create the "CyberDeck OS" VirtualBox test VM and attach the built ISO.
# Never overwrites an existing VM or disk: it stops if either already exists.
#   powershell -ExecutionPolicy Bypass -File vm\create-vm.ps1 [-Efi] [-Name "CyberDeck OS"]
param(
    [string]$Name = "CyberDeck OS",
    [switch]$Efi,
    [int]$Cpus = 2,
    [int]$MemoryMB = 4096,
    [int]$DiskMB = 30720
)
$ErrorActionPreference = "Stop"
$vbm = "C:\Program Files\Oracle\VirtualBox\VBoxManage.exe"
$repo = Split-Path -Parent $PSScriptRoot
$iso = Get-ChildItem (Join-Path $repo "out") -Filter "cyberdeck-os-*-amd64.iso" |
       Sort-Object LastWriteTime -Descending | Select-Object -First 1
if (-not $iso) { throw "No ISO in out\. Build it first (build\build-iso.sh)." }

$existing = & $vbm list vms | Select-String -SimpleMatch "`"$Name`""
if ($existing) { throw "A VM named '$Name' already exists. Not touching it." }

$folder = ((& $vbm list systemproperties | Select-String "Default machine folder") -split ":\s+", 2)[1].Trim()
$disk = Join-Path $folder "$Name\$Name.vdi"
if (Test-Path $disk) { throw "Disk '$disk' already exists. Not touching it." }

& $vbm createvm --name $Name --ostype Ubuntu_64 --register | Out-Null
& $vbm modifyvm $Name --cpus $Cpus --memory $MemoryMB --vram 128 `
    --graphicscontroller vmsvga --audio-driver default --audio-out on `
    --nic1 nat --boot1 dvd --boot2 disk --boot3 none --boot4 none `
    --firmware $(if ($Efi) { "efi" } else { "bios" }) --rtc-use-utc on
& $vbm createmedium disk --filename $disk --size $DiskMB --format VDI | Out-Null
& $vbm storagectl $Name --name "SATA" --add sata --controller IntelAhci --portcount 2
& $vbm storageattach $Name --storagectl "SATA" --port 0 --device 0 --type hdd --medium $disk
& $vbm storageattach $Name --storagectl "SATA" --port 1 --device 0 --type dvddrive --medium $iso.FullName
Write-Output "Created VM '$Name' ($Cpus CPU, $MemoryMB MB RAM, $DiskMB MB disk, $(if ($Efi) {'UEFI'} else {'BIOS'})) with $($iso.Name)"
