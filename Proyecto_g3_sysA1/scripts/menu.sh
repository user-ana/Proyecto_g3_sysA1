#!/bin/sh

# Detectar sistema y verificar 'dialog'
SO=$(uname)
interfaz="dialog"

if ! [ -x "$(command -v dialog)" ]; then
  echo "El programa 'dialog' no está instalado. Intentando instalar..."
  case "$SO" in
    Linux)
      if [ "$(id -u)" -ne 0 ]; then
        echo "❌ Se requieren permisos de sudo para instalar en Linux."
        exit 1
      fi
      sudo apt update && sudo apt install dialog -y
      ;;
    FreeBSD)
      if [ "$(id -u)" -ne 0 ]; then
        echo "❌ Se requieren permisos root para instalar con pkg."
        exit 1
      fi
      pkg install dialog -y
      ;;
    *)
      echo "Sistema no compatible."
      exit 1
      ;;
  esac
fi

# Rutas base
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="$(dirname "$SCRIPT_DIR")"
LOG_DIR="$BASE_DIR/logs"
TMP_DIR="$BASE_DIR/tmp"
RESULTADOS_DIR="$BASE_DIR/resultados"
EXPORT_DIR="$BASE_DIR/exportaciones"

mkdir -p "$LOG_DIR" "$TMP_DIR" "$RESULTADOS_DIR" "$EXPORT_DIR"

# Cargar funciones comunes
. "$SCRIPT_DIR/funciones_comunes.sh"
verificar_componentes

# Menú principal
while true; do
  opcion=$(dialog --stdout --title "CALCULADORA G3 PRO - MENÚ PRINCIPAL" \
    --menu "Seleccione una opción:" 18 60 7 \
    "1" "MODO BÁSICO" \
    "2" "MODO AVANZADO" \
    "3" "INTEGRANTES" \
    "4" "INSTRUCCIONES" \
    "5" "SALIR" \
    "6" "VER ARCHIVOS EXPORTADOS" \
    "7" "EXPORTAR PROYECTO COMO ZIP")

  case "$opcion" in
    1)
      sh "$SCRIPT_DIR/mod_basico.sh"
      ;;
    2)
      sh "$SCRIPT_DIR/mod_avanzado.sh"
      ;;
    3)
      dialog --title "INTEGRANTES DEL GRUPO 3" --msgbox "Integrantes:

- Ana Leticia Montes
- Dennis Landero
- Sonia Zúñiga
- Eduardo Irías
- Néstor Alcocer
- Elvis Martínez

SISTEMAS ABIERTOS 1 - UTH" 15 50
      ;;
    4)
      dialog --title "INSTRUCCIONES DE USO - CALCULADORA G3 PRO" --msgbox "
Este sistema permite realizar análisis de redes IP utilizando shell scripting.

1. MODO BÁSICO
   - Ingresar IP y máscara
   - Calcular red, broadcast, rango y exportar resultados

2. MODO AVANZADO
   - Ingreso manual o selección de IP/máscara
   - Exportación técnica detallada

5. SALIR
   - Finaliza el sistema
" 20 60
      ;;
    5)
      dialog --title "SALIR" --msgbox "Gracias por usar la Calculadora G3 PRO." 6 50
      clear
      exit 0
      ;;
    6)
      if [ -f "$TMP_DIR/usuario_actual.txt" ]; then
        usuario=$(cat "$TMP_DIR/usuario_actual.txt")
      else
        usuario=$(whoami)
      fi

      archivos=$(ls "$RESULTADOS_DIR"/*.txt 2>/dev/null)

      if [ -z "$archivos" ]; then
        dialog --msgbox "No se encontraron archivos exportados." 6 50
      else
        opciones=""
        for file in $archivos; do
          nombre=$(basename "$file")
          opciones="$opciones $nombre ''"
        done

        archivo_seleccionado=$(eval dialog --stdout --title \"ARCHIVOS EXPORTADOS\" \
          --menu \"Seleccione un archivo para ver:\" 15 60 6 $opciones)

        if [ -n "$archivo_seleccionado" ]; then
          dialog --title "$archivo_seleccionado" \
            --textbox "$RESULTADOS_DIR/$archivo_seleccionado" 20 70

          dialog --yesno "¿Desea eliminar el archivo '$archivo_seleccionado'?" 7 60
          respuesta=$?

          if [ "$respuesta" -eq 0 ]; then
            rm "$RESULTADOS_DIR/$archivo_seleccionado"
            dialog --msgbox "Archivo eliminado correctamente." 6 50
            echo "[$(date '+%Y-%m-%d %H:%M:%S')] El usuario '$usuario' eliminó: $archivo_seleccionado" >> "$LOG_DIR/acciones.txt"
          fi
        fi
      fi
      ;;
    7)
      componentes=$(dialog --stdout --checklist "¿Qué deseas incluir en el ZIP?" 18 60 6 \
        "todo" "Exportar todo el proyecto" off \
        "scripts" "Archivos del sistema" on \
        "logs" "Registros del sistema" off \
        "resultados" "Análisis exportados" off)

      if [ -z "$componentes" ]; then
        dialog --msgbox "No se seleccionó ninguna carpeta." 6 50
      else
        fecha=$(date +'%Y%m%d_%H%M')
        archivo_zip="$EXPORT_DIR/proyecto_g3_sysA1_custom_$fecha.zip"

        cd "$BASE_DIR"
        if echo "$componentes" | grep -q "todo"; then
          cd "$HOME"
          zip -r "$archivo_zip" Proyecto_g3_sysA1 > /dev/null 2>&1
        else
          for carpeta in $componentes; do
            carpeta=$(echo "$carpeta" | tr -d '"')
            zip -r "$archivo_zip" "$carpeta" > /dev/null 2>&1
          done
        fi
        dialog --msgbox "Proyecto exportado en:\n$archivo_zip" 8 60
        cd - > /dev/null
      fi
      ;;
    *)
      break
      ;;
  esac
done
