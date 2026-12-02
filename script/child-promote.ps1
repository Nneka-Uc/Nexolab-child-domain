# 03 - Run on the CHILD server after 02-child-prepare.ps1 succeeded.
# Promotes the server as the first DC of the child domain.
# Enter the credentials as NEXOLAB\Administrator (an Enterprise Admin).
# Passwords are requested at the prompt. Do not hardcode them.

$ChildName  = "germany"
$ParentFqdn = "nexolab.corp.test"

$cred = Get-Credential -Message "Enterprise Admin of the parent, e.g. NEXOLAB\Administrator"

# 1. Prerequisite test (changes nothing). Fix every error before continuing.
#    Warnings about DNS delegation or NT 4.0 cryptography are fine.
Test-ADDSDomainInstallation `
  -NewDomainName $ChildName `
  -ParentDomainName $ParentFqdn `
  -DomainType ChildDomain `
  -InstallDns `
  -Credential $cred

# 2. Promote. -DomainMode is left out so it follows the forest level.
#    You are asked for the DSRM password and for confirmation. The server restarts.
Install-ADDSDomain `
  -NewDomainName $ChildName `
  -ParentDomainName $ParentFqdn `
  -DomainType ChildDomain `
  -InstallDns `
  -Credential $cred
