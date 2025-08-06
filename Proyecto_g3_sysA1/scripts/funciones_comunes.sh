#!/bin/sh

verificar_componentes() {
  if ! command -v dialog >/dev/null 2>&1; then
    echo "'dialog' no está instalado. Intentando instalar..."

    SO=$(uname)
    case "$SO" in
      Linux)
        if [ "$(id -u)" -ne 0 ]; then
          echo "❌ Necesitas permisos de sudo para instalar en Linux."
          exit 1
        fi
        echo "🔧 Instalando dialog con apt..."
        sudo apt update && sudo apt install dialog -y
        ;;
      FreeBSD)
        if [ "$(id -u)" -ne 0 ]; then
          echo "❌ Necesitas permisos root para instalar en FreeBSD."
          exit 1
        fi
        echo "🔧 Instalando dialog con pkg..."
        pkg install dialog -y
        ;;
      Darwin)
        echo "💡 En macOS, puedes instalar dialog con: brew install dialog"
        exit 1
        ;;
      *)
        echo "❌ Sistema no compatible."
        exit 1
        ;;
    esac

    if ! command -v dialog >/dev/null 2>&1; then
      echo "❌ No se pudo instalar 'dialog'."
      exit 1
    fi
  fi
}
