#!/bin/sh

SO=$(uname)
interfaz="dialog"

# Verificar si dialog está instalado (si aplica)
if ! [ -x "$(command -v dialog)" ]; then
  echo "dialog no está instalado. Intentando instalar..."
  case "$SO" in
    Linux)
      if [ "$(id -u)" -ne 0 ]; then
        echo "Se requieren permisos sudo."
        exit 1
      fi
      sudo apt update && sudo apt install dialog -y
      ;;
    FreeBSD)
      if [ "$(id -u)" -ne 0 ]; then
        echo "Se requieren permisos root."
        exit 1
      fi
      pkg install dialog -y
      ;;
    Darwin)
      echo "En macOS puedes instalar dialog con: brew install dialog"
      exit 1
      ;;
    *)
      echo "Sistema no compatible"
      exit 1
      ;;
  esac

  if ! [ -x "$(command -v dialog)" ]; then
    echo "No se pudo instalar dialog."
    exit 1
  fi
fi

# Rutas base
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="$(dirname "$SCRIPT_DIR")"
SCRIPT_DIR="$BASE_DIR/scripts"
LOG_DIR="$BASE_DIR/logs"
RESULTADOS_DIR="$BASE_DIR/resultados"
mkdir -p "$LOG_DIR" "$RESULTADOS_DIR"

. "$SCRIPT_DIR/funciones_comunes.sh"
verificar_componentes

# Función para convertir CIDR a máscara decimal
cidr_a_mascara() {
  bits=$1
  result=""
  for i in 1 2 3 4; do
    if [ "$bits" -ge 8 ]; then
      octeto=255
      bits=$((bits - 8))
    elif [ "$bits" -gt 0 ]; then
      octeto=$((256 - 2 ** (8 - bits)))
      bits=0
    else
      octeto=0
    fi
    result="${result}${octeto}"
    [ "$i" -lt 4 ] && result="${result}."
  done
  echo "$result"
}

# Solicitar IP y máscara
if [ "$interfaz" = "dialog" ]; then
  ip=$(dialog --stdout --inputbox "Ingresa la dirección IP (ej: 192.168.1.10):" 8 50) || exit
  mask=$(dialog --stdout --inputbox "Ingresa la máscara (ej: 255.255.255.0 o /24):" 8 50) || exit
else
  echo "CALCULADORA G3 - MODO BÁSICO"
  printf "Ingresa la dirección IP: "
  read ip
  printf "Ingresa la máscara (CIDR o decimal): "
  read mask
fi

# Si es CIDR, convertir a decimal
if echo "$mask" | grep -Eq '^/[0-9]{1,2}$'; then
  bits="${mask#/}"
  mask=$(cidr_a_mascara "$bits")
fi

# Validar formatos
echo "$ip" | grep -Eq '^([0-9]{1,3}\.){3}[0-9]{1,3}$' || {
  [ "$interfaz" = "dialog" ] && dialog --msgbox "IP inválida." 6 40 || echo "IP inválida."
  exit 1
}

echo "$mask" | grep -Eq '^([0-9]{1,3}\.){3}[0-9]{1,3}$' || {
  [ "$interfaz" = "dialog" ] && dialog --msgbox "Máscara inválida." 6 40 || echo "Máscara inválida."
  exit 1
}

# Calcular datos
IFS=. read -r i1 i2 i3 i4 <<EOF
$ip
EOF
IFS=. read -r m1 m2 m3 m4 <<EOF
$mask
EOF

r1=$((i1 & m1)); r2=$((i2 & m2)); r3=$((i3 & m3)); r4=$((i4 & m4))
red="$r1.$r2.$r3.$r4"

b1=$((r1 | (255 - m1))); b2=$((r2 | (255 - m2))); b3=$((r3 | (255 - m3))); b4=$((r4 | (255 - m4)))
broadcast="$b1.$b2.$b3.$b4"

hmin="$r1.$r2.$r3.$((r4 + 1))"
hmax="$b1.$b2.$b3.$((b4 - 1))"

# Contar bits de red
total_bits=0
for oct in $m1 $m2 $m3 $m4; do
  while [ "$oct" -gt 0 ]; do
    total_bits=$((total_bits + (oct % 2)))
    oct=$((oct / 2))
  done
done
bits_host=$((32 - total_bits))

if [ "$bits_host" -ge 2 ]; then
  hosts=$(( (1 << bits_host) - 2 ))
else
  hosts=0
fi

# Mostrar resultados
if [ "$interfaz" = "dialog" ]; then
  dialog --title "RESULTADO MODO BÁSICO" --msgbox "IP: $ip
Máscara: $mask
Red: $red
Broadcast: $broadcast
Primer Host válido: $hmin
Último Host válido: $hmax
Hosts disponibles: $hosts" 15 60
else
  echo "IP: $ip"
  echo "Máscara: $mask"
  echo "Red: $red"
  echo "Broadcast: $broadcast"
  echo "Primer Host válido: $hmin"
  echo "Último Host válido: $hmax"
  echo "Hosts disponibles: $hosts"
fi

# Guardar en log
{
  echo "MODO BÁSICO – $(date)"
  echo "IP: $ip"
  echo "Máscara: $mask"
  echo "Red: $red"
  echo "Broadcast: $broadcast"
  echo "Primer Host: $hmin"
  echo "Último Host: $hmax"
  echo "Hosts válidos: $hosts"
  echo "-------------------------------------------"
  echo ""
} >> "$LOG_DIR/modo_basico.log"

# Preguntar si desea exportar
if [ "$interfaz" = "dialog" ]; then
  dialog --yesno "¿Deseas exportar los resultados con explicación detallada?" 7 60
  exportar=$?
else
  printf "¿Deseas exportar los resultados con explicación detallada? [s/n]: "
  read resp
  [ "$resp" = "s" ] || [ "$resp" = "S" ] && exportar=0 || exportar=1
fi

if [ "$exportar" -eq 0 ]; then
  fecha=$(date +"%Y%m%d_%H%M%S")
  archivo="$RESULTADOS_DIR/modo_basico_$fecha.txt"
  {
    echo "CALCULADORA G3 PRO - MODO BÁSICO"
    echo "Exportado el: $(date)"
    echo "---------------------------------------------"
    echo "IP ingresada       : $ip"
    echo "Máscara ingresada  : $mask"
    echo ""
    echo "RESULTADOS"
    echo "Dirección de Red   : $red"
    echo "Dirección Broadcast: $broadcast"
    echo "Primer Host válido : $hmin"
    echo "Último Host válido : $hmax"
    echo "Hosts disponibles  : $hosts"
    echo ""
    echo "CÓMO SE HIZO EL CÁLCULO"
    echo "- Red: IP AND Máscara (bit a bit)"
    echo "- Broadcast: Red OR Wildcard"
    echo "- Hosts: (2^bits_host) - 2"
    echo "- CIDR (si aplicó): convertido a máscara"
    echo "- Rango: desde red+1 hasta broadcast-1"
  } > "$archivo"

  if [ "$interfaz" = "dialog" ]; then
    dialog --msgbox "Archivo exportado correctamente en:\n$archivo" 8 60
  else
    echo "Archivo exportado en: $archivo"
  fi
fi
