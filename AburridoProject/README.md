# ABURRIDO??

Aplicación nativa para iPhone escrita en SwiftUI. Incluye tablero de bloques 8×8, combos, monedas, regalo diario, cuatro potenciadores, efectos visuales y Live Activity para la Isla Dinámica.

## IPA sin firma

El workflow `Build unsigned IPA` compila para dispositivo iOS (arm64), empaqueta la aplicación en `Payload/Aburrido.app` y genera `Aburrido-unsigned.ipa`. No requiere certificados en GitHub. Descarga el artefacto desde Actions y fírmalo con tu cuenta Apple Developer usando tu herramienta de firma.

Bundle ID: `com.david.aburrido`
Extensión Live Activity: `com.david.aburrido.LiveActivity`

Para instalarlo, tu firma debe incluir ambos identificadores y sus perfiles correspondientes. En un iPhone con Isla Dinámica compatible, la Live Activity muestra puntuación, monedas, combo y ayudas asequibles.
