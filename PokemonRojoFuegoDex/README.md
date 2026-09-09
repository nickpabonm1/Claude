# Rojo Fuego Dex

App nativa de iPhone (SwiftUI) con la Pokédex de Pokémon Rojo Fuego: los 151 de Kanto más los
del Archipiélago Sétima, con sus zonas de aparición, probabilidades y cómo conseguir a cada uno.

- **Pokédex**: los 151 de Kanto más los 62 extra de las Islas Sete (213 en total). Cuadrícula con
  sprite, número, tipos y el mejor sitio donde buscarlo; buscador por nombre, número, tipo, ruta o
  zona; filtros por tipo y por "salvajes" / "me faltan".
- **Detalle**: cómo conseguirlo (salvaje, regalo, casino, intercambio con PNJ, evolución, errante,
  evento o exclusivo de Verde Hoja), la evolución que lo produce, el mejor sitio para buscarlo y
  **todos** sus encuentros agrupados por método (hierba, surf, Golpe Roca, caña vieja/buena/super)
  con nivel y probabilidad exacta.
- **Rutas**: las 82 zonas del juego separadas en Kanto e Islas Sete; cada una lista lo que aparece
  ahí ordenado por probabilidad y agrupado por método, con el nombre oficial en inglés debajo para
  cruzarlo con cualquier guía.
- **Capturados**: progreso sobre los 205 que se pueden conseguir jugando (los de evento y los
  exclusivos de Verde Hoja no cuentan), guardado en `UserDefaults`.

## Los datos

`PokemonRojoFuegoDex/pokemon_data.json` se genera con `Tools/build_pokemon_data.py` a partir de
los CSV públicos de [PokeAPI](https://github.com/PokeAPI/pokeapi), que traen cada slot de
encuentro de Rojo Fuego con su rareza, método y rango de niveles. Las probabilidades son las del
juego (se suman los slots que repiten especie en la misma zona), no estimaciones. Para
regenerarlo:

```bash
python3 Tools/build_pokemon_data.py
```

Las zonas se muestran traducidas al español y con el nombre oficial en inglés al lado; en las
Islas Sete la traducción es propia, así que el nombre en inglés es la referencia fiable.

Los sprites se cargan bajo demanda desde el repositorio público de sprites de PokeAPI, así que la
primera carga de cada imagen necesita internet.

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
