<# :
@echo off
REM ============================================================================
REM SECCION 0: INICIALIZADOR BATCH + VBSCRIPT (OCULTA LA CONSOLA NEGRA)
REM ============================================================================
REM Este archivo es un script hibrido (Batch + PowerShell):
REM 1. Al hacer doble clic, Windows ejecuta esta parte como archivo .bat.
REM 2. Guarda la carpeta donde esta ubicado el .bat (%~dp0) y su propia ruta (%~f0).
REM 3. Crea un pequeno script VBScript temporal en %TEMP% que lanza PowerShell
REM    de forma oculta (-WindowStyle Hidden) leyendo el contenido de este mismo
REM    archivo y ejecutandolo como codigo PowerShell.
REM 4. El VBScript se autoelimina al iniciar PowerShell y el .bat termina (exit /b),
REM    evitando que quede una ventana negra de CMD abierta en segundo plano.
set "LAUNCHER_DIR=%~dp0"
set "LAUNCHER_SELF=%~f0"
set "VBS_TMP=%TEMP%\basalt_launch_%RANDOM%.vbs"
> "%VBS_TMP%" echo Set sh = CreateObject("WScript.Shell")
>> "%VBS_TMP%" echo Set fso = CreateObject("Scripting.FileSystemObject")
>> "%VBS_TMP%" echo cmd = "powershell.exe -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -Command ""& { $ErrorActionPreference='Stop'; Invoke-Expression ([System.IO.File]::ReadAllText($env:LAUNCHER_SELF, [System.Text.Encoding]::UTF8)) }"""
>> "%VBS_TMP%" echo sh.Run cmd, 0, False
>> "%VBS_TMP%" echo On Error Resume Next
>> "%VBS_TMP%" echo fso.DeleteFile WScript.ScriptFullName, True
wscript.exe //nologo "%VBS_TMP%"
exit /b
#>

# ============================================================================
# SECCION 1: CARGA DE LIBRERIAS GRAFICAS Y CONFIGURACION GLOBAL
# ============================================================================
# Se cargan Windows Forms y System.Drawing para dibujar la ventana, botones,
# cuadros de texto y listas desplegables nativas de Windows.
Add-Type -AssemblyName System.Windows.Forms
Add-Type -AssemblyName System.Drawing
[System.Windows.Forms.Application]::EnableVisualStyles()

# Detener el script ante errores criticos y usar formato numerico invariante
# (punto decimal en lugar de coma, indispensable para parametros de consola).
$ErrorActionPreference = "Stop"
$Inv = [System.Globalization.CultureInfo]::InvariantCulture

# Bandera para evitar que se sobrescriba el .INI mientras se cargan los datos
# iniciales o se aplican perfiles rapidos.
$Script:IsLoading = $true

# Opciones disponibles en el desplegable de contexto maximo.
$CustomOptionLabel = "Especificar..."
$CtxItems = @(
    "8192 (8K)",
    "16384 (16K)",
    "32768 (32K)",
    "65536 (64K)",
    "131072 (128K)",
    "262144 (256K)",
    $CustomOptionLabel
)

# ============================================================================
# SECCION 2: RUTAS BASE Y VALORES POR DEFECTO (PORTABLE / SIN RUTAS FIJAS)
# ============================================================================
# Obtiene la carpeta exacta donde esta guardado este .bat para mantener el
# archivo Basalt_Launcher.ini siempre junto al lanzador.
$BaseDir = $env:LAUNCHER_DIR
if ([string]::IsNullOrWhiteSpace($BaseDir)) { $BaseDir = (Get-Location).Path }
$BaseDir = $BaseDir.TrimEnd('\')

$IniPath = [System.IO.Path]::Combine($BaseDir, "Basalt_Launcher.ini")

# Ambas funciones devuelven vacio por defecto para que el lanzador sea 100%
# portable y no dependa de carpetas o discos locales al compartirlo.
function Find-DefaultExe {
    return ""
}

function Find-DefaultModel {
    return ""
}

# ============================================================================
# SECCION 3: CONSTRUCCION DE LA VENTANA PRINCIPAL Y ESTILOS VISUALES
# ============================================================================
$form = New-Object System.Windows.Forms.Form
$form.Text = "Basalt Launcher GUI 1.2"
$form.Size = New-Object System.Drawing.Size(700, 665)
$form.StartPosition = "CenterScreen"
$form.FormBorderStyle = "FixedDialog"
$form.MaximizeBox = $false
$form.BackColor = [System.Drawing.Color]::FromArgb(26, 28, 32)
$form.ForeColor = [System.Drawing.Color]::White
$form.Font = New-Object System.Drawing.Font("Segoe UI", 9.5)

# Paleta de colores oscuros para botones, cajas de texto y boton principal.
$panelColor = [System.Drawing.Color]::FromArgb(38, 41, 47)
$inputColor = [System.Drawing.Color]::FromArgb(48, 52, 60)
$accentColor = [System.Drawing.Color]::FromArgb(0, 122, 204)

# Funciones auxiliares para crear etiquetas y dar estilo uniforme a los controles.
function New-Lbl($text, $x, $y, $w = 180) {
    $l = New-Object System.Windows.Forms.Label
    $l.Text = $text
    $l.Location = New-Object System.Drawing.Point($x, $y)
    $l.Size = New-Object System.Drawing.Size($w, 22)
    return $l
}

function Style-Input($ctrl) {
    $ctrl.BackColor = $inputColor
    $ctrl.ForeColor = [System.Drawing.Color]::White
    if ($ctrl -is [System.Windows.Forms.TextBox] -or $ctrl -is [System.Windows.Forms.NumericUpDown]) {
        $ctrl.BorderStyle = "FixedSingle"
    }
}

# ============================================================================
# SECCION 4: CONTROLES DE RUTAS (EJECUTABLE Y MODELO) Y BOTONES DE PERFIL
# ============================================================================
# --- 4.1 Ruta del Ejecutable (basalt.exe) ---
$form.Controls.Add((New-Lbl "Ejecutable Basalt (basalt.exe):" 20 14 240))

$txtExe = New-Object System.Windows.Forms.TextBox
$txtExe.Location = New-Object System.Drawing.Point(20, 36)
$txtExe.Size = New-Object System.Drawing.Size(545, 25)
$txtExe.Text = Find-DefaultExe
Style-Input $txtExe
$form.Controls.Add($txtExe)

$btnBrowseExe = New-Object System.Windows.Forms.Button
$btnBrowseExe.Text = "Examinar..."
$btnBrowseExe.Location = New-Object System.Drawing.Point(573, 35)
$btnBrowseExe.Size = New-Object System.Drawing.Size(92, 27)
$btnBrowseExe.FlatStyle = "Flat"
$btnBrowseExe.BackColor = $panelColor
$form.Controls.Add($btnBrowseExe)

# --- 4.2 Ruta del Modelo (.basalt) ---
$form.Controls.Add((New-Lbl "Ruta del modelo (.basalt):" 20 68 240))

$txtModel = New-Object System.Windows.Forms.TextBox
$txtModel.Location = New-Object System.Drawing.Point(20, 90)
$txtModel.Size = New-Object System.Drawing.Size(545, 25)
$txtModel.Text = Find-DefaultModel
Style-Input $txtModel
$form.Controls.Add($txtModel)

$btnBrowseModel = New-Object System.Windows.Forms.Button
$btnBrowseModel.Text = "Examinar..."
$btnBrowseModel.Location = New-Object System.Drawing.Point(573, 89)
$btnBrowseModel.Size = New-Object System.Drawing.Size(92, 27)
$btnBrowseModel.FlatStyle = "Flat"
$btnBrowseModel.BackColor = $panelColor
$form.Controls.Add($btnBrowseModel)

# --- 4.3 Botones de Perfiles Rapidos y Guardado Manual ---
$btnPresetQuality = New-Object System.Windows.Forms.Button
$btnPresetQuality.Text = "Preset: Maxima Calidad"
$btnPresetQuality.Location = New-Object System.Drawing.Point(20, 126)
$btnPresetQuality.Size = New-Object System.Drawing.Size(175, 28)
$btnPresetQuality.FlatStyle = "Flat"
$btnPresetQuality.BackColor = $panelColor
$form.Controls.Add($btnPresetQuality)

$btnPresetOfficial = New-Object System.Windows.Forms.Button
$btnPresetOfficial.Text = "Preset: Ficha Oficial"
$btnPresetOfficial.Location = New-Object System.Drawing.Point(205, 126)
$btnPresetOfficial.Size = New-Object System.Drawing.Size(175, 28)
$btnPresetOfficial.FlatStyle = "Flat"
$btnPresetOfficial.BackColor = $panelColor
$form.Controls.Add($btnPresetOfficial)

$btnSaveIni = New-Object System.Windows.Forms.Button
$btnSaveIni.Text = "Guardar .INI"
$btnSaveIni.Location = New-Object System.Drawing.Point(545, 126)
$btnSaveIni.Size = New-Object System.Drawing.Size(120, 28)
$btnSaveIni.FlatStyle = "Flat"
$btnSaveIni.BackColor = $panelColor
$form.Controls.Add($btnSaveIni)

# ============================================================================
# SECCION 5: PARAMETROS DEL SERVIDOR (COLUMNA IZQUIERDA Y COLUMNA DERECHA)
# ============================================================================
# --- 5.1 Columna Izquierda: Contexto, Cache KV, Razonamiento, Vision y Puerto ---
$y = 168
$form.Controls.Add((New-Lbl "Contexto maximo:" 20 $y 165))
$cmbCtx = New-Object System.Windows.Forms.ComboBox
$cmbCtx.Location = New-Object System.Drawing.Point(190, ($y - 2))
$cmbCtx.Size = New-Object System.Drawing.Size(135, 25)
$cmbCtx.DropDownStyle = "DropDownList"
$cmbCtx.Items.AddRange($CtxItems)
$cmbCtx.SelectedItem = "65536 (64K)"
Style-Input $cmbCtx
$form.Controls.Add($cmbCtx)

# Caja oculta que aparece solo cuando se elige "Especificar..." en Contexto maximo.
$txtCustomCtx = New-Object System.Windows.Forms.TextBox
$txtCustomCtx.Location = New-Object System.Drawing.Point(280, ($y - 2))
$txtCustomCtx.Size = New-Object System.Drawing.Size(60, 25)
$txtCustomCtx.Text = "98304"
$txtCustomCtx.Visible = $false
Style-Input $txtCustomCtx
$form.Controls.Add($txtCustomCtx)

$y += 36
$form.Controls.Add((New-Lbl "Cuantizacion cache KV:" 20 $y 165))
$cmbKv = New-Object System.Windows.Forms.ComboBox
$cmbKv.Location = New-Object System.Drawing.Point(190, ($y - 2))
$cmbKv.Size = New-Object System.Drawing.Size(135, 25)
$cmbKv.DropDownStyle = "DropDownList"
$cmbKv.Items.AddRange(@("Nativo (16-bit)", "int8"))
$cmbKv.SelectedIndex = 0
Style-Input $cmbKv
$form.Controls.Add($cmbKv)

$y += 36
$form.Controls.Add((New-Lbl "Esfuerzo razonamiento:" 20 $y 165))
$cmbEffort = New-Object System.Windows.Forms.ComboBox
$cmbEffort.Location = New-Object System.Drawing.Point(190, ($y - 2))
$cmbEffort.Size = New-Object System.Drawing.Size(135, 25)
$cmbEffort.DropDownStyle = "DropDownList"
$cmbEffort.Items.AddRange(@("none", "low", "medium", "high", "xhigh", "max"))
$cmbEffort.SelectedItem = "max"
Style-Input $cmbEffort
$form.Controls.Add($cmbEffort)

$y += 36
$form.Controls.Add((New-Lbl "Tope pensamiento (0=off):" 20 $y 165))
$numBudget = New-Object System.Windows.Forms.NumericUpDown
$numBudget.Location = New-Object System.Drawing.Point(190, ($y - 2))
$numBudget.Size = New-Object System.Drawing.Size(135, 25)
$numBudget.Maximum = 1048576
$numBudget.Increment = 1024
$numBudget.Value = 0
Style-Input $numBudget
$form.Controls.Add($numBudget)

$y += 36
$form.Controls.Add((New-Lbl "Vision (imagenes):" 20 $y 165))
$cmbVision = New-Object System.Windows.Forms.ComboBox
$cmbVision.Location = New-Object System.Drawing.Point(190, ($y - 2))
$cmbVision.Size = New-Object System.Drawing.Size(135, 25)
$cmbVision.DropDownStyle = "DropDownList"
$cmbVision.Items.AddRange(@("off", "dynamic", "cpu", "0"))
$cmbVision.SelectedItem = "off"
Style-Input $cmbVision
$form.Controls.Add($cmbVision)

$y += 36
$form.Controls.Add((New-Lbl "Puerto local:" 20 $y 165))
$numPort = New-Object System.Windows.Forms.NumericUpDown
$numPort.Location = New-Object System.Drawing.Point(190, ($y - 2))
$numPort.Size = New-Object System.Drawing.Size(135, 25)
$numPort.Minimum = 1024
$numPort.Maximum = 65535
$numPort.Value = 8080
Style-Input $numPort
$form.Controls.Add($numPort)

# --- 5.2 Columna Derecha: Muestreo (Sampling) y Opciones de Red/Tokens ---
$y = 168
$form.Controls.Add((New-Lbl "Temperatura (respuesta):" 355 $y 175))
$numTemp = New-Object System.Windows.Forms.NumericUpDown
$numTemp.Location = New-Object System.Drawing.Point(535, ($y - 2))
$numTemp.Size = New-Object System.Drawing.Size(130, 25)
$numTemp.DecimalPlaces = 2
$numTemp.Increment = 0.05
$numTemp.Maximum = 2.0
$numTemp.Value = 0.60
Style-Input $numTemp
$form.Controls.Add($numTemp)

$y += 36
$form.Controls.Add((New-Lbl "Temperatura (pensamiento):" 355 $y 175))
$numThinkTemp = New-Object System.Windows.Forms.NumericUpDown
$numThinkTemp.Location = New-Object System.Drawing.Point(535, ($y - 2))
$numThinkTemp.Size = New-Object System.Drawing.Size(130, 25)
$numThinkTemp.DecimalPlaces = 2
$numThinkTemp.Increment = 0.05
$numThinkTemp.Maximum = 2.0
$numThinkTemp.Value = 0.60
Style-Input $numThinkTemp
$form.Controls.Add($numThinkTemp)

$y += 36
$form.Controls.Add((New-Lbl "Top-P:" 355 $y 175))
$numTopP = New-Object System.Windows.Forms.NumericUpDown
$numTopP.Location = New-Object System.Drawing.Point(535, ($y - 2))
$numTopP.Size = New-Object System.Drawing.Size(130, 25)
$numTopP.DecimalPlaces = 2
$numTopP.Increment = 0.05
$numTopP.Minimum = 0.05
$numTopP.Maximum = 1.00
$numTopP.Value = 0.90
Style-Input $numTopP
$form.Controls.Add($numTopP)

$y += 36
$form.Controls.Add((New-Lbl "Top-K:" 355 $y 175))
$numTopK = New-Object System.Windows.Forms.NumericUpDown
$numTopK.Location = New-Object System.Drawing.Point(535, ($y - 2))
$numTopK.Size = New-Object System.Drawing.Size(130, 25)
$numTopK.Maximum = 200
$numTopK.Value = 20
Style-Input $numTopK
$form.Controls.Add($numTopK)

$y += 36
$chkFit = New-Object System.Windows.Forms.CheckBox
$chkFit.Text = "Ajustar max_tokens (--fit-max-tokens)"
$chkFit.Location = New-Object System.Drawing.Point(355, $y)
$chkFit.Size = New-Object System.Drawing.Size(310, 24)
$chkFit.Checked = $true
$form.Controls.Add($chkFit)

$y += 32
$chkLan = New-Object System.Windows.Forms.CheckBox
$chkLan.Text = "Exponer en red local (--host 0.0.0.0)"
$chkLan.Location = New-Object System.Drawing.Point(355, $y)
$chkLan.Size = New-Object System.Drawing.Size(310, 24)
$chkLan.Checked = $false
$form.Controls.Add($chkLan)

$y += 32
$chkPleIo = New-Object System.Windows.Forms.CheckBox
$chkPleIo.Text = "PLE I/O en RAM (--ple-io ram)"
$chkPleIo.Location = New-Object System.Drawing.Point(355, $y)
$chkPleIo.Size = New-Object System.Drawing.Size(310, 24)
$chkPleIo.Checked = $true
$form.Controls.Add($chkPleIo)

# ============================================================================
# SECCION 6: VISTA PREVIA DEL COMANDO Y BOTONES DE ACCION
# ============================================================================
$form.Controls.Add((New-Lbl "Comando generado:" 20 392 220))
$txtCmd = New-Object System.Windows.Forms.TextBox
$txtCmd.Location = New-Object System.Drawing.Point(20, 415)
$txtCmd.Size = New-Object System.Drawing.Size(645, 115)
$txtCmd.Multiline = $true
$txtCmd.ReadOnly = $true
$txtCmd.ScrollBars = "Vertical"
$txtCmd.Font = New-Object System.Drawing.Font("Consolas", 9.5)
Style-Input $txtCmd
$form.Controls.Add($txtCmd)

$btnCopy = New-Object System.Windows.Forms.Button
$btnCopy.Text = "Copiar Comando"
$btnCopy.Location = New-Object System.Drawing.Point(20, 550)
$btnCopy.Size = New-Object System.Drawing.Size(150, 46)
$btnCopy.FlatStyle = "Flat"
$btnCopy.BackColor = $panelColor
$form.Controls.Add($btnCopy)

$btnLaunch = New-Object System.Windows.Forms.Button
$btnLaunch.Text = "INICIAR SERVIDOR BASALT"
$btnLaunch.Location = New-Object System.Drawing.Point(185, 550)
$btnLaunch.Size = New-Object System.Drawing.Size(480, 46)
$btnLaunch.FlatStyle = "Flat"
$btnLaunch.BackColor = $accentColor
$btnLaunch.Font = New-Object System.Drawing.Font("Segoe UI", 10.5, [System.Drawing.FontStyle]::Bold)
$form.Controls.Add($btnLaunch)

# ============================================================================
# SECCION 7: LOGICA DE PARSEO DE CONTEXTO (SOPORTA NUMEROS EXACTOS, 'K' Y 'M')
# ============================================================================
# Convierte textos como "65536 (64K)", "96K" o "1M" a su numero exacto de tokens
# en base binaria (1K = 1024, 1M = 1048576). Si recibe un numero puro, lo limpia.
function Parse-ContextTokens([string]$rawText) {
    $t = $rawText.Trim()
    if ($t -eq "") { return "" }
    if ($t -match "^(\d+)\s*\(\d+\s*[kKmM]\)$") {
        return $Matches[1]
    }
    if ($t -match "^(?i)(\d+(?:[.,]\d+)?)\s*([km])$") {
        $numStr = $Matches[1] -replace ",", "."
        $unit = $Matches[2].ToLowerInvariant()
        $num = [double]::Parse($numStr, $Inv)
        $mult = if ($unit -eq "m") { 1048576.0 } else { 1024.0 }
        return ([int64][Math]::Round($num * $mult)).ToString($Inv)
    }
    $digitsOnly = ($t -replace "[^0-9]", "")
    return $digitsOnly
}

# Busca si una cantidad de tokens coincide con alguno de los valores predefinidos.
function Find-MatchingPresetItem([string]$tokens) {
    if ($tokens -eq "") { return $null }
    foreach ($item in $CtxItems) {
        if ($item -eq $CustomOptionLabel) { continue }
        if ((Parse-ContextTokens $item) -eq $tokens) {
            return $item
        }
    }
    return $null
}

# Muestra u oculta el cuadro de texto personalizado al seleccionar "Especificar...".
function Sync-CustomCtxVisibility {
    $isCustom = ($cmbCtx.SelectedItem -eq $CustomOptionLabel)
    $txtCustomCtx.Visible = $isCustom
    if ($isCustom) {
        $cmbCtx.Size = New-Object System.Drawing.Size(85, 25)
    } else {
        $cmbCtx.Size = New-Object System.Drawing.Size(135, 25)
    }
}

# Devuelve el valor numerico final de contexto activo en la interfaz.
function Get-EffectiveContextValue {
    if ($cmbCtx.SelectedItem -eq $CustomOptionLabel) {
        return (Parse-ContextTokens $txtCustomCtx.Text)
    }
    return (Parse-ContextTokens ([string]$cmbCtx.SelectedItem))
}

# ============================================================================
# SECCION 8: PERSISTENCIA EN ARCHIVO .INI (GUARDAR Y CARGAR CONFIGURACION)
# ============================================================================
function Get-IniTargetPath {
    return [System.IO.Path]::GetFullPath($IniPath)
}

# Guarda todos los parametros actuales de la ventana en Basalt_Launcher.ini.
function Save-Ini {
    $target = Get-IniTargetPath
    $isCustom = ($cmbCtx.SelectedItem -eq $CustomOptionLabel)
    $customClean = Parse-ContextTokens $txtCustomCtx.Text
    $lines = @(
        "[BasaltLauncher]",
        ("exe={0}" -f $txtExe.Text.Trim()),
        ("model={0}" -f $txtModel.Text.Trim()),
        ("context={0}" -f (Get-EffectiveContextValue)),
        ("context_custom_enabled={0}" -f ([int]$isCustom)),
        ("context_custom_value={0}" -f $customClean),
        ("kv={0}" -f $cmbKv.SelectedItem),
        ("reasoning_effort={0}" -f $cmbEffort.SelectedItem),
        ("reasoning_budget={0}" -f ([int]$numBudget.Value)),
        ("temperature={0}" -f $numTemp.Value.ToString("0.##", $Inv)),
        ("thinking_temperature={0}" -f $numThinkTemp.Value.ToString("0.##", $Inv)),
        ("top_p={0}" -f $numTopP.Value.ToString("0.##", $Inv)),
        ("top_k={0}" -f ([int]$numTopK.Value)),
        ("vision={0}" -f $cmbVision.SelectedItem),
        ("port={0}" -f ([int]$numPort.Value)),
        ("fit_max_tokens={0}" -f ([int]$chkFit.Checked)),
        ("lan_host={0}" -f ([int]$chkLan.Checked)),
        ("ple_io_ram={0}" -f ([int]$chkPleIo.Checked))
    )
    $lines | Set-Content -LiteralPath $target -Encoding UTF8
    return $target
}

# Lee Basalt_Launcher.ini si existe y restaura todos los controles de la interfaz.
function Load-Ini {
    $target = Get-IniTargetPath
    if (-not (Test-Path -LiteralPath $target)) { return }
    $map = @{}
    foreach ($rawLine in (Get-Content -LiteralPath $target -Encoding UTF8)) {
        $line = $rawLine.Trim()
        if ($line -eq "" -or $line.StartsWith(";") -or $line.StartsWith("#") -or $line.StartsWith("[")) { continue }
        $idx = $line.IndexOf("=")
        if ($idx -gt 0) {
            $k = $line.Substring(0, $idx).Trim().ToLowerInvariant()
            $v = $line.Substring($idx + 1).Trim()
            $map[$k] = $v
        }
    }

    if ($map.ContainsKey("exe")) { $txtExe.Text = $map["exe"] }
    if ($map.ContainsKey("model")) { $txtModel.Text = $map["model"] }

    $customEnabled = $false
    if ($map.ContainsKey("context_custom_enabled")) {
        $customEnabled = ($map["context_custom_enabled"] -eq "1" -or $map["context_custom_enabled"].ToLowerInvariant() -eq "true")
    }
    if ($map.ContainsKey("context_custom_value") -and $map["context_custom_value"] -ne "") {
        $cleanCustom = Parse-ContextTokens $map["context_custom_value"]
        if ($cleanCustom -ne "") { $txtCustomCtx.Text = $cleanCustom }
    }

    if ($customEnabled) {
        $cmbCtx.SelectedItem = $CustomOptionLabel
    } elseif ($map.ContainsKey("context") -and $map["context"] -ne "") {
        $tokens = Parse-ContextTokens $map["context"]
        $matched = Find-MatchingPresetItem $tokens
        if ($null -ne $matched) {
            $cmbCtx.SelectedItem = $matched
        } elseif ($tokens -ne "") {
            $txtCustomCtx.Text = $tokens
            $cmbCtx.SelectedItem = $CustomOptionLabel
        }
    }
    Sync-CustomCtxVisibility

    if ($map.ContainsKey("kv")) {
        if ($map["kv"] -eq "int8") { $cmbKv.SelectedItem = "int8" } else { $cmbKv.SelectedIndex = 0 }
    }
    if ($map.ContainsKey("reasoning_effort") -and $cmbEffort.Items.Contains($map["reasoning_effort"])) {
        $cmbEffort.SelectedItem = $map["reasoning_effort"]
    }
    if ($map.ContainsKey("reasoning_budget")) {
        $val = 0; if ([int]::TryParse($map["reasoning_budget"], [ref]$val)) { $numBudget.Value = [Math]::Max(0, [Math]::Min(1048576, $val)) }
    }
    if ($map.ContainsKey("temperature")) {
        $d = 0.6; if ([decimal]::TryParse($map["temperature"], [System.Globalization.NumberStyles]::Any, $Inv, [ref]$d)) { $numTemp.Value = [Math]::Max(0d, [Math]::Min(2d, $d)) }
    }
    if ($map.ContainsKey("thinking_temperature")) {
        $d = 0.6; if ([decimal]::TryParse($map["thinking_temperature"], [System.Globalization.NumberStyles]::Any, $Inv, [ref]$d)) { $numThinkTemp.Value = [Math]::Max(0d, [Math]::Min(2d, $d)) }
    }
    if ($map.ContainsKey("top_p")) {
        $d = 0.9; if ([decimal]::TryParse($map["top_p"], [System.Globalization.NumberStyles]::Any, $Inv, [ref]$d)) { $numTopP.Value = [Math]::Max(0.05d, [Math]::Min(1d, $d)) }
    }
    if ($map.ContainsKey("top_k")) {
        $val = 20; if ([int]::TryParse($map["top_k"], [ref]$val)) { $numTopK.Value = [Math]::Max(0, [Math]::Min(200, $val)) }
    }
    if ($map.ContainsKey("vision") -and $cmbVision.Items.Contains($map["vision"])) {
        $cmbVision.SelectedItem = $map["vision"]
    }
    if ($map.ContainsKey("port")) {
        $val = 8080; if ([int]::TryParse($map["port"], [ref]$val)) { $numPort.Value = [Math]::Max(1024, [Math]::Min(65535, $val)) }
    }
    if ($map.ContainsKey("fit_max_tokens")) {
        $chkFit.Checked = ($map["fit_max_tokens"] -eq "1" -or $map["fit_max_tokens"].ToLowerInvariant() -eq "true")
    }
    if ($map.ContainsKey("lan_host")) {
        $chkLan.Checked = ($map["lan_host"] -eq "1" -or $map["lan_host"].ToLowerInvariant() -eq "true")
    }
    if ($map.ContainsKey("ple_io_ram")) {
        $chkPleIo.Checked = ($map["ple_io_ram"] -eq "1" -or $map["ple_io_ram"].ToLowerInvariant() -eq "true")
    }
}

# ============================================================================
# SECCION 9: CONSTRUCCION DEL COMANDO DE CONSOLA Y SINCRONIZACION EN VIVO
# ============================================================================
# Ensambla la linea de comando exacta para PowerShell usando los valores actuales.
function Build-CommandText {
    $exePart = $txtExe.Text.Trim()
    if ($exePart -eq "") { $exePart = "basalt.exe" }
    if ($exePart -match "\s") { $exeQuoted = "& `"$exePart`"" } else { $exeQuoted = "& $exePart" }

    $args = @("serve")
    $mPath = $txtModel.Text.Trim()
    if ($mPath -ne "") {
        $args += "--model"
        $args += "`"$mPath`""
    }
    $ctxVal = Get-EffectiveContextValue
    if ($ctxVal -ne "") {
        $args += "--max-context"
        $args += $ctxVal
    }
    if ($cmbKv.SelectedItem -eq "int8") {
        $args += "--kv"
        $args += "int8"
    }
    if ($chkPleIo.Checked) {
        $args += "--ple-io"
        $args += "ram"
    }
    $args += "--reasoning-effort"
    $args += $cmbEffort.SelectedItem
    if ([int]$numBudget.Value -gt 0) {
        $args += "--reasoning-budget-tokens"
        $args += ([int]$numBudget.Value).ToString()
    }
    $args += "--temperature"
    $args += $numTemp.Value.ToString("0.##", $Inv)
    $args += "--thinking-temperature"
    $args += $numThinkTemp.Value.ToString("0.##", $Inv)
    $args += "--top-p"
    $args += $numTopP.Value.ToString("0.##", $Inv)
    $args += "--top-k"
    $args += ([int]$numTopK.Value).ToString()
    if ($cmbVision.SelectedItem -ne "off") {
        $args += "--vision"
        $args += $cmbVision.SelectedItem
    }
    if ([int]$numPort.Value -ne 8080) {
        $args += "--port"
        $args += ([int]$numPort.Value).ToString()
    }
    if ($chkLan.Checked) {
        $args += "--host"
        $args += "0.0.0.0"
    }
    if ($chkFit.Checked) {
        $args += "--fit-max-tokens"
    }

    return ($exeQuoted + " " + ($args -join " "))
}

# Se ejecuta cada vez que cambia cualquier campo: actualiza la vista previa,
# reinicia el texto del boton "Copiar Comando" y guarda automaticamente el .INI.
function On-SettingChanged {
    Sync-CustomCtxVisibility
    $txtCmd.Text = Build-CommandText
    $btnCopy.Text = "Copiar Comando"
    if (-not $Script:IsLoading) {
        Save-Ini | Out-Null
    }
}

# ============================================================================
# SECCION 10: EVENTOS DE BOTONES, EXPLORADORES DE ARCHIVOS Y LANZAMIENTO
# ============================================================================
# --- 10.1 Explorador de archivo para basalt.exe ---
$btnBrowseExe.Add_Click({
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Filter = "Ejecutable Basalt (*.exe)|*.exe|Todos los archivos (*.*)|*.*"
    if (-not [string]::IsNullOrWhiteSpace($txtExe.Text) -and (Test-Path -LiteralPath $txtExe.Text)) {
        $parentExe = Split-Path -Parent $txtExe.Text
        if (-not [string]::IsNullOrWhiteSpace($parentExe)) { $dlg.InitialDirectory = $parentExe }
    } elseif (-not [string]::IsNullOrWhiteSpace($BaseDir) -and (Test-Path -LiteralPath $BaseDir)) {
        $dlg.InitialDirectory = $BaseDir
    }
    if ($dlg.ShowDialog() -eq "OK") {
        $txtExe.Text = $dlg.FileName
        On-SettingChanged
    }
})

# --- 10.2 Explorador de archivo para el modelo (.basalt) ---
$btnBrowseModel.Add_Click({
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Filter = "Modelos Basalt (*.basalt)|*.basalt|Todos los archivos (*.*)|*.*"
    if (-not [string]::IsNullOrWhiteSpace($txtModel.Text) -and (Test-Path -LiteralPath $txtModel.Text)) {
        $parentModel = Split-Path -Parent $txtModel.Text
        if (-not [string]::IsNullOrWhiteSpace($parentModel)) { $dlg.InitialDirectory = $parentModel }
    } elseif (-not [string]::IsNullOrWhiteSpace($BaseDir) -and (Test-Path -LiteralPath $BaseDir)) {
        $dlg.InitialDirectory = $BaseDir
    }
    if ($dlg.ShowDialog() -eq "OK") {
        $txtModel.Text = $dlg.FileName
        On-SettingChanged
    }
})

# --- 10.3 Perfil: Maxima Calidad (KV 16-bit nativo, esfuerzo max, temp 0.6) ---
$btnPresetQuality.Add_Click({
    $Script:IsLoading = $true
    $cmbCtx.SelectedItem = "65536 (64K)"
    $cmbKv.SelectedIndex = 0
    $cmbEffort.SelectedItem = "max"
    $numBudget.Value = 0
    $numTemp.Value = 0.60
    $numThinkTemp.Value = 0.60
    $numTopP.Value = 0.90
    $numTopK.Value = 20
    $chkFit.Checked = $true
    $Script:IsLoading = $false
    On-SettingChanged
})

# --- 10.4 Perfil: Ficha Oficial (KV int8, esfuerzo xhigh, temp 1.0, top-p 0.95) ---
$btnPresetOfficial.Add_Click({
    $Script:IsLoading = $true
    $cmbCtx.SelectedItem = "65536 (64K)"
    $cmbKv.SelectedIndex = 1
    $cmbEffort.SelectedItem = "xhigh"
    $numBudget.Value = 0
    $numTemp.Value = 1.00
    $numThinkTemp.Value = 1.00
    $numTopP.Value = 0.95
    $numTopK.Value = 20
    $chkFit.Checked = $true
    $Script:IsLoading = $false
    On-SettingChanged
})

# --- 10.5 Guardado manual del .INI con aviso visual ---
$btnSaveIni.Add_Click({
    $savedFile = Save-Ini
    [System.Windows.Forms.MessageBox]::Show("Configuracion guardada en:`n$savedFile", "Guardado", "OK", "Information") | Out-Null
})

# --- 10.6 Vinculacion de eventos de cambio en todos los controles ---
foreach ($c in @($txtExe, $txtModel, $txtCustomCtx)) { $c.Add_TextChanged({ On-SettingChanged }) }
foreach ($c in @($cmbCtx, $cmbKv, $cmbEffort, $cmbVision)) { $c.Add_SelectedIndexChanged({ On-SettingChanged }) }
foreach ($c in @($numBudget, $numTemp, $numThinkTemp, $numTopP, $numTopK, $numPort)) { $c.Add_ValueChanged({ On-SettingChanged }) }
foreach ($c in @($chkFit, $chkLan, $chkPleIo)) { $c.Add_CheckedChanged({ On-SettingChanged }) }

# --- 10.7 Copiar comando al portapapeles ---
$btnCopy.Add_Click({
    [System.Windows.Forms.Clipboard]::SetText($txtCmd.Text)
    $btnCopy.Text = "Copiado!"
})

# --- 10.8 Validar ejecutable y modelo antes de arrancar el servidor Basalt ---
$btnLaunch.Add_Click({
    Save-Ini | Out-Null
    $exePath = $txtExe.Text.Trim()
    if ([string]::IsNullOrWhiteSpace($exePath) -or -not (Test-Path -LiteralPath $exePath)) {
        [System.Windows.Forms.MessageBox]::Show("No existe el ejecutable:`n$exePath", "Error de ruta", "OK", "Error") | Out-Null
        return
    }
    $modelPath = $txtModel.Text.Trim()
    if ([string]::IsNullOrWhiteSpace($modelPath) -or -not (Test-Path -LiteralPath $modelPath)) {
        [System.Windows.Forms.MessageBox]::Show("No existe el archivo de modelo (.basalt):`n$modelPath", "Error de modelo", "OK", "Error") | Out-Null
        return
    }
    $workDir = Split-Path -Parent $exePath
    if ([string]::IsNullOrWhiteSpace($workDir)) { $workDir = $BaseDir }
    $cmdToRun = Build-CommandText
    Start-Process -FilePath "powershell.exe" -WorkingDirectory $workDir -ArgumentList @("-NoExit", "-Command", $cmdToRun)
})

# ============================================================================
# SECCION 11: ARRANQUE DE LA INTERFAZ Y GUARDADO AL CERRAR
# ============================================================================
$form.Add_FormClosing({ Save-Ini | Out-Null })
Load-Ini
Sync-CustomCtxVisibility
$Script:IsLoading = $false
$txtCmd.Text = Build-CommandText
Save-Ini | Out-Null
[void]$form.ShowDialog()