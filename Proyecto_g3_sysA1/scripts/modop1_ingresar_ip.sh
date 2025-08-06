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
    echo "No se pudo instalar dialog"
    exit 1
  fi
fi

# Rutas base
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="$(dirname "$SCRIPT_DIR")"
TMP_DIR="$BASE_DIR/tmp"
mkdir -p "$TMP_DIR"

. "$SCRIPT_DIR/funciones_comunes.sh"
verificar_componentes

# Interfaz
if [ "$interfaz" = "dialog" ]; then
  ip=$(dialog --stdout --inputbox "Ingrese la dirección IP (ej: 192.168.1.10):" 8 50) || exit
  mask=$(dialog --stdout --inputbox "Ingrese la máscara (ej: 255.255.255.0 o /24):" 8 50) || exit
else
  clear
  echo "MODO AVANZADO – INGRESO MANUAL DE IP"
  printf "Ingrese la dirección IP: "
  read ip
  printf "Ingrese la máscara o CIDR: "
  read mask
fi

# Validar IP
echo "$ip" | grep -Eq '^([0-9]{1,3}\.){3}[0-9]{1,3}$' || {
  echo "IP inválida"
  exit 1
}

# Convertir CIDR a decimal si es necesario
if echo "$mask" | grep -Eq '^/[0-9]{1,2}$'; then
  bits="${mask#/}"
  result=""
  for i in 1 2 3 4; do
    if [ "$bits" -ge 8 ]; then
      octeto=255
      bits=$((bits - 8))
    elif [ "$bits" -gt 0 ]; then
      pow=$((8 - bits))
      val=1
      while [ "$pow" -gt 0 ]; do
        val=$((val * 2))
        pow=$((pow - 1))
      done
      octeto=$((256 - val))
      bits=0
    else
      octeto=0
    fi
    result="${result}${octeto}"
    [ "$i" -lt 4 ] && result="${result}."
  done
  mask="$result"
fi

# Validar máscara
echo "$mask" | grep -Eq '^([0-9]{1,3}\.){3}[0-9]{1,3}$' || {
  echo "Máscara inválida"
  exit 1
}

# Cálculos
IFS=. read -r i1 i2 i3 i4 <<EOF
$ip
EOF
IFS=. read -r m1 m2 m3 m4 <<EOF
$mask
EOF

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

wc1=$((255 - m1)); wc2=$((255 - m2)); wc3=$((255 - m3)); wc4=$((255 - m4))
wildcard="$wc1.$wc2.$wc3.$wc4"

# Clase
if [ "$i1" -ge 1 ] && [ "$i1" -le 126 ]; then clase="A"
elif [ "$i1" -ge 128 ] && [ "$i1" -le 191 ]; then clase="B"
elif [ "$i1" -ge 192 ] && [ "$i1" -le 223 ]; then clase="C"
elif [ "$i1" -ge 224 ] && [ "$i1" -le 239 ]; then clase="D (Multicast)"
else clase="E (Experimental)"
fi

# Tipo de IP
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

# Mostrar resultados
mensaje="IP ingresada        : $ip
Máscara ingresada   : $mask
Clase de IP         : $clase
Tipo de IP          : $tipo
Bits de red         : $bits_red
Bits de host        : $bits_host
Wildcard Mask       : $wildcard
IP (binario)        : $ip_bin
Máscara (binario)   : $mask_bin"

if [ "$interfaz" = "dialog" ]; then
  dialog --title "ANÁLISIS INICIAL - MODO AVANZADO" --msgbox "$mensaje" 20 70
else
  echo "$mensaje"
  read -p "Presiona ENTER para continuar..."
fi

# Guardar
echo "$ip" > "$TMP_DIR/ip_entrada.txt"
echo "$mask" > "$TMP_DIR/mascara_entrada.txt"
