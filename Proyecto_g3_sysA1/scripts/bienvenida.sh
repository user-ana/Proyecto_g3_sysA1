#!/bin/sh

# ➤ Detectar sistema y validar dialog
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
      echo "🔧 Instalando 'dialog' con apt..."
      sudo apt update && sudo apt install dialog -y
      ;;
    FreeBSD)
      if [ "$(id -u)" -ne 0 ]; then
        echo "❌ Se requieren permisos root para usar 'pkg install' en FreeBSD."
        exit 1
      fi
      echo "🔧 Instalando 'dialog' con pkg..."
      pkg install dialog -y
      ;;
    Darwin)
      echo "💡 En macOS puedes instalarlo con: brew install dialog"
      exit 1
      ;;
    *)
      echo "❌ Sistema no compatible con instalación automática."
      exit 1
      ;;
  esac

  if ! [ -x "$(command -v dialog)" ]; then
    echo "❌ No se pudo instalar 'dialog' correctamente."
    exit 1
  fi
fi

# ➤ Ruta base del proyecto
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="$(dirname "$SCRIPT_DIR")"
LOG_DIR="$BASE_DIR/logs"
TMP_DIR="$BASE_DIR/tmp"
mkdir -p "$LOG_DIR"

# ➤ Cargar funciones comunes
. "$SCRIPT_DIR/funciones_comunes.sh"

# ➤ Leer usuario actual
if [ -f "$TMP_DIR/usuario_actual.txt" ]; then
  usuario=$(cat "$TMP_DIR/usuario_actual.txt")
else
  usuario=$(whoami)
fi

# ➤ Detectar sistema operativo y distribución
case "$SO" in
  Linux)
    sistema="Linux"
    if [ -f /etc/os-release ]; then
      distro=$(grep '^PRETTY_NAME=' /etc/os-release | cut -d= -f2 | tr -d '"')
    else
      distro="Desconocida"
    fi
    ;;
  Darwin)
    sistema="Unix (macOS)"
    distro="macOS"
    ;;
  FreeBSD)
    sistema="Unix (FreeBSD)"
    distro="FreeBSD"
    ;;
  *)
    sistema="Desconocido"
    distro="N/A"
    ;;
esac

# ➤ Verificar permisos
if [ "$(id -u)" -eq 0 ]; then
  permisos="Root (Permiso total)"
else
  permisos="Limitado (sin privilegios)"
fi

# ➤ Guardar log
{
  echo "INICIO DE SESIÓN - $(date)"
  echo "Usuario         : $usuario"
  echo "Sistema         : $sistema"
  echo "Distribución    : $distro"
  echo "Permisos        : $permisos"
  echo "Shell           : $SHELL"
  echo "-------------------------------------------"
  echo ""
} >> "$LOG_DIR/estado.log"

# ➤ Mostrar mensaje al usuario
dialog --title "BIENVENIDA - CALCULADORA G3 PRO" --msgbox "Sesión iniciada correctamente.

Usuario         : $usuario
Sistema         : $sistema
Distribución    : $distro
Permisos        : $permisos
Shell           : $SHELL

Esta información ha sido registrada en logs/estado.log." 14 60

clear

# ➤ Ir al menú principal
sh "$SCRIPT_DIR/menu.sh"
