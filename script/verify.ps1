# 04 - Run on the CHILD server after the restart, then on the PARENT.
# Log in as GERMANY\Administrator (or NEXOLAB\Administrator).

$Adapter  = "Ethernet0"
$ChildIP  = "192.168.2.121"
$ParentIP = "192.168.2.120"

# Child DNS: itself first, parent second
Set-DnsClientServerAddress -InterfaceAlias $Adapter -ServerAddresses $ChildIP,$ParentIP
ipconfig /registerdns

# Domain and forest
Get-ADDomain | Select-Object DNSRoot, ParentDomain, DomainMode
Get-ADForest | Select-Object Name, ForestMode, Domains, GlobalCatalogs
Get-ADDomainController | Select-Object Name, Domain, IsGlobalCatalog

# Shares and services
net share
Get-Service NTDS, DNS, Netlogon

# Replication and health. Expect 0 failures.
repadmin /replsummary
dcdiag /q

# Name resolution in both directions (run each on the matching server)
# On the parent:  nslookup germany.nexolab.corp.test
# On the child:   nslookup nexolab.corp.test

# NOTE: dcdiag reports events from the last 24 hours, so startup warnings
# (global catalog, SYSVOL) can remain visible. Wait, restart once, rerun,
# and look only at new timestamps.
