# Active Directory Lab: Replication Guide

Forest root domain and child domain across two computers with VMware, Windows Server 2025 and PowerShell.

This guide fills the gaps in the README so that someone else can rebuild the lab. The VMs themselves are not shared. They are rebuilt from the steps below. Values such as IP addresses and names come from the original lab, so change them to match your own network.

## 1. What you need

- **Two physical computers** on the same router, Ethernet cable preferred over Wi-Fi.
- **VMware Workstation** on each computer (VMware Workstation Pro is free for personal use).
- **Windows Server 2025 evaluation ISO** from the Microsoft Evaluation Center (free, 180 days). Use it for both servers.
- Suggested VM size: 2 vCPU, 4 GB RAM and 60 GB disk for the parent (Desktop Experience). 2 vCPU, 2 to 4 GB RAM and 40 GB disk for the child (Server Core). Adjust to your hardware.
- **Versions used:** Windows Server 2025 (build: ______), VMware Workstation (version: ______), lab built in November/December 2026. Fill in your own values.

## 2. Network layout

```
                      Router 192.168.2.1
                     /                  \
   Computer 1 (host)                      Computer 2 (host)
   192.168.2.105                          192.168.2.102
        |                                      |
   VM: parent DC                          VM: child DC
   NexolabDC01                            NexolabDC03
   192.168.2.120                          192.168.2.110
   nexolab.corp.test                      germany.nexolab.corp.test

   Both VMs use Bridged networking (VMnet0) and sit directly on the LAN.
```

| Item | Value |
|---|---|
| Network | 192.168.2.0/24, gateway 192.168.2.1 |
| Parent DC | NexolabDC01, 192.168.2.120, DNS = itself |
| Child DC | NexolabDC03, 192.168.2.110, DNS = parent (192.168.2.120)|
| Forest root domain | nexolab.corp.test (NetBIOS NEXOLAB) |
| Child domain | germany.nexolab.corp.test |
| VMware network mode | Bridged on both VMs |

## 3. VMware settings

- Open **Edit > Virtual Network Editor > Change Settings** (needs administrator rights).
- Select **VMnet0** (type Bridged). Under "Bridged to", choose the physical adapter that is connected (the Realtek Ethernet or Wi-Fi card). Do not leave it on Automatic.
- In each VM: **Settings > Network Adapter > Bridged**, with **Connected** and **Connect at power on** ticked.
- Both host computers must be on the same subnet. Check with `ipconfig` on each host: the first three numbers must match.
- Do not use Host-only networking. It never leaves one physical computer, so two VMs on different computers cannot reach each other.
- Changing the adapter does not change the IP address inside Windows. Set the new static IP inside each VM.

## 4. Build the parent domain controller

Install Windows Server 2025 (Desktop Experience) in the first VM, then run `scripts/createparent.ps1` in PowerShell as Administrator. In short:

- Set a static IP, DNS pointing to itself, IPv6 disabled and the time zone.
- Install the role: `Install-WindowsFeature AD-Domain-Services -IncludeManagementTools`
- Create the forest with `Install-ADDSForest` and a DSRM password entered at the prompt.

The installation of active domain directory service can be done also on the Desktop
- Open the Server Manager
- Change your Computer Name and Restart the System (Optional)
- Setup up your network 
- Install the roles you need by clicking on the manage and select roles.
- Pick the roles you want and the features that you want
- After installation, Promote your it to a controller, choose the forest domain name
- And click the settings you want.
- After that restart the server for the changes to be implemented .

### Choose the functional level on purpose

A new Server 2025 forest can end up at the **Windows Server 2025** functional level, which allows only Server 2025 domain controllers. In the original lab this blocked a Server 2022 child with the message that the operating system version was incompatible. Decide before you create the forest:

- Use `-ForestMode WinThreshold -DomainMode WinThreshold` (Windows Server 2016 level) if you want Server 2016, 2019, 2022 and 2025 DCs in the lab.
- Leave the parameters out (highest level) only if every DC will run Server 2025.
- Check the level later with `Get-ADForest | Select ForestMode` and `Get-ADDomain | Select DomainMode`.

### After an IP change on the parent

Run `scripts/parent-dns-fixes.ps1`. It sets the DNS listening address (this clears DNS events 404 and 408), restarts DNS, re-registers the records and shows the A record.

## 5. Build the child domain controller

Install Windows Server 2025 (Server Core) in the second VM. It must match the functional level of the forest. Then:

- Run `scripts/child-prepare.ps1`: static IP (192.168.2.110), DNS = parent, IPv6 off, time zone, pre-checks, AD DS role.
- Check that `nslookup nexolab.corp.test` shows the **parent** as the answering server. If it shows your router (for example `fe80::1`), the router is advertising an IPv6 DNS server. Disable IPv6 on the adapter and flush the DNS cache.
- Check that `Test-NetConnection 192.168.2.120 -Port 389` returns `TcpTestSucceeded : True`.
- Check that the clocks of both servers are within 5 minutes and use the same time zone.
- Run `scripts/child-promote.ps1`. Enter the credentials as `NEXOLAB\Administrator`. Set a DSRM password when asked. The server restarts.
- After the restart, log in as `GERMANY\Administrator` (the password of the child server's former local Administrator) or as `NEXOLAB\Administrator`.

## 6. Verify and expected output

Run `scripts/04-verify.ps1` on the child and check these results against yours:

| Command | Expected result |
|---|---|
| `Get-ADForest` | Domains lists nexolab.corp.test and germany.nexolab.corp.test. RootDomain is nexolab.corp.test. Schema Master and Domain Naming Master are on the parent. |
| `Get-ADDomainController` | The child DC shows Domain = germany.nexolab.corp.test. IsGlobalCatalog becomes True after the initial replication. |
| `repadmin /replsummary` | 0 failures in both directions (for example 0 / 4 for each DC). |
| `net share` | SYSVOL and NETLOGON are listed. |
| `nslookup germany.nexolab.corp.test` (on the parent) | Returns the child DC address, 192.168.2.110. |
| `nslookup nexolab.corp.test` (on the child) | Returns the parent address, 192.168.2.120. |
| `dcdiag /q` | No output when every test passes. See the note below. |

**About dcdiag warnings.** dcdiag reports events from the last 24 hours. Right after promotion it can show global catalog and SYSVOL warnings from the first minutes while the new DC waited for its partitions. They disappear after replication finishes. Wait 15 to 30 minutes, restart the child once, rerun dcdiag and look only at events with new timestamps.

## 7. Troubleshooting table

| Symptom | Cause | Fix |
|---|---|---|
| VMs on different computers cannot reach each other | Host-only networking stays inside one computer | Use Bridged and>
| Old IP still shown after changing the VMware adapter | The IP is stored inside Windows | Set a new static IP inside e>
| DNS events 404 / 408 on the parent | DNS still listens on the old IP | `Set-DnsServerSetting -ListenAddresses`, resta>
| Ping fails but ports work | ICMP echo blocked by default | Test with `Test-NetConnection -Port`, or enable the ICMPv4>
| Port 389 fails toward the child before promotion | LDAP only listens on a DC | Expected. Test toward the pare


| Verification of user credential permissions failed | Child cannot resolve the parent domain | Check which server answ>
| nslookup answers from the router at `fe80::1` | Router advertises an IPv6 DNS server | Disable IPv6 on the adapter, f>
| Prerequisite test: OS version incompatible | Forest at the 2025 level needs 2025 DCs | Use a Server 2025 child or bui>
| Authentication errors | Clock difference over 5 minutes | Same time zone, correct the time |
| dcdiag shows GC or SYSVOL warnings after promotion | Startup events from the last 24 hours | Wait, restart once, reru>






