#!/bin/sh
SO=$(uname)
interfaz="dialog"

# Verificar si dialog está instalado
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
      echo "💡 En macOS, puedes instalar dialog con: brew install dialog"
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

# ➤ Ruta base
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="$(dirname "$SCRIPT_DIR")"
TMP_DIR="$BASE_DIR/tmp"
mkdir -p "$TMP_DIR"

# ➤ Cargar funciones y verificar componentes
. "$BASE_DIR/scripts/funciones_comunes.sh"
verificar_componentes

# ➤ Detectar usuario
usuario=$(whoami)
echo "$usuario" > "$TMP_DIR/usuario_actual.txt"

# ➤ Mostrar al usuario
if [ "$interfaz" = "dialog" ]; then
  dialog --title "ACCESO" --msgbox "Usuario detectado: $usuario

Presiona OK para continuar..." 8 50
else
  clear
  echo "Usuario detectado: $usuario"
  printf "Presiona ENTER para continuar..."
  read _
fi

clear

# ➤ Ir a la bienvenida
sh "$BASE_DIR/scripts/bienvenida.sh"
