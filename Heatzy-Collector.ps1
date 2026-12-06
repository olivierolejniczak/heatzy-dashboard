[CmdletBinding()]
param([Parameter(Mandatory=$true)][string]$Email,[Parameter(Mandatory=$true)][string]$Password,
      [Parameter(Mandatory=$false)][string]$LogPath="$PSScriptRoot\heatzy_log.json",
      [Parameter(Mandatory=$false)][int]$MaxDays=365)
Set-StrictMode -Version Latest; $ErrorActionPreference='Stop'
$API="https://euapi.gizwits.com"; $AID="c70a66ff039d41b4a220e198b0fcc8b3"
function WL{param([string]$M)"[$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss')] $M"|Out-File "$PSScriptRoot\heatzy_collector.log" -Append -Encoding UTF8}
try{$B=@{username=$Email;password=$Password;lang="fr"}|ConvertTo-Json;$R=Invoke-RestMethod -Uri "$API/app/login" -Method POST -Headers @{"X-Gizwits-Application-Id"=$AID;"Content-Type"="application/json"} -Body $B;$T=$R.token;WL "Auth OK"}catch{WL "ERR Auth:$_";exit 1}
$H=@{"X-Gizwits-Application-Id"=$AID;"X-Gizwits-User-token"=$T}
try{$D=(Invoke-RestMethod -Uri "$API/app/bindings?limit=30&skip=0" -Method GET -Headers $H).devices;WL "$($D.Count) appareils"}catch{WL "ERR:$_";exit 1}
$S=@{}
foreach($d in $D){try{$A=(Invoke-RestMethod -Uri "$API/app/devdata/$($d.did)/latest" -Method GET -Headers $H).attr;$S[$d.dev_alias]=@{cur_temp=$A.cur_temp;cur_humi=$A.cur_humi;cur_mode=$A.cur_mode;Heating_state=$A.Heating_state;window_switch=$A.window_switch;cft_temp=$A.cft_temp;eco_temp=$A.eco_temp;timer_switch=$A.timer_switch;derog_mode=$A.derog_mode;derog_time=$A.derog_time}}catch{WL "WARN $($d.dev_alias):$_"}}
$L=@()
if(Test-Path $LogPath){
  try{$Raw=Get-Content $LogPath -Encoding UTF8 -Raw}catch{WL "ERR lecture:$_";exit 1}
  if($Raw -and $Raw.Trim()){
    try{$L=$Raw|ConvertFrom-Json}catch{
      $Bad="$LogPath.corrupt-$(Get-Date -Format 'yyyyMMdd-HHmmss')"
      Move-Item -LiteralPath $LogPath -Destination $Bad
      WL "WARN JSON illisible, conserve dans $Bad"
    }
  }
}
$C=(Get-Date).AddDays(-$MaxDays);$L=@($L|Where-Object{[datetime]$_.ts -ge $C})
$L+=[PSCustomObject]@{ts=(Get-Date).ToString("yyyy-MM-dd HH:mm:ss");data=$S}
try{ConvertTo-Json -InputObject @($L) -Depth 6 -Compress|Out-File "$LogPath.tmp" -Encoding UTF8 -Force;Move-Item -LiteralPath "$LogPath.tmp" -Destination $LogPath -Force;WL "OK $($L.Count)"}catch{WL "ERR:$_";exit 1}
