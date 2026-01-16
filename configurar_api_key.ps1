# Script PowerShell para configurar la API Key de Google Maps


$API_KEY = Read-Host "Ingresa tu Google Maps API Key"

if ([string]::IsNullOrWhiteSpace($API_KEY)) {
    Write-Host " No se ingresó ninguna API Key" -ForegroundColor Red
    exit 1
}

# Actualizar directions_service.dart
$DIRECTIONS_FILE = "lib\services\directions_service.dart"
if (Test-Path $DIRECTIONS_FILE) {
    $content = Get-Content $DIRECTIONS_FILE -Raw
    $content = $content -replace "TU_API_KEY_AQUI", $API_KEY
    Set-Content $DIRECTIONS_FILE -Value $content
    Write-Host " API Key actualizada en $DIRECTIONS_FILE" -ForegroundColor Green
} else {
    Write-Host " No se encontró $DIRECTIONS_FILE" -ForegroundColor Red
}

# Actualizar AndroidManifest.xml
$ANDROID_MANIFEST = "android\app\src\main\AndroidManifest.xml"
if (Test-Path $ANDROID_MANIFEST) {
    $content = Get-Content $ANDROID_MANIFEST -Raw
    if ($content -match "com.google.android.geo.API_KEY") {
        $content = $content -replace 'android:value="[^"]*"', "android:value=`"$API_KEY`""
        Set-Content $ANDROID_MANIFEST -Value $content
        Write-Host " API Key actualizada en AndroidManifest.xml" -ForegroundColor Green
    } else {
        Write-Host "  Debes agregar manualmente la API Key en AndroidManifest.xml" -ForegroundColor Yellow
    }
}

Write-Host ""
Write-Host " Configuración completada!" -ForegroundColor Green
Write-Host " Ahora puedes ejecutar: flutter run" -ForegroundColor Cyan
