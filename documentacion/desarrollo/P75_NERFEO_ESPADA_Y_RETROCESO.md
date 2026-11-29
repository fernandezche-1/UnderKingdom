# P75 - Nerfeo de la espada y retroceso al golpear

- Con los harapos y la espada oxidada (E1), el Player estaba roto.
  - Cada tajo duraba 0.32 s y se encadenaban sin pausa.
  - El tajo ascendente aturdía siempre y cortaba el ataque del enemigo. Como sale uno de cada dos tajos, machacando el enemigo quedaba aturdido sin fin y no podía responder.
  - El lunge del tajo descendente dejaba al Player pegado al enemigo, empujándolo.
- Ahora el tajo que conecta echa al Player hacia atrás, como en Hollow Knight, y machacar ya no deja al enemigo sin atacar.
- Cambia `personajes/jugador/player.gd`. Es la base de la espada, así que vale para todos los atuendos: E2-E5 solo suman sus bonos encima.
- Sin guardado nuevo.

## 1. Retroceso al golpear

- Al conectar un tajo (`attack`, `attack 2` o `air attack`) con un enemigo, el Player sale hacia atrás `hit_recoil_distance` (16 px) en `hit_recoil_time` (0.10 s). Están en la categoría "Impacto"; 0 lo desactiva.
- Va en sentido contrario a donde mira, en el suelo y en el aire, y corta lo que quede del lunge.
- Los rompibles no lo provocan (solo los enemigos, como el hitstop). Tampoco los puñetazos ni la Ultimate.
- Si el tajo acaba durante el retroceso, este termina antes de volver a andar. Durante un golpe recibido, rodar o el dash no hace nada.

## 2. Nerfeo

- `attack_1_speed_multiplier` y `combo_base_speed_multiplier` bajan de 1.35 a 1.10: cada tajo pasa de 0.32 s a 0.39 s. La Ráfaga (`combo_2`, ×1.20) los deja en 0.32 s, lo de antes sin ella.
- Solo el primer tajo de una cadena empuja y aturde. Los siguientes, los dos tajos, usan `take_continuous_damage_from`: hacen daño sin empuje y sin cortar el ataque del enemigo. Antes solo el descendente repetido lo hacía.
- El daño no cambia (0.5 por tajo, 1.0 el ascendente con Golpe final).

## 3. Sin robo de vida al empezar

- `GameManager.STARTING_ABILITIES` pasa a `["air_attack", "parry"]`: en "Nueva partida" ya no se empieza con el robo de vida (`lifesteal`). Al abrir un mapa directo el Player sigue teniendo todo.
- Las partidas guardadas que ya lo tenían lo conservan: `unlocked_abilities` sale del guardado.
- Todavía no tiene dónde conseguirse. La mejora "Robo de vida" de la tienda solo baja el daño necesario para curar, no da la habilidad, así que hasta que se le ponga una fuente comprarla no hace nada.

## 4. Prueba

- Prueba sin ventana: Player con espada y solo las habilidades de una partida nueva, machacando ataque 3 s.
  - Contra un muñeco quieto: antes 11 golpes (5.5 de daño), 6 de ellos aturdiendo, y el Player no retrocedía. Ahora 5 golpes (2.5), 1 aturdiendo, y acaba 36 px atrás, fuera de alcance.
  - Contra un esqueleto: antes le quitaba 5.5 y el Player avanzaba 73 px empujándolo; ahora le quita 4.0 y el Player retrocede mientras el esqueleto lo sigue.
- Arrancan el juego, la zona de pruebas y las ocho `_combate`.

## 5. Pendiente

- Probarlo jugando, sobre todo los jefes, y ajustar los números. Si sigue fácil, lo siguiente sería bajar el daño del tajo descendente a 0.25.
- Darle una fuente al robo de vida (un jefe, una reliquia o que la primera compra de la tienda lo dé).
