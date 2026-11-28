# Rifa Switch OLED en Wix

Esta versión usa lo que ya trae Wix:

- **Registro e inicio de sesión**: los de Wix (Área de miembros).
- **Base de datos**: una colección del CMS de Wix llamada `Boletas`.
- **Comprobantes**: se guardan como archivos privados en el Administrador de medios de Wix.
- **Código**: Velo (el modo de desarrollo de Wix).

Hay 3 archivos en esta carpeta:

| Archivo | Dónde va en Wix |
|---|---|
| `backend/rifa.web.js` | Archivo del servidor (backend) |
| `pagina-rifa.js` | Código de la página de la rifa |
| `tablero-html.html` | Dentro de un elemento **Insertar HTML** en la página |

## Paso a paso

### 1. Activa el modo de desarrollo
En el Editor de Wix: menú superior **Dev Mode** (Modo desarrollador) > **Turn on Dev Mode** (Activar).

### 2. Instala el Área de miembros
**Agregar apps** (+) > busca **Wix Members Area** (Área de miembros) > Agregar. Esto da el registro y el inicio de sesión.

### 3. Crea la colección `Boletas`
Panel izquierdo **CMS** > **Crear colección** > nombre `Boletas` (el ID debe quedar exactamente `Boletas`).

Agrega estos campos (el "Key" o clave debe ser exactamente así):

| Nombre / clave | Tipo |
|---|---|
| `numero` | Número |
| `estado` | Texto |
| `memberId` | Texto |
| `nombreMiembro` | Texto |
| `telefono` | Texto |
| `email` | Texto |
| `nombrePagador` | Texto |
| `comprobante` | Texto |
| `motivo` | Texto |
| `seleccionadaEn` | Fecha y hora |
| `enviadaEn` | Fecha y hora |
| `verificadaEn` | Fecha y hora |

**Permisos de la colección**: ponla como **Privada** (solo administradores pueden ver, agregar, editar y borrar). El código del servidor es el único que la lee y la escribe, así nadie puede ver teléfonos ni comprobantes ajenos.

### 4. Pega el código del servidor
Panel de código (ícono `{ }`) > **Backend y públicos** > junto a **backend** toca **+** > **Nuevo archivo .web.js** > nómbralo `rifa.web.js`.
Borra lo que traiga y pega todo el contenido de `backend/rifa.web.js`.

Arriba del archivo cambia la **CONFIGURACIÓN**: precio, cantidad de boletas, horas para subir el comprobante y **tus datos de pago** (`PAGO_INFO`).

### 5. Arma la página
1. Crea una página (por ejemplo "Rifa").
2. Pon con el editor normal de Wix la **foto del Switch**, el título y la descripción, como quieras.
3. Agrega el tablero: **Agregar** (+) > **Insertar código** > **Insertar HTML** (HTML iframe).
4. En el elemento: **Ingresar código** > elige **Código** > pega todo el contenido de `tablero-html.html` > **Actualizar**.
5. Selecciónalo y en el panel de propiedades cambia su **ID** a `htmlRifa`.
6. Hazlo de ancho completo y alto suficiente: unos **1.500 px** en computador. En la vista de **celular** el tablero ocupa más: ponle unos **2.200 px**. Si ves una barra de desplazamiento dentro del recuadro, súbele altura.

### 6. Pega el código de la página
Con la página de la rifa abierta, en el panel de código de abajo (`Page Code`) borra lo que haya y pega todo `pagina-rifa.js`.

### 7. Publica y prueba
Toca **Publicar**. Luego, en el sitio publicado (no en la vista previa):

1. **Como participante** (en otra ventana de incógnito): toca un número > **Regístrate** > escoge la boleta > sube una foto cualquiera como comprobante. Debe quedar azul (Pendiente de verificación).
2. **Como organizador**: inicia sesión en el sitio con **tu cuenta de dueño del sitio de Wix**. Aparece el **Panel del organizador** con la boleta pendiente. Ábrela, revisa el comprobante y toca **Verificar pago**. Queda verde (Pagada).
3. Libera la boleta de prueba con **Liberar boleta**.

## Quién es el organizador
Cualquier persona con rol de **administrador** del sitio de Wix (el dueño y los colaboradores con rol Admin) ve el panel del organizador cuando inicia sesión en el sitio publicado. Para nadie más existe ese panel: el servidor rechaza esas acciones.

## Cómo funciona
- **Seleccionada**: el participante con sesión iniciada aparta el número. Si dos personas lo tocan al tiempo, solo una lo consigue. Si no sube el comprobante en 24 horas (configurable), se libera solo.
- **Pendiente de verificación**: subió la foto del comprobante y el nombre de quien paga.
- **Pagada**: el organizador lo verificó. También puede **rechazar** con un motivo (vuelve a Seleccionada y el participante ve el motivo) o **liberar** la boleta.
- El tablero se actualiza solo cada 20 segundos. En público solo aparece el nombre con la inicial del apellido.
- Para ver o exportar todas las boletas: **CMS** > `Boletas` (desde ahí puedes descargar CSV).

## Si algo no funciona
- **"No se pudo cargar el tablero"**: revisa que la colección se llame exactamente `Boletas` y que el archivo sea `backend/rifa.web.js`.
- **El tablero no aparece o no responde**: revisa que el ID del elemento HTML sea `htmlRifa` y que hayas publicado el sitio.
- **No veo el panel del organizador**: prueba en el sitio publicado e inicia sesión con la cuenta dueña del sitio.
- **Error al subir el comprobante**: ve a **Dev Mode** > **Logs** (registros) para ver el mensaje exacto.
