# 00 - Run on the PARENT server (Windows Server 2025, Desktop Experience)
# Creates the forest root domain. Run PowerShell as Administrator.
# Edit the values below to match your own network.

$Adapter   = "Ethernet0"          # name from Get-NetAdapter
$ParentIP  = "192.168.2.120"
$Gateway   = "192.168.2.1"
$Prefix    = 24
$ForestFqdn = "nexolab.corp.test"
$Netbios   = "NEXOLAB"

# 1. Static IP, DNS points to itself, IPv6 off, time zone
New-NetIPAddress -InterfaceAlias $Adapter -IPAddress $ParentIP -PrefixLength $Prefix -DefaultGateway $Gateway
Set-DnsClientServerAddress -InterfaceAlias $Adapter -ServerAddresses $ParentIP
Disable-NetAdapterBinding -Name $Adapter -ComponentID ms_tcpip6
Set-TimeZone -Name "W. Europe Standard Time"

# 2. Install the AD DS role
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools

# 3. Create the forest.
# WinThreshold = Windows Server 2016 functional level, so Server 2016/2019/2022/2025
# domain controllers can join later. Remove -ForestMode and -DomainMode to use the
# highest level (Server 2025), which only allows Server 2025 domain controllers.
# The DSRM password is requested securely. Do not hardcode it.
Install-ADDSForest `
  -DomainName $ForestFqdn `
  -DomainNetbiosName $Netbios `
  -ForestMode WinThreshold `
  -DomainMode WinThreshold `
  -InstallDns `
  -SafeModeAdministratorPassword (Read-Host "DSRM password" -AsSecureString)
# The server restarts when finished.

