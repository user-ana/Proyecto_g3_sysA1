#!/bin/sh

# Detectar sistema operativo y verificar si 'dialog' está instalado
SO=$(uname)
interfaz="dialog"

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
      echo "Puedes instalar dialog con: brew install dialog"
      exit 1
      ;;
    *)
      echo "Sistema no compatible"
      exit 1
      ;;
  esac

  if ! [ -x "$(command -v dialog)" ]; then
    echo "No se pudo instalar 'dialog' correctamente."
    exit 1
  fi
fi

# Obtener ruta de scripts
SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
BASE_DIR="$(dirname "$SCRIPT_DIR")"
RUTA="$BASE_DIR/scripts"

# Verificar que dos2unix esté instalado
if ! command -v dos2unix >/dev/null 2>&1; then
  echo "Instalando dos2unix..."
  case "$SO" in
    Linux)
      sudo apt install dos2unix -y
      ;;
    FreeBSD)
      pkg install dos2unix -y
      ;;
    *)
      echo "Instala dos2unix manualmente para continuar."
      exit 1
      ;;
  esac
fi

# Corrección de formato y shebang
echo "Corrigiendo shebangs y formato de scripts en: $RUTA"

for archivo in "$RUTA"/*.sh; do
  # Eliminar formato DOS
  dos2unix "$archivo" 2>/dev/null

  # Reemplazar /bin/bash con /bin/sh en la primera línea
  if head -n 1 "$archivo" | grep -q "#\!/bin/bash"; then
    sed -i '1s|^#!/bin/bash|#!/bin/sh|' "$archivo"
    echo "Corregido: $archivo"
  fi
done

echo "Todos los archivos fueron revisados y actualizados correctamente."
