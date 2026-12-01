<#
.SYNOPSIS
Returns the certificate provided by the requested server.

.FUNCTIONALITY
TLS/SSL

.EXAMPLE
Get-ServerCertificate webcoder.info

Server      : webcoder.info
Subject     : CN=webcoder.info
Issuer      : CN=R11, O=Let's Encrypt, C=US
Issued      : 2024-07-06 15:51:57
Expires     : 2024-10-04 15:51:56
Thumbprint  : 363A8CBAB35E6F3254CBB52FE00D0E0E0B3606BC
Certificate : [Subject]...
Extensions  : {[Subject Alternative Name, DNS Name=...
Chain       : System.Security.Cryptography.X509Certificates.X509Chain
#>

[CmdletBinding()] Param(
# The server (hostname) to return the TLS/SSL certificate from.
[Parameter(Position=0,Mandatory=$true,ValueFromRemainingArguments=$true)][string[]] $Server
)
Begin
{
	filter Get-ServerCertificate
	{
		[CmdletBinding()] Param(
		[Parameter(Position=0,Mandatory=$true,ValueFromPipeline=$true)][string] $Server
		)
		Process
		{
			$name = $Server -replace ':\d+\z'
			[int] $port = $Server -like '*:*' ? ($Server -replace '\A.+:') : 443
			$tcp = New-Object Net.Sockets.TcpClient $name, $port
			$ssl = New-Object Net.Security.SslStream ($tcp.GetStream())
			$ssl.AuthenticateAsClient($name)
			$cert = $ssl.RemoteCertificate
			$chain = New-Object Security.Cryptography.X509Certificates.X509Chain
			[void]$chain.Build($cert)
			$ext = @{}
			$cert.Extensions |ForEach-Object {$ext.Add($_.Oid.FriendlyName, (New-Object Security.Cryptography.AsnEncodedData $_.Oid, $_.RawData).Format($true).Trim())}
			return [pscustomobject]@{
				Server      = $Server
				Subject     = $cert.Subject
				AltNames    = $ext.ContainsKey('Subject Alternative Name') ? $ext['Subject Alternative Name'] : $null
				Issuer      = $cert.Issuer
				Issued      = $cert.NotBefore
				Expires     = $cert.NotAfter
				Thumbprint  = $cert.Thumbprint
				Certificate = $cert
				Extensions  = $ext
				Chain       = $chain
			}
		}
		Clean
		{
			${tcp}?.Dispose()
			${ssl}?.Dispose()
		}
	}
}
Process
{
	$Server |Get-ServerCertificate
}
