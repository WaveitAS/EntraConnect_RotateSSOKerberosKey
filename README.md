# EntraConnect_RotateSSOKerberosKey
Script for rotating the Kerberos key used by Entra Connect SSO

Microsoft anbefaler rotering av Kerberos Key for SSO minst hver 30. dag
Krav til kjøring:
-Må kjøres på server hvor Entra COnnect er installert
-Må kjøres som administrator på lokal server
-Må autentisere mot domenet med domene-administrator
-Må autentisere mot M365 med bruker som har rollen Hybrid Identity Administrator
-Må kun kjøres en gang per forest

Følgende kommando skal kjøres på server:
$Script="$env:TEMP\Rotate-AzureADSSOKerberosKey.ps1"; Invoke-WebRequest "https://raw.githubusercontent.com/WaveitAS/EntraConnect_RotateSSOKerberosKey/v1.0.0/Rotate-AzureADSSOKerberosKey.ps1" -OutFile $Script; & $Script
