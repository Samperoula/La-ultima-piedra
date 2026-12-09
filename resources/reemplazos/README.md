# PNG de reemplazo

Guarda los PNG en esta carpeta con los nombres de la tabla. Abre el proyecto en Godot para que importe los cambios y vuelve a cargar la escena. Los tamaños son guías de composición. Las hojas de Cantuña deben dividirse exactamente en la cuadrícula indicada.

| PNG | Contenido y formato |
| --- | --- |
| `taller_fondo.png` | Una imagen de 320×180 para el taller completo. Respeta las colisiones de `Paredes` y `Muebles` en `nivel1_taller.tscn`. |
| `cama.png`, `escritorio.png` | Muebles si aún se usan el suelo y las paredes por separado. |
| `planos_atrio.png` | Una sola imagen legible de los planos (sugerido 200×120). El rompecabezas usa los cuatro cuadrantes. |
| `cantuna_caminar.png` | Hoja de 4 cuadros por fila. |
| `cantuna_ataque.png` | Hoja de 3 cuadros por fila. |
| `cantuna_guardia.png`, `cantuna_parry.png` | Dos cuadros por fila en cada hoja. |
| `cantuna_dano.png` | Un cuadro por fila. |
| `capataz.png`, `capataz_aviso.png`, `capataz_golpe.png`, `capataz_aturdido.png` | Poses de la pelea. PNG transparentes con los pies centrados abajo. |
| `cargador.png`, `alma.png`, `mirada.png`, `lucifer.png` | Sprites de mapa. Se admiten los sufijos `_aviso`, `_golpe` y `_aturdido` para cada uno. |
| `piedra_colgante.png`, `piedra_marcada.png`, `marca_piedra.png`, `cuerda.png` | Piezas del Capataz. Diseña la marca para una baldosa de 16×16. La cuerda se centra encima de la piedra. |
| `escribano.png`, `alucinacion.png`, `fraile.png`, `fraile_falso.png`, `sombra_fraile.png`, `hombre_elegante.png`, `obrero.png` | Personajes, sombras y apariciones del mapa. |
| `farol.png`, `rosario.png`, `agua_bendita.png`, `altar.png` | PNG transparentes para herramientas y punto de control. |
| `pagina_1.png`, `pagina_2.png`, `pagina_3.png`, `nicho.png` | Páginas y escondite de las criptas. |
| `hueco_atrio.png`, `piedra_falsa.png` | Estado vacío y piedra superpuesta. |
| `losa_toda_piedra.png`, `losa_primer_rayo.png`, `losa_si_y_solo_si.png`, `losa_obrero.png` | Losas del contrato. Usar baldosas de 16×16. |
| `cantera_piso.png`, `cantera_pared_arriba.png`, `cantera_pared.png` | Baldosas de la cantera. |
| `cripta_piso.png`, `cripta_piso_lapida.png`, `cripta_pared_arriba.png`, `cripta_pared.png`, `cripta_nicho.png` | Baldosas de las criptas. |
| `atrio_piso.png`, `atrio_pared_arriba.png`, `atrio_pared.png`, `atrio_columna.png`, `fachada.png` | Baldosas, columna y fachada del atrio. |
| `retrato_cantuna.png`, `retrato_fraile.png`, `retrato_hombre_elegante.png`, `retrato_diablo.png`, `retrato_lucifer.png`, `retrato_obrero.png`, `retrato_capataz.png`, `retrato_alma_en_pena.png`, `retrato_escribano.png` | Retratos cuadrados de 64×64. |
| `televisor.png` | Marco completo. Usa las posiciones de pantalla y controles de `escenas/main.tscn` (lienzo de 1280×720). |

Las filas de Cantuña van en orden **abajo, derecha, arriba**. El juego refleja la derecha para mirar a la izquierda. La medida del cuadro depende de la hoja. Para igualar el ZIP, usa cuadros de 16×17 con los pies alineados. El reposo y la caminata del ZIP respaldan las animaciones que aún no tienen PNG. Los efectos de alcance, visión, destello y parry pertenecen a la interfaz de combate.
