param(
    [string]$action,
    [string]$username
)

$ErrorActionPreference = "Stop"

if (!$action) {
    Write-Host "1. Disk"
    Write-Host "2. Users"
    Write-Host "3. Check"
    Write-Host "4. NewUser"
    $action = Read-Host "Select"
}

switch ($action) {
    {$_ -in "1","disk"} {
        Get-PSDrive -PSProvider FileSystem
    }
    {$_ -in "2","users"} {
        quser
    }
    {$_ -in "3","check","4","newuser"} {
        if (!$username -and $action -in "3","4") {
            $username = Read-Host "Username"
        }

        if ($username -notmatch '^[a-z][a-z0-9_-]{0,19}$') {
            Write-Host "Invalid or missing username"
            exit 2
        }

        if ($action -in "3","check") {
            Get-LocalUser -Name $username
        } else {
            if (Get-LocalUser -Name $username -ErrorAction SilentlyContinue) {
                Write-Host "User already exists"
                exit 3
            }

            $password = Read-Host "Password" -AsSecureString
            New-LocalUser -Name $username -Password $password
            Add-LocalGroupMember -SID "S-1-5-32-545" -Member $username
            net user $username /passwordreq:yes /logonpasswordchg:yes
            Write-Host "User created successfully"
        }
    }
    {$_ -in "-h","--help"} {
        Write-Host "Usage: tool.ps1 disk|users|check USER|newuser USER"
    }
    default {
        Write-Host "Invalid option"
        exit 2
    }
}
