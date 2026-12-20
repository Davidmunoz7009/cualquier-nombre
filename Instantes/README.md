# Instantes

Aplicación nativa para iPhone para guardar recuerdos fotográficos.

## Funciones
- Hacer fotos desde la cámara integrada de la app.
- Importar fotos desde la fototeca mediante el selector seguro de iOS.
- Añadir pie de foto y lugar.
- Guardar cada recuerdo en una carpeta.
- Carpetas iniciales: Personas, Paisajes, Viajes y Momentos.
- Crear carpetas personalizadas para personas, mascotas, etapas y ocasiones.
- Marcar recuerdos como favoritos.
- Buscar por pie de foto, lugar o nombre de carpeta.
- Editar el pie de foto, lugar y carpeta; eliminar recuerdos.
- Imágenes y metadatos almacenados localmente en el iPhone, sin cuenta ni nube.

## Compilación
El workflow **Build Instantes unsigned IPA** genera un IPA para dispositivo iOS (arm64) sin firma. El artefacto se descarga desde la ejecución de GitHub Actions y puede firmarse con una cuenta Apple Developer.

Bundle ID: `com.david.instantes`

La app necesita iOS 16.1 o posterior. El acceso a la cámara y a las fotos solo se solicita cuando se utiliza la función correspondiente.
