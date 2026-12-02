# Active Directory Lab: Forest Root + Child Domain Across Two Computers

A home lab with a Windows Server 2025 forest root (`nexolab.corp.test`) and a child domain (`germany.nexolab.corp.test`), built on two physical computers running VMware with bridged networking.

## Lab layout

| Role | OS | Hostname | IP | DNS |
|---|---|---|---|---|
| Forest root DC | Windows Server 2025 (Desktop Experience) | NexolabDC01 | 192.168.2.120 | itself |
| Child domain DC | Windows Server 2025 (Server Core) | NexolabDC03 | 192.168.2.110 | parent first, then itself after promotion |

- Network: `192.168.2.0/24`, gateway `192.168.2.1`
- VMware network mode: **Bridged** on both hosts
- Forest and domain functional level: Windows Server 2025

## Prerequisites

- Two computers on the same LAN (Ethernet preferred over Wi-Fi)
- VMware Workstation on each, with VMnet0 bound to the physical adapter in use
- Parent DC already promoted with the DNS role
- Child server with a static IP, DNS pointing at the parent, same time zone as the parent

## Steps

### 1. Prepare the child server

```powershell
New-NetIPAddress -InterfaceAlias "Ethernet0" -IPAddress 192.168.2.121 -PrefixLength 24 -DefaultGateway 192.168.2.1
Set-DnsClientServerAddress -InterfaceAlias "Ethernet0" -ServerAddresses 192.168.2.120
Disable-NetAdapterBinding -Name "Ethernet0" -ComponentID ms_tcpip6
Set-TimeZone -Name "W. Europe Standard Time"
```

### 2. Verify before promoting

```powershell
Get-Date
ipconfig /flushdns
nslookup nexolab.corp.test
Test-NetConnection 192.168.2.120 -Port 389
```

- `nslookup` must report the parent DC as the answering server
- Port 389 must return `TcpTestSucceeded : True`
- Clocks must be within 5 minutes of each other

### 3. Install the role and promote

```powershell
Install-WindowsFeature AD-Domain-Services -IncludeManagementTools

Test-ADDSDomainInstallation -NewDomainName "germany" -ParentDomainName "nexolab.corp.test" -DomainType ChildDomain -InstallDns -Credential (Get-Credential)

Install-ADDSDomain -NewDomainName "germany" -ParentDomainName "nexolab.corp.test" -DomainType ChildDomain -InstallDns -Credential (Get-Credential)
```

Enter credentials as `NEXOLAB\Administrator` (an Enterprise Admin) and set a DSRM password when asked. The server reboots when finished.

### 4. Verify after the reboot

```powershell
Set-DnsClientServerAddress -InterfaceAlias "Ethernet0" -ServerAddresses 192.168.2.121,192.168.2.120
ipconfig /registerdns
Get-ADForest
repadmin /replsummary
dcdiag /q
```

`Get-ADForest` should list both domains, and `repadmin /replsummary` should show 0 failures.
![image of the result](https://github.com/Nneka-Uc/Nexolab-child-domain/blob/v1/Screenshot/Screenshot%202026-12-01%20015038.png)

## Troubleshooting

| Symptom | Cause | Fix |
|---|---|---|
| VMs on different computers cannot reach each other | Host-only networking is local to one machine | Switch both VMs to Bridged and bind VMnet0 to the real adapter |
| Old IP still shown after changing the VMware adapter | The IP is stored inside Windows, not VMware | Set a new static IP inside each VM |
| DNS events 404 / 408 on the parent after an IP change | DNS still listens on the old IP | DNS Manager → Properties → Interfaces, then `Restart-Service DNS` and `ipconfig /registerdns` |
| Ping fails but the server is up | ICMP echo is blocked by default | Test with `Test-NetConnection -Port` or enable the ICMPv4 echo rule |
| Port 389 fails toward the child before promotion | LDAP only listens on a DC | Expected, test toward the parent instead |
| "Verification of user credential permissions failed" | Child cannot resolve the parent domain | Check which server answers `nslookup`, then fix DNS |
| `nslookup` answers from the router at `fe80::1` | Router advertises itself as an IPv6 DNS server | Disable IPv6 on the adapter, flush the DNS cache |
| Prerequisite test fails on operating system version | Forest at 2025 level needs 2025 DCs | Use a Server 2025 child, or build the forest at the 2016 level |
| Kerberos or authentication errors | Clock difference over 5 minutes | Same time zone on both, correct the time |
| `dcdiag` shows global catalog or SYSVOL warnings | Startup events from the first minutes after promotion | Wait, restart once, rerun, and look only at new timestamps |

## Lessons learned

- Host-only networks never leave one physical computer. Use Bridged across two machines.
- Check which DNS server actually answered, not just the adapter settings.
- Functional levels decide which Windows versions can be DCs, so choose 2016 if you want older DCs.
- Run `Test-ADDSDomainInstallation` before every promotion.

## Next steps

- Create OUs, users and groups in the child domain
- Join a Windows client to the child domain
- Hybrid identity with Microsoft Entra Connect
