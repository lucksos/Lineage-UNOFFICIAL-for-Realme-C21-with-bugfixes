# Analisa uma captura de "getevent -lt" do painel de toque: taxa de relatorio e regularidade.
param([Parameter(Mandatory)][string]$Arquivo)

$syn = New-Object System.Collections.Generic.List[double]
$ys  = New-Object System.Collections.Generic.List[int]
$y = -1
foreach ($l in [IO.File]::ReadLines($Arquivo)) {
    if ($l -match '^\[\s*(\d+\.\d+)\]\s+(\S+)\s+(\S+)\s+([0-9a-f]+)') {
        $t = [double]::Parse($Matches[1], [Globalization.CultureInfo]::InvariantCulture)
        if ($Matches[3] -eq 'ABS_MT_POSITION_Y') { $y = [Convert]::ToInt32($Matches[4], 16) }
        elseif ($Matches[3] -eq 'SYN_REPORT') { $syn.Add($t); $ys.Add($y) }
    }
}
"relatorios (SYN_REPORT): $($syn.Count)   duracao: {0:N1} s" -f ($syn[$syn.Count-1] - $syn[0])

$iv = New-Object System.Collections.Generic.List[double]
$passo = New-Object System.Collections.Generic.List[int]
$contatos = 1
for ($i = 1; $i -lt $syn.Count; $i++) {
    $d = ($syn[$i] - $syn[$i-1]) * 1000
    if ($d -gt 60) { $contatos++; continue }
    $iv.Add($d); $passo.Add([Math]::Abs($ys[$i] - $ys[$i-1]))
}
$s = @($iv | Sort-Object)
$med = $s[[int]($s.Count/2)]
"contatos (toques separados): $contatos   intervalos dentro de contato: $($s.Count)"
"intervalo entre relatorios (ms): p05={0:N2} mediana={1:N2} p95={2:N2} max={3:N2}" -f $s[[int]($s.Count*0.05)], $med, $s[[int]($s.Count*0.95)], $s[-1]
"taxa tipica do painel: {0:N0} Hz" -f (1000/$med)
$b = @{ '<6ms'=0; '6-10ms'=0; '10-14ms'=0; '14-19ms'=0; '19-30ms'=0; '>30ms'=0 }
foreach ($d in $iv) {
    if ($d -lt 6) { $b['<6ms']++ } elseif ($d -lt 10) { $b['6-10ms']++ } elseif ($d -lt 14) { $b['10-14ms']++ }
    elseif ($d -lt 19) { $b['14-19ms']++ } elseif ($d -lt 30) { $b['19-30ms']++ } else { $b['>30ms']++ }
}
foreach ($k in '<6ms','6-10ms','10-14ms','14-19ms','19-30ms','>30ms') { "  {0,-8} {1,5}  ({2:N1}%)" -f $k, $b[$k], (100*$b[$k]/$iv.Count) }
$zero = @($passo | Where-Object { $_ -eq 0 }).Count
"relatorios sem mudanca de posicao Y: $zero de $($passo.Count) ({0:N1}%)" -f (100*$zero/$passo.Count)
