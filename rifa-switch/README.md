# Rifa Switch OLED

Aplicación web para una rifa de **400 boletas a $20.000** con base de datos **SQLite**.

- Los participantes se **registran** (nombre, celular, contraseña) e **inician sesión**.
- Cada boleta tiene 3 estados:
  1. **Seleccionada**: el participante la aparta. Si no sube el comprobante en 24 horas, se libera sola (`SELECCION_HORAS`).
  2. **Pendiente de verificación**: el participante sube la foto del comprobante y el nombre de quien paga.
  3. **Pagada**: el organizador revisa el comprobante y lo verifica.
- El **organizador** entra con su propia cuenta (la "llave") y puede verificar, rechazar con un motivo, liberar boletas y descargar la lista en CSV.
- El tablero es público y se actualiza solo cada 15 segundos. Solo muestra el nombre con la inicial del apellido.

## Requisitos

- Node.js **22.13 o superior** (usa la base de datos SQLite integrada en Node, `node:sqlite`).

## Correr en tu computador

```bash
cd rifa-switch
npm install
ADMIN_TELEFONO=3001234567 ADMIN_PASSWORD="una-clave-segura" PAGO_INFO="Nequi 300 123 4567 a nombre de ..." npm start
```

Abre http://localhost:3000. Inicia sesión con el celular y la clave de `ADMIN_TELEFONO` / `ADMIN_PASSWORD` para ver el panel del organizador.

En Windows (PowerShell):

```powershell
$env:ADMIN_TELEFONO="3001234567"; $env:ADMIN_PASSWORD="una-clave-segura"; $env:PAGO_INFO="Nequi 300 123 4567"; npm start
```

## Variables de configuración

| Variable | Para qué sirve | Valor por defecto |
|---|---|---|
| `ADMIN_TELEFONO` | Celular con el que entra el organizador | — |
| `ADMIN_PASSWORD` | Contraseña del organizador | — |
| `PAGO_INFO` | Datos de pago que ven los participantes | vacío |
| `PRECIO` | Valor de cada boleta | `20000` |
| `TOTAL_BOLETAS` | Cantidad de boletas | `400` |
| `SELECCION_HORAS` | Horas para subir el comprobante antes de liberar la boleta (`0` = nunca) | `24` |
| `DATA_DIR` | Carpeta donde se guardan `rifa.db` y los comprobantes | `./data` |
| `PORT` | Puerto del servidor | `3000` |
| `COOKIE_SECURE` | Pon `1` cuando el sitio esté en https | — |

## Publicarlo en internet

Cualquier servicio que corra Node.js y tenga **disco persistente** sirve (la base de datos es un archivo). Opciones:

- **Railway** o **Render**: crea el servicio desde este repositorio con la carpeta `rifa-switch` como raíz, comando `npm start`, agrega un volumen/disco montado en `/data` y define `DATA_DIR=/data`, `COOKIE_SECURE=1` y las variables del organizador.
- **VPS / Docker**:
  ```bash
  docker build -t rifa .
  docker run -d -p 3000:3000 -v rifa-data:/data \
    -e ADMIN_TELEFONO=3001234567 -e ADMIN_PASSWORD="una-clave-segura" \
    -e PAGO_INFO="Nequi 300 123 4567" -e COOKIE_SECURE=1 rifa
  ```

Sin disco persistente, la base de datos se borra cada vez que el servicio se reinicia.

## Respaldo

Todo queda en la carpeta `DATA_DIR`: `rifa.db` (usuarios y boletas) y `comprobantes/` (imágenes). Copia esa carpeta para tener un respaldo. Desde el panel del organizador también puedes descargar `boletas.csv`.

## Estructura

```
server.js          API y base de datos SQLite
public/index.html  Página
public/app.js      Lógica de la página (tablero, cuenta, comprobantes, panel)
public/styles.css  Diseño (modo claro y oscuro)
artifact/          Versión anterior publicada en Claude (sin servidor)
wix/               Versión para Wix (Velo + CMS + miembros de Wix), ver wix/LEEME.md
```
