# 01 - Run on the PARENT server after an IP change, or when DNS events 404/408 appear.
# Edit the values below to match your own network.

$Adapter  = "Ethernet0"
$ParentIP = "192.168.2.120"

# DNS must point to itself, IPv6 must not advertise the router as a DNS server
Set-DnsClientServerAddress -InterfaceAlias $Adapter -ServerAddresses $ParentIP
Disable-NetAdapterBinding -Name $Adapter -ComponentID ms_tcpip6

# Make the DNS server listen on the new address (fixes events 404 and 408)
Set-DnsServerSetting -ListenAddresses $ParentIP
Restart-Service DNS

# Re-register records with the new IP
ipconfig /registerdns
Restart-Service Netlogon

# Check the result
Get-DnsServerResourceRecord -ZoneName "nexolab.corp.test" -RRType A
Get-ADForest | Select-Object Name, ForestMode, Domains
Get-ADDomain | Select-Object DNSRoot, DomainMode
