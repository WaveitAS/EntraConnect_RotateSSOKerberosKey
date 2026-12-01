#Requires -RunAsAdministrator

$ErrorActionPreference = "Stop"

# Script information
$ScriptName    = "Rotate-AzureADSSOKerberosKey"
$ScriptVersion = "1.0.0"
$StartTime     = Get-Date
$ComputerName  = $env:COMPUTERNAME
$Forest        = $null
$Result        = "NOT RUN"
$ErrorMessage  = $null

Write-Host ""
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host " Azure AD Seamless SSO - Kerberos Key Rollover" -ForegroundColor Cyan
Write-Host " Script version: $ScriptVersion" -ForegroundColor Cyan
Write-Host "============================================================" -ForegroundColor Cyan
Write-Host ""

try {
    # Determine local AD forest
    Import-Module ActiveDirectory -ErrorAction Stop
    $Forest = (Get-ADForest).Name

    Write-Host "Server : $ComputerName"
    Write-Host "Forest : $Forest"
    Write-Host ""

    # Import ADSync module
    $ADSyncModule = "$env:ProgramFiles\Microsoft Azure AD Sync\Bin\ADSync\ADSync.psd1"

    if (-not (Test-Path $ADSyncModule)) {
        throw "ADSync module not found: $ADSyncModule"
    }

    Import-Module $ADSyncModule -ErrorAction Stop

    # Import AzureADSSO module
    $SSOPath   = "$env:ProgramFiles\Microsoft Azure Active Directory Connect"
    $SSOModule = Join-Path $SSOPath "AzureADSSO.psd1"

    if (-not (Test-Path $SSOModule)) {
        throw "AzureADSSO module not found: $SSOModule"
    }

    Import-Module $SSOModule -ErrorAction Stop

    # Authenticate to Entra ID
    Write-Host "Authenticate with a Hybrid Identity Administrator..." -ForegroundColor Yellow
    New-AzureADSSOAuthenticationContext

    # Display current Seamless SSO status
    Write-Host ""
    Write-Host "Current Seamless SSO status:" -ForegroundColor Cyan
    Get-AzureADSSOStatus | ConvertFrom-Json | Format-List

    # Get on-premises AD credentials
    Write-Host ""
    Write-Host "Enter Domain Admin or delegated AD credentials for:" -ForegroundColor Yellow
    Write-Host $Forest -ForegroundColor Yellow

    $Creds = Get-Credential

    # Explicit confirmation
    Write-Host ""
    Write-Host "The Kerberos decryption key will be rotated for:" -ForegroundColor Yellow
    Write-Host "  Forest: $Forest" -ForegroundColor White
    Write-Host ""
    Write-Host "IMPORTANT: Update-AzureADSSOForest must not be run repeatedly" -ForegroundColor Yellow
    Write-Host "for the same forest during this operation." -ForegroundColor Yellow
    Write-Host ""

    $Confirm = Read-Host "Type YES to perform the key rollover"

    if ($Confirm -ne "YES") {
        $Result = "CANCELLED BY OPERATOR"
        Write-Host ""
        Write-Host "Operation cancelled. No changes were made." -ForegroundColor Yellow
    }
    else {
        # Perform rollover
        Write-Host ""
        Write-Host "Rotating Kerberos decryption key..." -ForegroundColor Cyan

        Update-AzureADSSOForest -OnPremCredentials $Creds

        $Result = "SUCCESS"

        Write-Host ""
        Write-Host "Kerberos decryption key rollover completed successfully." -ForegroundColor Green
    }
}
catch {
    $Result       = "FAILED"
    $ErrorMessage = $_.Exception.Message

    Write-Host ""
    Write-Host "ERROR: $ErrorMessage" -ForegroundColor Red
}
finally {
    $EndTime  = Get-Date
    $Duration = New-TimeSpan -Start $StartTime -End $EndTime

    Write-Host ""
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host " OPERATION SUMMARY" -ForegroundColor Cyan
    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host "Operation      : Azure AD Seamless SSO Kerberos key rollover"
    Write-Host "Script         : $ScriptName"
    Write-Host "Script version : $ScriptVersion"
    Write-Host "Server         : $ComputerName"

    if ($Forest) {
        Write-Host "Forest         : $Forest"
    }

    Write-Host "Started        : $($StartTime.ToString('yyyy-MM-dd HH:mm:ss'))"
    Write-Host "Completed      : $($EndTime.ToString('yyyy-MM-dd HH:mm:ss'))"
    Write-Host "Duration       : $(:Round($Duration.TotalSeconds, 1)) seconds"

    if ($Result -eq "SUCCESS") {
        Write-Host "Result         : SUCCESS" -ForegroundColor Green
        Write-Host "Action         : Kerberos decryption key rotated"
    }
    elseif ($Result -eq "CANCELLED BY OPERATOR") {
        Write-Host "Result         : CANCELLED BY OPERATOR" -ForegroundColor Yellow
        Write-Host "Action         : No changes made"
    }
    else {
        Write-Host "Result         : FAILED" -ForegroundColor Red
        Write-Host "Action         : Key rollover not confirmed as completed"

        if ($ErrorMessage) {
            Write-Host "Error          : $ErrorMessage" -ForegroundColor Red
        }
    }

    Write-Host "============================================================" -ForegroundColor Cyan
    Write-Host ""
}

if ($Result -eq "FAILED") {
    exit 1
}
else {
    exit 0
}
