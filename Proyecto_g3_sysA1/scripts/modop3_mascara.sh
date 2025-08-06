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
        echo "Se requieren permisos root para usar 'pkg install' en FreeBSD."
        exit 1
      fi
      pkg install dialog -y
      ;;
    Darwin)
      echo "Instálalo con: brew install dialog"
      exit 1
      ;;
    *)
      echo "Sistema no compatible con instalación automática."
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

# Máscaras predefinidas
CIDRS="/8 /16 /24 /26 /30"

get_mask_decimal() {
  case "$1" in
    /8)  echo "255.0.0.0" ;;
    /16) echo "255.255.0.0" ;;
    /24) echo "255.255.255.0" ;;
    /26) echo "255.255.255.192" ;;
    /30) echo "255.255.255.252" ;;
    *) echo "" ;;
  esac
}

# Mostrar menú
if [ "$interfaz" = "dialog" ]; then
  opciones=""
  for cidr in $CIDRS; do
    opciones="$opciones $cidr \"$(get_mask_decimal $cidr)\""
  done

  seleccion=$(eval dialog --stdout --title \"SELECCIONAR MÁSCARA\" \
    --menu \"Elija una máscara de subred:\" 15 60 6 $opciones)
else
  echo "Seleccione una máscara:"
  i=1
  for cidr in $CIDRS; do
    echo "$i) $cidr → $(get_mask_decimal $cidr)"
    eval "opcion$i=\"$cidr\""
    i=$((i + 1))
  done

  printf "Ingrese el número correspondiente: "
  read sel
  eval seleccion=\$opcion$sel
fi

# Si hay selección
if [ -n "$seleccion" ]; then
  mask_seleccionada=$(get_mask_decimal "$seleccion")
  echo "$mask_seleccionada" > "$TMP_DIR/mascara_entrada.txt"

  if [ "$interfaz" = "dialog" ]; then
    dialog --msgbox "Máscara seleccionada: $mask_seleccionada ($seleccion)\n\nSe ha guardado correctamente." 7 50
  else
    echo "Máscara seleccionada: $mask_seleccionada ($seleccion)"
    read -p "Presiona ENTER para continuar..."
  fi
else
  if [ "$interfaz" = "dialog" ]; then
    dialog --msgbox "No se seleccionó ninguna máscara." 6 40
  else
    echo "No se seleccionó ninguna máscara."
  fi
fi
