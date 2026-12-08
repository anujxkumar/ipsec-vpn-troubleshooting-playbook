<#
.SYNOPSIS
  Scan an exported IKE/IPsec log for known failure messages and print the likely cause and next check.
.EXAMPLE
  .\Find-IkeErrors.ps1 -Path .\fw-log.txt
  Get-Content .\fw-log.txt | .\Find-IkeErrors.ps1
#>
[CmdletBinding()]
param(
    [Parameter(ParameterSetName = 'File', Mandatory)] [string] $Path,
    [Parameter(ParameterSetName = 'Pipe', ValueFromPipeline)] [string] $InputLine
)
begin {
    $rules = @(
        @{ P = 'no shared key found';                        C = 'Local device has no PSK for this local/peer ID pair';      N = 'PSK saved? local ID vs WAN IP? multi-WAN egress? peer ID?' }
        @{ P = 'AUTHENTICATION_FAILED|pre-shared key mismatch|PSK mismatch'; C = 'PSK or identity mismatch';            N = 'Re-enter PSK both sides; compare local/peer IDs' }
        @{ P = 'NO_PROPOSAL_CHOSEN|no suitable proposal';    C = 'Proposal mismatch (P1 or P2)';                           N = 'Compare encryption, integrity, DH, PFS, lifetimes' }
        @{ P = 'TS_UNACCEPTABLE|proxy.?id|selector mismatch'; C = 'Phase 2 traffic selectors differ';                      N = 'Local/remote subnets both sides; route- vs policy-based' }
        @{ P = 'INVALID_KE_PAYLOAD';                          C = 'DH group mismatch';                                     N = 'DH / PFS group' }
        @{ P = 'sending retransmit|Retransmitting';           C = 'No reply from peer (yet)';                              N = 'UDP 500/4500 path, peer IP, peer config exists' }
        @{ P = 'INVALID_SPI';                                 C = 'SA state out of sync';                                  N = 'Clear SAs both sides; DPD' }
        @{ P = 'peer.*ID.*mismatch|IKE ID mismatch';          C = 'Peer IKE ID mismatch';                                  N = 'Local/peer ID type and value' }
        @{ P = 'state change: CONNECTING => DESTROYING';      C = 'IKE SA abandoned during setup';                         N = 'Look at the line just before it for the real reason' }
    )
    $hits = [System.Collections.Generic.List[object]]::new()
    $n = 0
    function Test-Line([string] $l) {
        $script:n++
        foreach ($r in $rules) {
            if ($l -match $r.P) { $hits.Add([pscustomobject]@{ Line = $script:n; Pattern = $r.P; Cause = $r.C; Next = $r.N; Text = $l.Trim() }) }
        }
    }
}
process { if ($PSCmdlet.ParameterSetName -eq 'Pipe' -and $InputLine) { Test-Line $InputLine } }
end {
    if ($Path) { Get-Content $Path | ForEach-Object { Test-Line $_ } }
    if (-not $hits.Count) { 'No known failure messages found.'; return }
    'Summary (most frequent first):'
    $hits | Group-Object Cause | Sort-Object Count -Descending | ForEach-Object {
        [pscustomobject]@{ Count = $_.Count; Cause = $_.Name; NextCheck = $_.Group[0].Next; Example = $_.Group[0].Text }
    } | Format-Table -Wrap -AutoSize
}
