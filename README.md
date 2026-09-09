# CalorieTrack

> Este repo contiene dos apps de iPhone: **CalorieTrack** (abajo) y
> **[Rojo Fuego Dex](PokemonRojoFuegoDex/README.md)**, una Pokédex de Pokémon Rojo Fuego.
> Ambas se compilan con el mismo pipeline (ver "Cómo obtener el .ipa").

App nativa de iPhone (SwiftUI + SwiftData) para control de calorías diario. Analiza tu edad,
peso, altura y cuánto quieres bajar (o subir) de peso para calcular tu meta calórica diaria,
te deja fotografiar tus comidas para que la IA estime las calorías, y trackea ayuno intermitente
y tu progreso de peso hacia la meta.

## Funciones

- **Perfil y meta calórica**: onboarding guiado que pide edad, sexo biológico, altura, peso
  actual, peso objetivo y ritmo semanal (kg/semana). Calcula tu BMR (Mifflin-St Jeor), tu TDEE
  según nivel de actividad, y tu meta diaria de calorías y macros (proteína/carbos/grasa), con
  un piso de seguridad para no bajar de un mínimo saludable.
- **Registro de comidas por foto con IA**: toma o elige una foto de tu comida y la app la envía
  a la API de Claude (Anthropic) para estimar el nombre del platillo, la porción, calorías y
  macronutrientes. El resultado es editable antes de guardar. También puedes capturar todo a mano.
- **Ayuno intermitente**: protocolos 16:8, 18:6, 20:4 o personalizado, con temporizador visual,
  banner en el dashboard mientras el ayuno está activo, e historial de ayunos completados.
- **Progreso de peso**: registra tu peso, ve tu tendencia en una gráfica y una fecha estimada
  para alcanzar tu meta según tu ritmo actual, más un resumen de tu adherencia (promedio de
  calorías de los últimos 7 días vs. tu meta).
- **Ajustes**: edita tu perfil y objetivo en cualquier momento; el plan calórico se recalcula
  automáticamente. Tu clave de API de Anthropic se guarda en el Llavero de iOS (Keychain), nunca
  en texto plano.

## Requisitos para compilar

Este proyecto se generó en un entorno Linux (sin Xcode), por lo que **no se pudo compilar ni
probar aquí**. Para compilarlo necesitas:

- Una Mac con **Xcode 15+** (deployment target iOS 17).
- [XcodeGen](https://github.com/yonaskolb/XcodeGen) para generar el `.xcodeproj` a partir de
  `project.yml` (el `.xcodeproj` no se versiona porque se regenera):

  ```bash
  brew install xcodegen
  xcodegen generate
  open CalorieTrack.xcodeproj
  ```

- Una **clave de API de Anthropic** (https://console.anthropic.com) para usar el análisis de
  fotos. Se configura dentro de la app, en Ajustes → "Análisis de fotos con IA". Sin clave, el
  resto de la app (registro manual, ayuno, progreso) funciona igual.

## Cómo obtener el .ipa

### Opción A — GitHub Actions (sin Mac)

Cada push a este repo dispara el workflow `.github/workflows/build-ipa.yml`, que corre en un
runner de macOS, genera los proyectos con XcodeGen, compila en Release y sube un artefacto por
app: **`CalorieTrack-unsigned-ipa`** y **`PokemonRojoFuegoDex-unsigned-ipa`**. Descárgalos desde
la pestaña *Actions* → la ejecución más reciente → *Artifacts*. También se puede lanzar a mano
con *Run workflow* (`workflow_dispatch`).

Además, el job `release` del mismo workflow publica ambos `.ipa` en el release
[`ipa-latest`](https://github.com/nickpabonm1/Claude/releases/tag/ipa-latest), con link de
descarga directo (el repo es público, así que ese link es público).

Ese `.ipa` va **sin firmar**: iOS no lo instala tal cual. Para ponerlo en un iPhone hay que
firmarlo con tu propia cuenta de Apple usando una herramienta de sideloading
([Sideloadly](https://sideloadly.io), [AltStore](https://altstore.io) o `ios-deploy`), que lo
re-firma en el momento de instalar. Con una cuenta gratuita la app caduca a los 7 días y hay que
volver a instalarla.

### Opción B — en tu Mac

```bash
brew install xcodegen

# .ipa sin firmar -> build/CalorieTrack-unsigned.ipa
./Scripts/build-ipa.sh

# la otra app -> PokemonRojoFuegoDex/build/PokemonRojoFuegoDex-unsigned.ipa
./Scripts/build-ipa.sh --app PokemonRojoFuegoDex

# .ipa firmado con tu Team ID de Apple Developer -> build/export/CalorieTrack.ipa
./Scripts/build-ipa.sh --signed ABCDE12345
./Scripts/build-ipa.sh --signed ABCDE12345 --method ad-hoc   # o app-store, enterprise
```

El Team ID sale de https://developer.apple.com/account → *Membership*. La variante firmada usa
provisioning automático (`-allowProvisioningUpdates`), así que Xcode debe tener tu Apple ID en
*Settings → Accounts*.

### Nota importante

Generar un `.ipa` **requiere macOS**: el SDK de iOS y la cadena de compilación de Apple solo
existen ahí, y no se pueden ejecutar en Linux. Por eso el `.ipa` sale del runner de macOS de
Actions o de tu propia Mac, no de este entorno.

## Estructura del proyecto

```
CalorieTrack/
  App/            Punto de entrada, contenedor SwiftData y TabView principal
  Models/         UserProfile, FoodEntry, WeightEntry, FastingSession (@Model de SwiftData)
  Services/       CalorieCalculator (BMR/TDEE/macros), KeychainService, FoodVisionService
  Views/
    Onboarding/   Wizard de configuración inicial
    Dashboard/    Anillo de calorías, macros, lista de comidas del día
    FoodLog/      Agregar comida (foto + análisis IA o manual)
    Fasting/      Iniciar/terminar ayuno, historial
    Progress/     Gráfica de peso, proyección de meta, adherencia
    Settings/     Editar perfil y clave de API
```

## Notas y limitaciones

- Las estimaciones de calorías (manuales o por IA) son aproximaciones y **no reemplazan el
  consejo de un profesional de la salud o nutrición**. La app muestra advertencias cuando la
  meta calórica se ajusta a un mínimo de seguridad.
- El análisis por foto requiere conexión a internet y tu propia clave de API de Anthropic; el
  costo de esas llamadas corre por cuenta del usuario según su plan de Anthropic.
- No se usa ningún servidor propio: todos los datos (perfil, comidas, pesos, ayunos) se guardan
  localmente en el dispositivo con SwiftData. Solo la foto analizada viaja a la API de Anthropic
  en el momento del análisis.

## Posibles próximos pasos

- Sincronizar peso y calorías con Apple Health (HealthKit).
- Notificaciones para recordar registrar comidas o avisar el fin de un ayuno.
- Live Activities / widget con el anillo de calorías restantes.
- App complementaria para Apple Watch.
