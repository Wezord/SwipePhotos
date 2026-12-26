<#
Prépare l'envoi sur Google Play, sous Windows. N'envoie ni la clé, ni le mot de
passe, ni l'application. La compilation peut télécharger des outils.
Marche à suivre : securite/envoyer-sur-google-play.md

  google-play.ps1 cle      -Dossier <dossier privé>   crée la clé et la déclare, une seule fois
  google-play.ps1 compiler [-Outils <dossier>]        fabrique et contrôle le fichier à envoyer
#>
param(
    [Parameter(Mandatory, Position = 0)][ValidateSet('cle', 'compiler')][string]$Action,
    [string]$Dossier,
    [string]$Outils
)
$ErrorActionPreference = 'Stop'
$depot = Split-Path $PSScriptRoot
$application = Join-Path $depot 'application'
$declaration = Join-Path $application 'android\key.properties'

function Stop-Ici([string]$Message) {
    Write-Host "ARRÊT : $Message" -ForegroundColor Red
    exit 1
}

function Get-Keytool {
    if ($env:JAVA_HOME) {
        $chemin = Join-Path $env:JAVA_HOME 'bin\keytool.exe'
        if (Test-Path -LiteralPath $chemin) { return $chemin }
    }
    $trouve = Get-Command keytool -ErrorAction SilentlyContinue
    if (-not $trouve) { Stop-Ici 'keytool est introuvable. Installez Java 21 (Temurin).' }
    $trouve.Source
}

function Read-Secret([string]$Question) {
    $saisie = Read-Host $Question -AsSecureString
    (New-Object System.Net.NetworkCredential('', $saisie)).Password
}

function New-Cle {
    if (-not $Dossier) { Stop-Ici 'Ajoutez -Dossier suivi du dossier privé où ranger la clé.' }
    if (Test-Path -LiteralPath $declaration) {
        Stop-Ici "Une clé est déjà déclarée dans $declaration. Rien n'a été changé."
    }
    # « "D:\dossier\" » arrive avec un guillemet en trop.
    $Dossier = $Dossier.TrimEnd('"', ' ')
    $prive = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Dossier)
    # Un dossier parent contenant .git : la clé pourrait finir en public.
    for ($d = $prive; $d; $d = Split-Path $d) {
        if (Test-Path -LiteralPath (Join-Path $d '.git')) {
            Stop-Ici 'Ce dossier est dans un dépôt Git. Choisissez-en un autre.'
        }
    }
    $fichier = Join-Path $prive 'publication.jks'
    if (Test-Path -LiteralPath $fichier) { Stop-Ici "$fichier existe déjà. Rien n'a été changé." }

    $secret = Read-Secret 'Mot de passe de la clé (12 caractères ou plus : lettres sans accent, chiffres, . _ -)'
    if ($secret -cnotmatch '^[A-Za-z0-9._-]{12,}$') { Stop-Ici 'Ce mot de passe ne convient pas. Rien n''a été créé.' }
    if ($secret -cne (Read-Secret 'Le même mot de passe')) { Stop-Ici 'Les deux sont différents. Rien n''a été créé.' }

    New-Item -ItemType Directory -Force -Path $prive | Out-Null
    $keytool = Get-Keytool
    # Par une variable d'environnement : un mot de passe dans la commande
    # serait visible des autres programmes.
    $env:SWIPE_CLE = $secret
    try {
        & $keytool -genkeypair -keystore $fichier -alias publication -keyalg RSA -keysize 4096 `
            -validity 10000 -dname 'CN=Swipe Photo' -storepass:env SWIPE_CLE -keypass:env SWIPE_CLE
        if ($LASTEXITCODE -ne 0) { Stop-Ici 'La clé n''a pas pu être créée.' }
    }
    finally { Remove-Item Env:SWIPE_CLE }

    # Ce format n'accepte ni « \ » ni accents écrits tels quels.
    $chemin = -join ($fichier.Replace('\', '/').ToCharArray() |
        ForEach-Object { if ([int]$_ -gt 126) { '\u{0:x4}' -f [int]$_ } else { $_ } })
    Set-Content -LiteralPath $declaration -Encoding ascii -Value @(
        "storeFile=$chemin", "storePassword=$secret", 'keyAlias=publication', "keyPassword=$secret")
    Write-Host "Clé créée : $fichier" -ForegroundColor Green
    Write-Host 'Maintenant : copiez ce fichier à deux autres endroits, et le mot de passe dans un gestionnaire.'
    Write-Host 'Ne les envoyez à personne, même pas à un agent.'
}

function Read-Entree($Archive, [string]$Nom) {
    $entree = $Archive.GetEntry($Nom)
    if (-not $entree) { Stop-Ici "$Nom manque dans le fichier compilé." }
    $flux = $entree.Open()
    $memoire = New-Object System.IO.MemoryStream
    try { $flux.CopyTo($memoire) } finally { $flux.Dispose() }
    # Un caractère par octet, pour y chercher du texte.
    [System.Text.Encoding]::GetEncoding(28591).GetString($memoire.ToArray())
}

function Test-Fichier([string]$Fichier) {
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $archive = [System.IO.Compression.ZipFile]::OpenRead($Fichier)
    try { $manifeste = Read-Entree $archive 'base/manifest/AndroidManifest.xml' }
    finally { $archive.Dispose() }

    # Toute demande compte, pas seulement celles d'Android : une bibliothèque de
    # publicité ou d'achat a les siennes. Le nom suit l'élément qui la demande.
    $demandees = @([regex]::Matches($manifeste, '(?s)uses-permission(?:(?!uses-permission).){0,250}?\x12\x04name\x1a.([\w.]+)') |
        ForEach-Object { $_.Groups[1].Value } | Sort-Object -Unique)
    $attendues = @('READ_EXTERNAL_STORAGE', 'READ_MEDIA_IMAGES', 'READ_MEDIA_VIDEO', 'READ_MEDIA_VISUAL_USER_SELECTED', 'INTERNET',
        'ACCESS_NETWORK_STATE' |
        ForEach-Object { "android.permission.$_" }) +
        'io.github.wezord.photolege.DYNAMIC_RECEIVER_NOT_EXPORTED_PERMISSION'
    $ecart = Compare-Object $attendues $demandees
    if ($ecart) { Stop-Ici "autorisations inattendues ou manquantes : $($ecart.InputObject)" }
    Write-Host 'OK : photos, vidéos et réseau pour l''annonce, sans identifiant publicitaire'

    # Dans ce format, chaque nom est suivi de sa valeur en texte.
    $cible = [regex]::Match($manifeste, 'targetSdkVersion\x1a\x02(\d\d)').Groups[1].Value
    if ($cible -ne '36') { Stop-Ici "Android visé : « $cible » au lieu de 36." }
    Write-Host 'OK : vise Android 16 (API 36)'
    if ($manifeste -match 'debuggable\x1a\x04true') { Stop-Ici 'version de débogage.' }
    if ($manifeste -notmatch 'allowBackup\x1a\x05false') { Stop-Ici 'sauvegarde automatique permise.' }
    Write-Host 'OK : pas de sauvegarde automatique'

    $certificat = & (Get-Keytool) '-J-Duser.language=en' -printcert -jarfile $Fichier | Out-String
    if ($certificat -notmatch 'Owner: CN=' -or $certificat -match 'CN=Android Debug') {
        Stop-Ici 'le fichier n''est pas signé avec la clé de publication.'
    }
    Write-Host 'OK : signé avec la clé de publication'
}

function New-Fichier {
    # Flutter envoie sinon des statistiques d'usage à Google.
    $env:FLUTTER_SUPPRESS_ANALYTICS = $env:DART_SUPPRESS_ANALYTICS = 'true'
    if ($Outils) {
        $env:ANDROID_HOME = $env:ANDROID_SDK_ROOT = Join-Path $Outils 'sdk'
        $env:ANDROID_USER_HOME = Join-Path $Outils 'android-user'
        $env:GRADLE_USER_HOME = Join-Path $Outils 'gradle'
        $env:PUB_CACHE = Join-Path $Outils 'pub-cache'
        $env:Path = (Join-Path $Outils 'flutter\bin') + ';' + $env:Path
    }
    if (-not (Get-Command flutter -ErrorAction SilentlyContinue)) {
        Stop-Ici 'Flutter est introuvable. Ajoutez -Outils suivi du dossier qui le contient.'
    }
    if (-not (Test-Path -LiteralPath $declaration)) {
        Stop-Ici 'Aucune clé déclarée. Commencez par « google-play.ps1 cle ».'
    }
    $fichier = Join-Path $application 'build\app\outputs\bundle\release\app-release.aab'
    # Un ancien fichier ne doit pas passer pour le nouveau.
    if (Test-Path -LiteralPath $fichier) { Remove-Item -LiteralPath $fichier }
    Push-Location $application
    try { & flutter build appbundle --release }
    finally { Pop-Location }
    if ($LASTEXITCODE -ne 0 -or -not (Test-Path -LiteralPath $fichier)) { Stop-Ici 'La compilation a échoué : voir au-dessus.' }
    Test-Fichier $fichier
    $version = (Select-String -LiteralPath (Join-Path $application 'pubspec.yaml') -Pattern '^version: (.+)$').Matches[0].Groups[1].Value
    Write-Host "`nVersion $version prête à envoyer sur Google Play :" -ForegroundColor Green
    Write-Host $fichier
}

if ($Action -eq 'cle') { New-Cle } else { New-Fichier }
