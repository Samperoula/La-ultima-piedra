# La Última Piedra

Acción en tiempo real, terror y sigilo en el Quito de 1574. Basado en la leyenda de Cantuña. PyWeekend 19 · ESPOL.

## Ejecutar

Abre `project.godot` con Godot 4.7 y ejecuta el proyecto. La escena `escenas/main.tscn` contiene el televisor y un SubViewport de 640×360. Las transiciones de nivel usan `Juego.cambiar_escena()` para conservar el marco, la HUD y la caja de diálogo.

| Acción | Teclado | Mando |
| --- | --- | --- |
| Moverse / elegir respuestas | WASD o flechas | Cruceta o stick |
| Orar | J | X |
| Parry / rechazar respuesta | K | A |
| Farol / agua bendita | L, toque o mantener 0,45 s | Y |
| Interactuar / confirmar | E | B |

El personaje conserva las ocho direcciones, las hojas de animación y los valores de velocidad (100), aceleración (1500) y fricción (4000) de `goooooo (2).zip`. El modo de ocho botones del documento es el predeterminado. Para probar el dash del prototipo, activa **Habilitar dash** en `escenas/player.tscn`. se acciona con Shift o RB y conserva el impulso, la recuperación y el enfriamiento del ZIP.

## Editar el juego

- **Combate.** Reutiliza `escenas/enemigo_mapa.tscn` y asigna uno de los perfiles de `resources/combate/` en el Inspector. Cada ataque del perfil configura forma, duración del aviso, alcance, daño, sonido y si admite parry. Ajusta las ventanas compartidas y el combo en `scripts/player.gd`. Los jefes usan el mismo sistema con objetivos de escena.
- **Interacciones.** Usa `scripts/objetos/interactuable.gd` en un Area2D. El Inspector permite editar el radio, el aviso y las líneas simples. Conecta `interactuado` cuando la interacción deba cambiar el progreso o abrir una decisión. Los puntos del Capataz se mueven en el grupo `Piedras` de la cantera.
- **Diálogos.** Edita los JSON de `resources/dialogos/`. Cada entrada tiene un ID estable. `lineas` contiene pares `[personaje, texto]`. `Juego.hablar(id)` puede encadenar otra entrada con `siguiente`. Para una elección, usa `quien`, `texto` y `opciones`. Cada opción contiene `texto`, un `valor` estable y, opcionalmente, `siguiente`. `rechazo` indica el índice de la opción que selecciona K o que se ejecuta al expirar un temporizador. Mantén los valores al reordenar las opciones y ajusta el índice de rechazo. Los efectos de cada decisión se aplican en el nivel que llama a `Juego.elegir(id)`.
- **Arte.** Los PNG del prototipo están en `resources/referencia/`. El juego usa sus hojas de Cantuña, televisor, suelo, cama, escritorio, retratos y carta. Los bocetos y las variantes restantes de esa carpeta quedan disponibles para edición. La carpeta `stolen/` del ZIP contiene dos hojas de procedencia sin identificar en los adjuntos y quedó fuera del proyecto. Consulta el [inventario de PNG](resources/reemplazos/README.md) para reemplazar los recursos provisionales.
- **Estado.** El autoload `Estado` conserva recursos, decisiones, páginas del contrato y puntos de control. El HUD reacciona a su señal `cambio`. La secuencia usa taller → cantera → criptas → atrio, con tres altares y cuatro finales.

## Exportar y probar

Usa el preset **Web** con Thread Support desactivado. Para compilar sin sobrescribir los archivos de la raíz:

```sh
mkdir -p /tmp/la-ultima-piedra-web
godot --headless --path . --import
godot --headless --path . --export-release Web /tmp/la-ultima-piedra-web/index.html
python3 -m http.server 3000 --directory /tmp/la-ultima-piedra-web
```

La exportación incluye los catálogos de diálogo. En pruebas de juego, comprueba los tres resultados de defensa, los costos de las ofertas, la recogida y el escondite de la piedra, y las seis campanadas. El presupuesto del diseño es de 14 minutos y se verifica jugando de principio a fin con personas que no conozcan el juego.
