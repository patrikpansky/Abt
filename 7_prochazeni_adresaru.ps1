<#
.SYNOPSIS
    Konzolová aplikace pro procházení adresářové struktury.
.DESCRIPTION
    Zobrazí aktuální cestu, počet souborů, velikost nejmenšího a největšího
    souboru a očíslovaný seznam podadresářů.
    Ovládání: číslo = vstup do podadresáře, U = o úroveň výš, Q = konec.
.PARAMETER Path
    Výchozí adresář. Pokud není zadán, použije se aktuální adresář.
.EXAMPLE
    .\Prochazeni-adresaru.ps1
.EXAMPLE
    .\Prochazeni-adresaru.ps1 -Path C:\Windows
#>

param(
    [string]$Path = (Get-Location).ProviderPath
)

# Převede počet bajtů na čitelný tvar (B, KB, MB, GB)
function Format-Size {
    param([long]$Bytes)

    if     ($Bytes -ge 1GB) { return '{0:N2} GB' -f ($Bytes / 1GB) }
    elseif ($Bytes -ge 1MB) { return '{0:N2} MB' -f ($Bytes / 1MB) }
    elseif ($Bytes -ge 1KB) { return '{0:N2} KB' -f ($Bytes / 1KB) }
    else                    { return "$Bytes B" }
}

# Vypíše informace o souborech v adresáři
function Show-FileInfo {
    param([object[]]$Files)

    $min = '-'
    $max = '-'
    if ($Files.Count -gt 0) {
        $stats = $Files | Measure-Object -Property Length -Minimum -Maximum
        $min = Format-Size $stats.Minimum
        $max = Format-Size $stats.Maximum
    }

    Write-Host "Počet souborů:    $($Files.Count)"
    Write-Host "Nejmenší soubor:  $min"
    Write-Host "Největší soubor:  $max"
}

if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
    Write-Host "Adresář '$Path' neexistuje." -ForegroundColor Red
    exit 1
}

$current = Get-Item -LiteralPath $Path -Force
$message = ''

# Hlavní smyčka programu
while ($true) {
    Clear-Host
    Write-Host "Aktuální cesta: $($current.FullName)" -ForegroundColor Cyan
    Write-Host ''

    $dirs = @()
    try {
        # Skryté položky se nezobrazují (pro jejich zahrnutí přidejte -Force)
        $items = @(Get-ChildItem -LiteralPath $current.FullName -ErrorAction Stop)
        $files = @($items | Where-Object { -not $_.PSIsContainer })
        $dirs  = @($items | Where-Object { $_.PSIsContainer } | Sort-Object Name)

        Show-FileInfo -Files $files

        Write-Host ''
        Write-Host 'Podadresáře:'
        if ($dirs.Count -eq 0) {
            Write-Host '  (žádné)'
        }
        for ($i = 0; $i -lt $dirs.Count; $i++) {
            Write-Host ('{0,4}. {1}' -f ($i + 1), $dirs[$i].Name)
        }
    }
    catch {
        # Např. chybějící přístupová práva
        Write-Host "Obsah adresáře nelze načíst: $($_.Exception.Message)" -ForegroundColor Red
    }

    Write-Host ''
    if ($message) {
        Write-Host $message -ForegroundColor Yellow
        $message = ''
    }

    $choice = "$(Read-Host 'Číslo = vstoupit, U = o úroveň výš, Q = konec')".Trim()
    $number = 0

    if ($choice -eq 'Q') {
        break
    }
    elseif ($choice -eq 'U') {
        if ($current.Parent) {
            $current = $current.Parent
        }
        else {
            $message = 'Jste v kořenovém adresáři, výš už to nejde.'
        }
    }
    elseif ([int]::TryParse($choice, [ref]$number) -and $number -ge 1 -and $number -le $dirs.Count) {
        $current = $dirs[$number - 1]
    }
    else {
        $message = "Neplatná volba: '$choice'"
    }
}
