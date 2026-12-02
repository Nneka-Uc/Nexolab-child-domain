# 02 - Run on the CHILD server (Windows Server 2025, Server Core)
# Prepares networking and checks everything before promotion.
# Edit the values below to match your own network.

$Adapter  = "Ethernet0"
$ChildIP  = "192.168.2.121"
$ParentIP = "192.168.2.120"
$Gateway  = "192.168.2.1"
$Prefix   = 24
$ParentFqdn = "nexolab.corp.test"

# 1. Static IP, DNS = parent, IPv6 off, same time zone as the parent
New-NetIPAddress -InterfaceAlias $Adapter -IPAddress $ChildIP -PrefixLength $Prefix -DefaultGateway $Gateway
Set-DnsClientServerAddress -InterfaceAlias $Adapter -ServerAddresses $ParentIP
Disable-NetAdapterBinding -Name $Adapter -ComponentID ms_tcpip6
Set-TimeZone -Name "W. Europe Standard Time"

# 2. Pre-checks
ipconfig /flushdns
Get-Date
Get-TimeZone
Get-DnsClientServerAddress -InterfaceAlias $Adapter

# nslookup must report the PARENT as the answering server, not the router
nslookup $ParentFqdn

# Port 389 (LDAP) on the parent must succeed
Test-NetConnection $ParentIP -Port 389
Test-NetConnection $ParentIP -Port 53

# 3. Install the AD DS role
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools
