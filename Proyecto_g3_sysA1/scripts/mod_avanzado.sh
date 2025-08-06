#!/bin/sh

# Detectar sistema
SO=$(uname)
interfaz="dialog"

# Validar que dialog esté instalado
if ! command -v dialog >/dev/null 2>&1; then
  echo "El programa 'dialog' no está instalado. Intentando instalar..."
  case "$SO" in
    Linux)
      if [ "$(id -u)" -ne 0 ]; then
        echo "Se requieren permisos de sudo para instalar en Linux."
        exit 1
      fi
      sudo apt update && sudo apt install dialog -y
      ;;
    FreeBSD)
      if [ "$(id -u)" -ne 0 ]; then
        echo "Se requieren permisos root para instalar en FreeBSD."
        exit 1
      fi
      pkg install dialog -y
      ;;
    *)
      echo "Sistema no compatible con instalación automática."
      exit 1
      ;;
  esac
fi

# Rutas base
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="$(dirname "$SCRIPT_DIR")"
TMP_DIR="$BASE_DIR/tmp"
LOG_DIR="$BASE_DIR/logs"
mkdir -p "$TMP_DIR" "$LOG_DIR"

# Cargar funciones
. "$SCRIPT_DIR/funciones_comunes.sh"
verificar_componentes

# Leer usuario actual
if [ -f "$TMP_DIR/usuario_actual.txt" ]; then
  usuario=$(cat "$TMP_DIR/usuario_actual.txt")
else
  usuario=$(whoami)
fi

# Validar acceso root
if [ "$(id -u)" -ne 0 ]; then
  dialog --title "ACCESO RESTRINGIDO" --msgbox "Esta función es para usuarios root. Intenta verificar tu identidad." 8 60
  dialog --insecure --passwordbox "Ingresa la contraseña del sistema:" 8 50 2> "$TMP_DIR/pass.tmp"
  password=$(cat "$TMP_DIR/pass.tmp")
  rm -f "$TMP_DIR/pass.tmp"

  if [ "$SO" = "FreeBSD" ]; then
    # Validar si expect está instalado
    if ! command -v expect >/dev/null 2>&1; then
      dialog --title "Instalando expect" --msgbox "El programa 'expect' no está instalado. Se intentará instalarlo automáticamente." 8 60
      if [ "$(id -u)" -ne 0 ]; then
        dialog --msgbox "No tienes permisos para instalar expect. Aborta." 6 50
        exit 1
      fi
      pkg install -y expect
    fi

    # Validar contraseña con expect
    expect -c "
      spawn su -m root -c \"echo acceso\"
      expect \"Password:\"
      send \"$password\r\"
      expect eof
    " > /dev/null 2>&1

  else
    echo "$password" | sudo -S true > /dev/null 2>&1
  fi

  if [ $? -ne 0 ]; then
    dialog --msgbox "Acceso denegado. No se pudo validar tu identidad." 6 50
    exit 1
  fi
fi

# Registrar en log
echo "[$(date '+%Y-%m-%d %H:%M:%S')] $usuario ingresó al MODO AVANZADO" >> "$LOG_DIR/acciones.txt"

# Mostrar menú avanzado
while true; do
  opcion=$(dialog --stdout --title "MODO AVANZADO - CALCULADORA G3 PRO" \
    --menu "Seleccione una opción:" 16 60 6 \
    "1" "Ingresar IP manualmente" \
    "2" "Seleccionar IP predefinida" \
    "3" "Seleccionar máscara" \
    "4" "Ver análisis completo" \
    "5" "Exportar resultados" \
    "6" "Salir")

  case "$opcion" in
    1) sh "$SCRIPT_DIR/modop1_ingresar_ip.sh" ;;
    2) sh "$SCRIPT_DIR/modop2_ip_predefinida.sh" ;;
    3) sh "$SCRIPT_DIR/modop3_mascara.sh" ;;
    4) sh "$SCRIPT_DIR/modop4_analisis.sh" ;;
    5) sh "$SCRIPT_DIR/modop5_exportar.sh" ;;
    6) clear; break ;;
    *) break ;;
  esac
done

clear
