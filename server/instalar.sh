#!/bin/bash
# Prepara TGSERVER (Ubuntu 26.04) para las conversiones que Gallardito Converter
# hace en el servidor: DOCX → PDF/RTF (LibreOffice), PDF → DOCX (pdf2docx) y
# aplastar PDF (Ghostscript).
#
# Apache está aislado por systemd y no puede usar sudo, así que convert.php
# deja cada trabajo en el socket /run/gallardito/convert.sock y un servicio
# aparte (gallardito@.service) lo convierte como el usuario lo-convert, sin red.
#
# Son cambios de sistema: los ejecuta Fernando, con: sudo bash instalar.sh
set -euo pipefail
cd "$(dirname "$0")"

apt-get install -y --no-install-recommends libreoffice-writer-nogui \
  fonts-crosextra-carlito fonts-crosextra-caladea fonts-liberation fonts-liberation2 \
  fonts-dejavu fonts-noto-core fonts-noto-color-emoji fonts-opensymbol python3-venv ghostscript

# pdf2docx en un entorno aparte
mkdir -p /opt/gallardito
[ -d /opt/gallardito/venv ] || python3 -m venv /opt/gallardito/venv
/opt/gallardito/venv/bin/pip install -q --only-binary=:all: pdf2docx
install -m 644 -o root -g root pdf2docx_run.py /opt/gallardito/pdf2docx_run.py

# Usuario sin privilegios para los conversores
id lo-convert >/dev/null 2>&1 || useradd --system --no-create-home --home-dir /nonexistent --shell /usr/sbin/nologin lo-convert

# Carpeta de trabajo en RAM, compartida entre Apache (www-data) y lo-convert
install -m 644 tmpfiles-gallardito.conf /etc/tmpfiles.d/gallardito.conf
systemd-tmpfiles --create /etc/tmpfiles.d/gallardito.conf

# Scripts: el conversor, el lado aislado del servicio y el cliente que usa convert.php
install -m 755 -o root -g root gallardito-convert /usr/local/bin/gallardito-convert
install -m 755 -o root -g root gallardito-servicio /usr/local/bin/gallardito-servicio
install -m 755 -o root -g root gallardito-cliente /usr/local/bin/gallardito-cliente

# Servicio aislado (sin red, solo escribe en /dev/shm/gallardito) y su socket
install -m 644 -o root -g root gallardito@.service /etc/systemd/system/gallardito@.service
install -m 644 -o root -g root gallardito.socket /etc/systemd/system/gallardito.socket
systemctl daemon-reload
systemctl enable --now gallardito.socket
echo "Listo."
