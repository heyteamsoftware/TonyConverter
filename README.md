# Gallardito Converter

Convertidor de archivos web que funciona **en el navegador**: los archivos no se suben a ningún sitio. Las excepciones son **DOCX → PDF/RTF** (LibreOffice), **PDF → DOCX** (pdf2docx) y **aplastar PDF** (Ghostscript), que se hacen en nuestro propio servidor para conservar la maquetación (en RAM y borrado al instante).

![Cabecera](public/cabecera.jpg)

## Formatos

| Entrada | Salidas |
| --- | --- |
| JPG | PNG · WEBP · GIF · BMP · PDF |
| PNG | JPG · WEBP · GIF · BMP · PDF |
| WEBP | JPG · PNG · GIF · BMP · PDF |
| GIF | JPG · PNG · WEBP · BMP · PDF |
| PDF | DOCX · TXT · HTML · JPG · PNG · **Aplastar PDF** (reducir tamaño: ligero 300 ppp, medio 150 ppp, máximo 72 ppp; se descarga como «nombre-reducido.pdf») |
| DOCX | PDF · TXT · HTML · MD · RTF |
| TXT | PDF · DOCX · HTML · MD · RTF |
| XLSX / XLS | CSV · ODS · JSON · HTML · PDF |
| CSV / TSV | XLSX · ODS · JSON · HTML · PDF |
| MP3 | WAV · OGG · M4A · FLAC · OPUS |
| MP4 | WEBM · MOV · MKV · MP3 · GIF |
| MOV | MP4 · WEBM · MKV · MP3 · GIF |

El archivo convertido se descarga con el mismo nombre y la nueva extensión. Si el resultado son varios archivos (un PDF de varias páginas pasado a imágenes, o un Excel con varias hojas pasado a CSV), se descarga un ZIP.

## Límites

- 10 archivos por tanda, 50 MB por archivo (100 MB los vídeos), 200 MB en total.
- Conversor del servidor: una conversión a la vez y como mucho 5 peticiones en curso; el resto recibe «servidor ocupado» al momento. No se limita por IP porque todo el centro puede salir a internet con la misma.
- Imágenes de hasta 50 megapíxeles.
- PDF a imágenes: hasta 100 páginas.
- Vídeo a GIF: primeros 20 segundos (10 fps, 480 px de ancho).

## Privacidad y legalidad (España)

- Casi todo se convierte en el dispositivo del usuario.
- DOCX → PDF/RTF, PDF → DOCX y aplastar PDF: `public/api/convert.php` recibe el documento directamente en `/dev/shm` (RAM), lanza el conversor como un usuario sin acceso a la red, con perfil temporal sin macros ni enlaces externos, devuelve el resultado y lo borra todo, también si falla. Una conversión a la vez; PDF → DOCX admite hasta 60 páginas.
- La página lleva una política de seguridad (CSP) con `connect-src 'self'`: el navegador bloquea cualquier envío de datos a otros dominios.
- Sin cookies, sin analítica y sin recursos de terceros (las tipografías van incluidas).
- El aviso legal, la política de privacidad y la de cookies están en `src/legal.js`, con los datos del CIFP Tony Gallardo (LSSI-CE art. 10).

## Desarrollo

```bash
npm install
npm run dev       # servidor de desarrollo
npm run build     # genera la web en dist/
npm run preview   # prueba la versión de producción
```

La carpeta `dist/` se puede copiar a cualquier servidor web estático y funciona en cualquier subcarpeta (las rutas son relativas).

### Requisitos del servidor

TGSERVER: Ubuntu 26.04, Apache 2.4 y PHP 8.5. Las conversiones en el servidor necesitan LibreOffice, pdf2docx y Ghostscript. Apache está aislado por systemd y **no puede usar sudo**, así que `convert.php` no lanza los conversores: deja cada trabajo a un servicio aparte. La carpeta `server/` contiene todo lo necesario:

- `gallardito-cliente`: lo llama `convert.php`; envía «trabajo origen destino» al socket `/run/gallardito/convert.sock` y devuelve el código de salida.
- `gallardito.socket` y `gallardito@.service`: por cada trabajo, systemd arranca un servicio como el usuario `lo-convert`, **sin red** (`PrivateNetwork`, `IPAddressDeny`) y que solo puede escribir en `/dev/shm/gallardito`.
- `gallardito-servicio`: el lado aislado; lee el trabajo y ejecuta `gallardito-convert`.
- `gallardito-convert`: lanza LibreOffice, pdf2docx (`pdf2docx_run.py`) o Ghostscript, con perfil y temporales en RAM.
- `tmpfiles-gallardito.conf`: crea `/dev/shm/gallardito` en cada arranque.
- `instalar.sh`: lo instala todo (`sudo bash server/instalar.sh`). Son cambios de sistema: se consultan antes con Fernando.

### Despliegue en TGSERVER

No hay despliegue automático desde GitHub. Se compila y se sube la carpeta `dist/` por SFTP con el usuario `webdeploy` (la contraseña la tiene Fernando):

```bash
npm run build
sftp webdeploy@172.30.61.200
```

Dentro de SFTP la app está en `/html/TonyConverter/`. Desde fuera del centro, el host es `cifptonygallardo` (por Tailscale). Los ficheros quedan `www-data:www-data` (carpetas 2775, ficheros 664). Antes de sobrescribir, copia de seguridad en `/home/saturno/migracion/`.

Dirección pública: `https://cifptonygallardo.sargo-kanyu.ts.net/TonyConverter/`. Desde la red del centro: `https://172.30.61.200/TonyConverter/`.

El acceso desde internet pasa por Tailscale Funnel, que tiene el ancho de banda limitado. Lo más pesado de la app es el motor de audio y vídeo (unos 10 MB comprimido), que cada navegador descarga una sola vez y guarda un año.

## Software libre incluido

Todo se sirve desde nuestro propio dominio, sin llamadas a servicios externos:

- [LibreOffice](https://www.libreoffice.org) — DOCX a PDF/RTF en el servidor (MPL 2.0)
- [pdf2docx](https://github.com/ArtifexSoftware/pdf2docx) y [PyMuPDF](https://github.com/pymupdf/PyMuPDF) — PDF a DOCX en el servidor (AGPL 3.0; el código de esta app es público)
- [Ghostscript](https://www.ghostscript.com) — aplastar PDF en el servidor (AGPL 3.0)
- [FFmpeg](https://ffmpeg.org) vía [ffmpeg.wasm](https://github.com/ffmpegwasm/ffmpeg.wasm) — audio y vídeo (GPL; código fuente en sus repositorios)
- [PDF.js](https://github.com/mozilla/pdf.js) — lectura de PDF (Apache 2.0)
- [pdf-lib](https://github.com/Hopding/pdf-lib) — creación de PDF (MIT)
- [SheetJS CE](https://sheetjs.com) — hojas de cálculo (Apache 2.0)
- [Mammoth](https://github.com/mwilliamson/mammoth.js) — lectura de DOCX (BSD-2)
- [JSZip](https://github.com/Stuk/jszip) — ZIP y DOCX (MIT)
- [gifenc](https://github.com/mattdesl/gifenc) — GIF (MIT)
- [Fredoka](https://fonts.google.com/specimen/Fredoka) — tipografía (OFL)

Los generadores de DOCX, RTF, Markdown, BMP y la maquetación de PDF son código propio (`src/lib/writers.js`).
