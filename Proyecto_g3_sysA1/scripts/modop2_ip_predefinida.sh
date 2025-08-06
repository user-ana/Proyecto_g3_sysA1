#!/bin/sh

SO=$(uname)
interfaz="dialog"

# Verificar si dialog está instalado
if ! [ -x "$(command -v dialog)" ]; then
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
        echo "Se requieren permisos root para instalar con pkg en FreeBSD."
        exit 1
      fi
      pkg install dialog -y
      ;;
    Darwin)
      echo "Instálalo con: brew install dialog"
      exit 1
      ;;
    *)
      echo "Sistema no compatible"
      exit 1
      ;;
  esac

  if ! [ -x "$(command -v dialog)" ]; then
    echo "No se pudo instalar dialog correctamente."
    exit 1
  fi
fi

# Rutas base
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="$(dirname "$SCRIPT_DIR")"
SCRIPT_DIR="$BASE_DIR/scripts"
TMP_DIR="$BASE_DIR/tmp"
mkdir -p "$TMP_DIR"

. "$SCRIPT_DIR/funciones_comunes.sh"
verificar_componentes

# Función: obtener IP por nombre
get_ip_by_nombre() {
  case "$1" in
    "Clase A") echo "10.0.0.1" ;;
    "Clase B") echo "172.16.0.1" ;;
    "Clase C") echo "192.168.1.1" ;;
    "Pública") echo "8.8.8.8" ;;
    "Loopback") echo "127.0.0.1" ;;
    *) echo "" ;;
  esac
}

# Mostrar menú
if [ "$interfaz" = "dialog" ]; then
  seleccion=$(dialog --stdout --title "SELECCIONAR IP PREDEFINIDA" \
    --menu "Elija una IP predefinida:" 15 60 6 \
    "Clase A" "10.0.0.1" \
    "Clase B" "172.16.0.1" \
    "Clase C" "192.168.1.1" \
    "Pública" "8.8.8.8" \
    "Loopback" "127.0.0.1")
else
  echo "Seleccione una IP:"
  echo "1) Clase A → 10.0.0.1"
  echo "2) Clase B → 172.16.0.1"
  echo "3) Clase C → 192.168.1.1"
  echo "4) Pública → 8.8.8.8"
  echo "5) Loopback → 127.0.0.1"
  printf "Ingrese el número correspondiente: "
  read opcion
  case "$opcion" in
    1) seleccion="Clase A" ;;
    2) seleccion="Clase B" ;;
    3) seleccion="Clase C" ;;
    4) seleccion="Pública" ;;
    5) seleccion="Loopback" ;;
    *) seleccion="" ;;
  esac
fi

# Si hay selección válida
if [ -n "$seleccion" ]; then
  ip_seleccionada=$(get_ip_by_nombre "$seleccion")
  echo "$ip_seleccionada" > "$TMP_DIR/ip_entrada.txt"

  if [ "$interfaz" = "dialog" ]; then
    dialog --msgbox "IP seleccionada: $ip_seleccionada\n\nSe ha guardado correctamente para el análisis." 7 50
  else
    echo "IP seleccionada: $ip_seleccionada"
    read -p "Presiona ENTER para continuar..."
  fi
else
  if [ "$interfaz" = "dialog" ]; then
    dialog --msgbox "No se seleccionó ninguna IP válida." 6 40
  else
    echo "No se seleccionó ninguna IP válida."
  fi
fi
