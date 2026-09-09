# Rojo Fuego Dex

App nativa de iPhone (SwiftUI) con la Pokédex de Pokémon Rojo Fuego: los 151 de Kanto más los
del Archipiélago Sétima, con sus zonas de aparición, probabilidades y cómo conseguir a cada uno.

- **Pokédex**: cuadrícula con sprite, número, tipo y ruta principal; buscador por nombre, número,
  ruta o zona.
- **Detalle**: mejor zona de encuentro (la de mayor probabilidad), listado completo de encuentros
  con porcentaje y odds, notas de captura, y botón para marcarlo como capturado.
- **Rutas**: navega por zona y ve qué Pokémon aparecen ahí y con qué probabilidad.
- **Capturados**: tu progreso, guardado localmente en `UserDefaults`.

Los datos salen de `PokemonRojoFuegoDex/pokemon_data.json` (171 entradas) y los sprites se cargan
bajo demanda desde el repositorio público de sprites de PokeAPI, así que la primera carga de cada
imagen necesita internet.

## Compilar / generar el .ipa

El proyecto de Xcode se genera con [XcodeGen](https://github.com/yonaskolb/XcodeGen) a partir de
`project.yml` (por eso el `.xcodeproj` no se versiona):

```bash
brew install xcodegen
cd PokemonRojoFuegoDex
xcodegen generate
open PokemonRojoFuegoDex.xcodeproj
```

Para el `.ipa`, desde la raíz del repo:

```bash
./Scripts/build-ipa.sh --app PokemonRojoFuegoDex                    # sin firmar
./Scripts/build-ipa.sh --app PokemonRojoFuegoDex --signed ABCDE12345  # firmado
```

O sin Mac: el workflow `Build IPA` de GitHub Actions compila esta app en cada push y sube el
artefacto `PokemonRojoFuegoDex-unsigned-ipa`. Ver la sección "Cómo obtener el .ipa" del README
principal.
