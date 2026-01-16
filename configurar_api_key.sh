#!/bin/bash
# Script para configurar la API Key de Google Maps

echo "  Configuración de Google Maps API Key"
echo "========================================"
echo ""

read -p "Ingresa tu Google Maps API Key: " API_KEY

if [ -z "$API_KEY" ]; then
    echo " No se ingresó ninguna API Key"
    exit 1
fi

# Actualizar directions_service.dart
DIRECTIONS_FILE="lib/services/directions_service.dart"
if [ -f "$DIRECTIONS_FILE" ]; then
    sed -i "s/TU_API_KEY_AQUI/$API_KEY/g" "$DIRECTIONS_FILE"
    echo " API Key actualizada en $DIRECTIONS_FILE"
else
    echo " No se encontró $DIRECTIONS_FILE"
fi

# Actualizar AndroidManifest.xml
ANDROID_MANIFEST="android/app/src/main/AndroidManifest.xml"
if [ -f "$ANDROID_MANIFEST" ]; then
    # Buscar si ya existe la configuración
    if grep -q "com.google.android.geo.API_KEY" "$ANDROID_MANIFEST"; then
        sed -i "s/android:value=\".*\"/android:value=\"$API_KEY\"/g" "$ANDROID_MANIFEST"
        echo " API Key actualizada en AndroidManifest.xml"
    else
        echo "  Debes agregar manualmente la API Key en AndroidManifest.xml"
    fi
fi

echo ""
echo " Configuración completada!"
echo " Ahora puedes ejecutar: flutter run"
