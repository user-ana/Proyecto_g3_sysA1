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
LOG_DIR="$BASE_DIR/logs"
mkdir -p "$TMP_DIR" "$LOG_DIR"

. "$SCRIPT_DIR/funciones_comunes.sh"
verificar_componentes

# Validar existencia de archivos
if [ ! -f "$TMP_DIR/ip_entrada.txt" ] || [ ! -f "$TMP_DIR/mascara_entrada.txt" ]; then
  if [ "$interfaz" = "dialog" ]; then
    dialog --msgbox "No se ha ingresado una IP o máscara. Usa las opciones 1 y 3 antes de continuar." 8 50
  else
    echo "Falta IP o máscara. Usa opciones 1 y 3 antes."
  fi
  exit 1
fi

# Leer IP y máscara
ip=$(cat "$TMP_DIR/ip_entrada.txt")
mask=$(cat "$TMP_DIR/mascara_entrada.txt")

# Separar octetos
IFS=. read -r i1 i2 i3 i4 <<EOF
$ip
EOF
IFS=. read -r m1 m2 m3 m4 <<EOF
$mask
EOF

# Cálculos binarios
ip_bin=$(printf "%08d.%08d.%08d.%08d" \
  "$(echo "obase=2; $i1" | bc)" \
  "$(echo "obase=2; $i2" | bc)" \
  "$(echo "obase=2; $i3" | bc)" \
  "$(echo "obase=2; $i4" | bc)")

mask_bin=$(printf "%08d.%08d.%08d.%08d" \
  "$(echo "obase=2; $m1" | bc)" \
  "$(echo "obase=2; $m2" | bc)" \
  "$(echo "obase=2; $m3" | bc)" \
  "$(echo "obase=2; $m4" | bc)")

# Wildcard
wc1=$((255 - m1))
wc2=$((255 - m2))
wc3=$((255 - m3))
wc4=$((255 - m4))
wildcard="$wc1.$wc2.$wc3.$wc4"

# Clase
if [ "$i1" -ge 1 ] && [ "$i1" -le 126 ]; then
  clase="A"
elif [ "$i1" -ge 128 ] && [ "$i1" -le 191 ]; then
  clase="B"
elif [ "$i1" -ge 192 ] && [ "$i1" -le 223 ]; then
  clase="C"
elif [ "$i1" -ge 224 ] && [ "$i1" -le 239 ]; then
  clase="D (Multicast)"
else
  clase="E (Experimental)"
fi

# Tipo
tipo="Pública"
if [ "$i1" = "10" ] || ([ "$i1" = "172" ] && [ "$i2" -ge 16 ] && [ "$i2" -le 31 ]) || ([ "$i1" = "192" ] && [ "$i2" = "168" ]); then
  tipo="Privada"
fi

# Bits
bits_red=0
for oct in $m1 $m2 $m3 $m4; do
  while [ "$oct" -gt 0 ]; do
    bits_red=$((bits_red + (oct % 2)))
    oct=$((oct / 2))
  done
done
bits_host=$((32 - bits_red))

# Red y broadcast
r1=$((i1 & m1)); r2=$((i2 & m2)); r3=$((i3 & m3)); r4=$((i4 & m4))
b1=$((r1 | (255 - m1))); b2=$((r2 | (255 - m2))); b3=$((r3 | (255 - m3))); b4=$((r4 | (255 - m4)))
red="$r1.$r2.$r3.$r4"
broadcast="$b1.$b2.$b3.$b4"
hmin="$r1.$r2.$r3.$((r4 + 1))"
hmax="$b1.$b2.$b3.$((b4 - 1))"

if [ "$bits_host" -ge 2 ]; then
  hosts=$(( (1 << bits_host) - 2 ))
else
  hosts=0
fi

# Mostrar resultados
mensaje="ANÁLISIS COMPLETO:

IP ingresada        : $ip
Máscara ingresada   : $mask
Clase               : $clase
Tipo de IP          : $tipo
Bits de red         : $bits_red
Bits de host        : $bits_host
Wildcard mask       : $wildcard

Dirección de red    : $red
Broadcast           : $broadcast
Primer host válido  : $hmin
Último host válido  : $hmax
Hosts disponibles   : $hosts

IP en binario       : $ip_bin
Máscara en binario  : $mask_bin"

if [ "$interfaz" = "dialog" ]; then
  dialog --title "ANÁLISIS COMPLETO" --msgbox "$mensaje" 20 70
else
  echo "$mensaje"
  read -p "Presiona ENTER para continuar..."
fi

exit 0
